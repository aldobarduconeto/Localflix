import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding, WidgetsBindingObserver;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import '../models/movie_model.dart';
import '../models/music_model.dart';
import '../models/series_model.dart';
import '../models/system_permission_model.dart';
import 'media_library_controller.dart';

class PermissionsController extends ChangeNotifier with WidgetsBindingObserver {
  List<SystemPermissionItem> _permissions = [];
  bool _isScanning = false;
  bool _isCheckingPermissions = false;
  String _scanStatusMessage = '';
  int _scannedCount = 0;

  List<SystemPermissionItem> get permissions => List.unmodifiable(_permissions);
  bool get isScanning => _isScanning;
  bool get isCheckingPermissions => _isCheckingPermissions;
  String get scanStatusMessage => _scanStatusMessage;
  int get scannedCount => _scannedCount;

  bool get areAllGranted =>
      _permissions.where((permission) => permission.isRequestable).every((permission) => permission.isGranted);
  bool get canRequestMediaPermissions => _isAndroid;
  bool get canScanFolders => !kIsWeb;

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  PermissionsController() {
    _initPermissionsList();
    WidgetsBinding.instance.addObserver(this);
    checkAllPermissions();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkAllPermissions();
    }
  }

  void _initPermissionsList() {
    if (!_isAndroid) {
      _permissions = [
        SystemPermissionItem(
          type: AppPermissionType.storage,
          title: 'Arquivos locais',
          description: platformFileAccessDescription,
          icon: Icons.folder_shared_outlined,
          isGranted: true,
          isRequestable: false,
        ),
      ];
      return;
    }

    _permissions = [
      const SystemPermissionItem(
        type: AppPermissionType.videos,
        title: 'Biblioteca de vídeos',
        description: 'Permite localizar vídeos. Em versões antigas do Android, o sistema pode usar uma permissão compartilhada para mídia. A seleção individual continua disponível sem ela.',
        icon: Icons.video_library_outlined,
        isGranted: false,
      ),
      const SystemPermissionItem(
        type: AppPermissionType.audio,
        title: 'Biblioteca de áudio',
        description: 'Permite localizar músicas. Em versões antigas do Android, o sistema pode usar uma permissão compartilhada para mídia. A seleção individual continua disponível sem ela.',
        icon: Icons.library_music_outlined,
        isGranted: false,
      ),
    ];
  }

  String get platformFileAccessDescription {
    if (kIsWeb) {
      return 'O navegador solicita a seleção de cada arquivo. O LocalFlix não recebe acesso geral ao disco.';
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return 'O seletor Arquivos do iOS concede acesso somente aos itens que você escolher.';
      case TargetPlatform.macOS:
        return 'O macOS concede acesso somente aos arquivos e pastas escolhidos no seletor do sistema.';
      case TargetPlatform.windows:
        return 'O Windows concede acesso somente aos arquivos e pastas escolhidos no seletor do sistema.';
      case TargetPlatform.linux:
        return 'O seletor de arquivos do Linux permite escolher quais arquivos e pastas o app pode abrir.';
      case TargetPlatform.android:
        return 'Você pode escolher arquivos pelo seletor do Android sem conceder acesso amplo ao armazenamento.';
      case TargetPlatform.fuchsia:
        return 'O acesso a arquivos é concedido pelo seletor do sistema quando você escolhe um item.';
    }
  }

  Future<void> checkAllPermissions() async {
    if (_isCheckingPermissions) return;
    _isCheckingPermissions = true;
    notifyListeners();
    try {
      if (!_isAndroid) {
        _permissions = _permissions
            .map((item) => item.copyWith(isGranted: true, isRequestable: false))
            .toList();
        return;
      }

      final storageStatus = await Permission.storage.status;
      final videosStatus = await Permission.videos.status;
      final audioStatus = await Permission.audio.status;

      _permissions = [
        _permissions[0].copyWith(
          isGranted: videosStatus.isGranted || storageStatus.isGranted,
          isPermanentlyDenied: videosStatus.isPermanentlyDenied,
        ),
        _permissions[1].copyWith(
          isGranted: audioStatus.isGranted || storageStatus.isGranted,
          isPermanentlyDenied: audioStatus.isPermanentlyDenied,
        ),
      ];
    } catch (e) {
      debugPrint('Erro ao checar permissões: $e');
    } finally {
      _isCheckingPermissions = false;
      notifyListeners();
    }
  }

  Future<bool> requestPermission(AppPermissionType type) async {
    if (!_isAndroid) return false;

    PermissionStatus status;
    switch (type) {
      case AppPermissionType.storage:
        status = await Permission.storage.request();
        break;
      case AppPermissionType.videos:
        status = await Permission.videos.request();
        if (!status.isGranted) {
          status = await Permission.storage.request();
        }
        break;
      case AppPermissionType.audio:
        status = await Permission.audio.request();
        if (!status.isGranted) {
          status = await Permission.storage.request();
        }
        break;
    }

    await checkAllPermissions();
    return status.isGranted ||
        _permissions.any((permission) => permission.type == type && permission.isGranted);
  }

  Future<void> openSystemSettings() async {
    await openAppSettings();
  }

  // --- VARREDURA COMPLETA DE PASTA (FOLDER SCANNER) ---
  Future<int> scanFolderAndImport(MediaLibraryController library) async {
    if (kIsWeb) return 0;

    String? selectedDirectory;
    try {
      selectedDirectory = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Selecione uma pasta para escanear filmes, séries e músicas',
      );
    } catch (error) {
      debugPrint('Erro ao abrir o seletor de pastas: $error');
      _scanStatusMessage = 'Não foi possível abrir o seletor de pastas: $error';
      notifyListeners();
      return 0;
    }

    if (selectedDirectory == null || selectedDirectory.isEmpty) {
      return 0;
    }

    _isScanning = true;
    _scannedCount = 0;
    _scanStatusMessage = 'Varrendo diretório: ${p.basename(selectedDirectory)}...';
    notifyListeners();

    int importedCount = 0;
    var scanFailed = false;
    const videoExtensions = ['.mp4', '.mkv', '.avi', '.mov', '.webm', '.m4v'];
    const audioExtensions = ['.mp3', '.flac', '.wav', '.aac', '.m4a', '.ogg'];

    try {
      final dir = Directory(selectedDirectory);
      if (!await dir.exists()) {
        throw FileSystemException('A pasta selecionada não está disponível.', selectedDirectory);
      }
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;

        final ext = p.extension(entity.path).toLowerCase();
        final fileName = p.basenameWithoutExtension(entity.path);

        if (videoExtensions.contains(ext)) {
          final isSeries = RegExp(r'[sS]\d{1,2}[eE]\d{1,2}').hasMatch(fileName);
          if (isSeries) {
            final parsed = _parseSeriesEpisode(fileName);
            final seriesTitle = parsed['seriesTitle'] as String;
            final seasonNum = parsed['season'] as int;
            final epNum = parsed['episode'] as int;

            final existingIdx = library.seriesList.indexWhere(
              (series) => series.title.toLowerCase() == seriesTitle.toLowerCase(),
            );
            final episode = EpisodeModel(
              id: 'ep_${DateTime.now().millisecondsSinceEpoch}_$importedCount',
              seriesId: '',
              seasonNumber: seasonNum,
              episodeNumber: epNum,
              title: 'Episódio $epNum',
              filePath: entity.path,
              synopsis: 'Arquivo escaneado: ${p.basename(entity.path)}',
            );

            if (existingIdx != -1) {
              final series = library.seriesList[existingIdx];
              final seasons = List<SeasonModel>.from(series.seasons);
              final seasonIdx = seasons.indexWhere((season) => season.seasonNumber == seasonNum);
              if (seasonIdx != -1) {
                final episodes = List<EpisodeModel>.from(seasons[seasonIdx].episodes)
                  ..add(episode.copyWith(seriesId: series.id));
                seasons[seasonIdx] = SeasonModel(
                  seasonNumber: seasonNum,
                  title: seasons[seasonIdx].title,
                  episodes: episodes,
                );
              } else {
                seasons.add(SeasonModel(
                  seasonNumber: seasonNum,
                  title: 'Temporada $seasonNum',
                  episodes: [episode.copyWith(seriesId: series.id)],
                ));
              }
              await library.addSeries(series.copyWith(seasons: seasons));
            } else {
              final seriesId = 'series_${DateTime.now().millisecondsSinceEpoch}_$importedCount';
              final newSeries = SeriesModel(
                id: seriesId,
                title: seriesTitle,
                genre: 'Escaneado',
                releaseYear: DateTime.now().year,
                synopsis: 'Importado da pasta ${p.basename(selectedDirectory)}',
                dateAdded: DateTime.now(),
                seasons: [
                  SeasonModel(
                    seasonNumber: seasonNum,
                    title: 'Temporada $seasonNum',
                    episodes: [episode.copyWith(seriesId: seriesId)],
                  )
                ],
              );
              await library.addSeries(newSeries);
            }
          } else {
            final movie = MovieModel(
              id: 'movie_${DateTime.now().millisecondsSinceEpoch}_$importedCount',
              title: _cleanTitle(fileName),
              filePath: entity.path,
              fileSizeBytes: await entity.length(),
              dateAdded: DateTime.now(),
              genre: 'Escaneado',
              releaseYear: DateTime.now().year,
              synopsis: 'Importado da pasta ${p.basename(selectedDirectory)}',
            );
            await library.addMovie(movie);
          }
          importedCount++;
        } else if (audioExtensions.contains(ext)) {
          final song = SongModel(
            id: 'song_${DateTime.now().millisecondsSinceEpoch}_$importedCount',
            title: _cleanTitle(fileName),
            artist: 'Artista Local',
            album: p.basename(entity.parent.path),
            filePath: entity.path,
            fileSizeBytes: await entity.length(),
            dateAdded: DateTime.now(),
          );
          await library.addSong(song);
          importedCount++;
        }

        if (_scannedCount != importedCount) {
          _scannedCount = importedCount;
          _scanStatusMessage = '$importedCount arquivos encontrados e adicionados...';
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Erro na varredura de pasta: $e');
      scanFailed = true;
      _scanStatusMessage = 'Não foi possível acessar a pasta selecionada: $e';
    } finally {
      _isScanning = false;
      if (!scanFailed) {
        _scanStatusMessage = 'Varredura concluída! $importedCount item(ns) adicionados.';
      }
      notifyListeners();
    }

    return importedCount;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _cleanTitle(String raw) {
    return raw.replaceAll('.', ' ').replaceAll('_', ' ').replaceAll('-', ' ').trim();
  }

  Map<String, dynamic> _parseSeriesEpisode(String fileName) {
    final regex = RegExp(r'(.*?)[sS](\d{1,2})[eE](\d{1,2})', caseSensitive: false);
    final match = regex.firstMatch(fileName);
    if (match != null) {
      final name = match.group(1)?.replaceAll('.', ' ').replaceAll('_', ' ').trim();
      final season = int.tryParse(match.group(2) ?? '1') ?? 1;
      final ep = int.tryParse(match.group(3) ?? '1') ?? 1;
      return {
        'seriesTitle': (name != null && name.isNotEmpty) ? name : 'Série Escaneada',
        'season': season,
        'episode': ep,
      };
    }
    return {
      'seriesTitle': _cleanTitle(fileName),
      'season': 1,
      'episode': 1,
    };
  }
}
