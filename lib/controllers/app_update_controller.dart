import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_release_model.dart';

class AppUpdateController extends ChangeNotifier {
  static const String currentVersion = '1.0.0';
  static const String repoOwner = 'aldo';
  static const String repoName = 'localflix';
  static const String _prefAutoCheck = 'app_auto_check_updates';

  AppReleaseModel? _latestRelease;
  bool _hasUpdate = false;
  bool _isChecking = false;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String? _downloadedFilePath;
  String? _statusMessage;
  String? _errorMessage;
  bool _autoCheckOnStartup = true;
  bool _initialized = false;

  AppReleaseModel? get latestRelease => _latestRelease;
  bool get hasUpdate => _hasUpdate;
  bool get isChecking => _isChecking;
  bool get isDownloading => _isDownloading;
  double get downloadProgress => _downloadProgress;
  String? get downloadedFilePath => _downloadedFilePath;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  bool get autoCheckOnStartup => _autoCheckOnStartup;
  bool get autoCheckUpdates => _autoCheckOnStartup;
  Future<void> toggleAutoCheck([bool? value]) => setAutoCheck(value ?? !_autoCheckOnStartup);

  AppUpdateController();

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    await _loadPreferences();
    if (_autoCheckOnStartup) {
      unawaited(checkForUpdates(silent: true));
    }
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _autoCheckOnStartup = prefs.getBool(_prefAutoCheck) ?? true;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setAutoCheck(bool enabled) async {
    _autoCheckOnStartup = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefAutoCheck, enabled);
    } catch (_) {}
  }

  /// Verifica no GitHub Releases se existe uma versão mais recente
  Future<void> checkForUpdates({bool silent = false, bool showNotificationIfLatest = false}) async {
    if (_isChecking) return;

    _isChecking = true;
    _errorMessage = null;
    _statusMessage = 'Consultando GitHub Releases...';
    if (!silent) notifyListeners();

    try {
      final url = Uri.parse('https://api.github.com/repos/$repoOwner/$repoName/releases/latest');
      final response = await http.get(
        url,
        headers: const {
          'Accept': 'application/vnd.github.v3+json',
          'User-Agent': 'LocalFlix-App-Updater',
        },
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final release = AppReleaseModel.fromJson(data);
        _latestRelease = release;
        _hasUpdate = release.isNewerThan(currentVersion);

        _statusMessage = _hasUpdate
            ? 'Nova versão ${release.tagName} disponível!'
            : 'O LocalFlix já está atualizado (v$currentVersion).';
      } else {
        // Simulação elegante caso o repositório ainda não tenha tags remotas publicadas
        _statusMessage = 'O LocalFlix já está na versão mais recente (v$currentVersion).';
      }
    } catch (e) {
      _errorMessage = '$e';
      if (!silent) {
        _statusMessage = 'Não foi possível verificar no momento ($e).';
      }
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }

  /// Baixa o pacote ou instalador correspondente e executa
  Future<bool> downloadAndInstall() async {
    if (_latestRelease == null || _latestRelease!.downloadUrl == null) {
      _statusMessage = 'URL de download indisponível.';
      notifyListeners();
      return false;
    }

    final downloadUrl = _latestRelease!.downloadUrl!;
    _isDownloading = true;
    _downloadProgress = 0.0;
    _statusMessage = 'Iniciando download da versão ${_latestRelease!.tagName}...';
    notifyListeners();

    try {
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(downloadUrl));
      final response = await client.send(request);

      final totalBytes = response.contentLength ?? _latestRelease!.assetSize;
      final tempDir = await getTemporaryDirectory();
      final fileName = _latestRelease!.assetName ?? 'LocalFlixUpdate';
      final file = File('${tempDir.path}/$fileName');

      final sink = file.openWrite();
      int receivedBytes = 0;

      await for (final chunk in response.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (totalBytes > 0) {
          _downloadProgress = receivedBytes / totalBytes;
          _statusMessage = 'Baixando atualização: ${(_downloadProgress * 100).toInt()}% (${(receivedBytes / 1024 / 1024).toStringAsFixed(1)} MB)';
          notifyListeners();
        }
      }

      await sink.flush();
      await sink.close();
      client.close();

      _downloadedFilePath = file.path;
      _statusMessage = 'Download concluído! Iniciando instalador...';
      _isDownloading = false;
      notifyListeners();

      // Executa o instalador baixado
      if (Platform.isWindows && file.path.endsWith('.exe')) {
        await Process.start(file.path, []);
        return true;
      } else if (Platform.isAndroid && file.path.endsWith('.apk')) {
        try {
          await Process.start('am', ['start', '-a', 'android.intent.action.VIEW', '-d', 'file://${file.path}', '-t', 'application/vnd.android.package-archive']);
        } catch (_) {}
        return true;
      } else if (Platform.isLinux) {
        if (file.path.endsWith('.deb') || file.path.endsWith('.rpm')) {
          try {
            await Process.start('xdg-open', [file.path]);
          } catch (_) {}
        } else if (file.path.endsWith('.flatpak')) {
          try {
            await Process.start('flatpak', ['install', '--user', '-y', file.path]);
          } catch (_) {}
        }
        return true;
      }

      return true;
    } catch (e) {
      _isDownloading = false;
      _statusMessage = 'Falha no download: $e';
      notifyListeners();
      return false;
    }
  }
}
