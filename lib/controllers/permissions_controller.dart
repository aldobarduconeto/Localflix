import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import '../models/movie_model.dart';
import '../models/music_model.dart';
import '../models/series_model.dart';
import '../models/system_permission_model.dart';
import 'media_library_controller.dart';

class PermissionsController extends ChangeNotifier {
  List<SystemPermissionItem> _permissions = [];
  bool _isScanning = false;
  String _scanStatusMessage = '';
  int _scannedCount = 0;

  List<SystemPermissionItem> get permissions => List.unmodifiable(_permissions);
  bool get isScanning => _isScanning;
  String get scanStatusMessage => _scanStatusMessage;
  int get scannedCount => _scannedCount;

  bool get areAllGranted => _permissions.every((p) => p.isGranted);

  PermissionsController() {
    _initPermissionsList();
    checkAllPermissions();
  }

  void _initPermissionsList() {
    _permissions = [
      const SystemPermissionItem(
        type: AppPermissionType.storage,
        title: 'Acesso ao Armazenamento e Pastas',
        description: 'Permite selecionar e varrer pastas completas no dispositivo.',
        icon: Icons.folder_shared_outlined,
        isGranted: false,
      ),
      const SystemPermissionItem(
        type: AppPermissionType.videos,
        title: 'Mídia de Vídeo (Filmes e Séries)',
        description: 'Necessário para reproduzir arquivos de vídeo locais (.mp4, .mkv).',
        icon: Icons.video_library_outlined,
        isGranted: false,
      ),
      const SystemPermissionItem(
        type: AppPermissionType.audio,
        title: 'Mídia de Áudio (Músicas)',
        description: 'Necessário para acessar e reproduzir arquivos de áudio (.mp3, .flac).',
        icon: Icons.library_music_outlined,
        isGranted: false,
      ),
    ];
  }

  Future<void> checkAllPermissions() async {
    // On Desktop (Windows, macOS, Linux) or Web, file system permissions are handled by OS / browser session
    if (kIsWeb || Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      _permissions = _permissions.map((item) => item.copyWith(isGranted: true)).toList();
      notifyListeners();
      return;
    }

    try {
      final storageStatus = await Permission.storage.status;
      final manageStorageStatus = await Permission.manageExternalStorage.status;
      final videosStatus = await Permission.videos.status;
      final audioStatus = await Permission.audio.status;

      final isStorageGranted = storageStatus.isGranted || manageStorageStatus.isGranted;
      final isVideosGranted = videosStatus.isGranted || isStorageGranted;
      final isAudioGranted = audioStatus.isGranted || isStorageGranted;

      _permissions = [
        _permissions[0].copyWith(
          isGranted: isStorageGranted,
          isPermanentlyDenied: storageStatus.isPermanentlyDenied || manageStorageStatus.isPermanentlyDenied,
        ),
        _permissions[1].copyWith(
          isGranted: isVideosGranted,
          isPermanentlyDenied: videosStatus.isPermanentlyDenied,
        ),
        _permissions[2].copyWith(
          isGranted: isAudioGranted,
          isPermanentlyDenied: audioStatus.isPermanentlyDenied,
        ),
      ];
    } catch (e) {
      debugPrint('Erro ao checar permissões: $e');
    }

    notifyListeners();
  }

  Future<bool> requestPermission(AppPermissionType type) async {
    if (kIsWeb || Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      return true;
    }

    PermissionStatus status;
    switch (type) {
      case AppPermissionType.storage:
        if (await Permission.manageExternalStorage.isRestricted) {
          status = await Permission.storage.request();
        } else {
          status = await Permission.manageExternalStorage.request();
          if (!status.isGranted) {
            status = await Permission.storage.request();
          }
        }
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
    return status.isGranted;
  }

  Future<void> requestAllPermissions() async {
    for (final perm in _permissions) {
      if (!perm.isGranted) {
        await requestPermission(perm.type);
      }
    }
  }

  Future<void> openSystemSettings() async {
    await openAppSettings();
  }

  // --- VARREDURA COMPLETA DE PASTA (FOLDER SCANNER) ---
  Future<int> scanFolderAndImport(MediaLibraryController library) async {
    final selectedDirectory = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Selecione uma pasta para escanear filmes, séries e músicas',
    );

    if (selectedDirectory == null || selectedDirectory.isEmpty) {
      return 0;
    }

    _isScanning = true;
    _scannedCount = 0;
    _scanStatusMessage = 'Varrendo diretório: ${p.basename(selectedDirectory)}...';
    notifyListeners();

    int importedCount = 0;
    const videoExtensions = ['.mp4', '.mkv', '.avi', '.mov', '.webm', '.m4v'];
    const audioExtensions = ['.mp3', '.flac', '.wav', '.aac', '.m4a', '.ogg'];

    try {
      final dir = Directory(selectedDirectory);
      if (await dir.exists()) {
        final entities = dir.listSync(recursive: true, followLinks: false);

        for (final entity in entities) {
          if (entity is File) {
            final ext = p.extension(entity.path).toLowerCase();
            final fileName = p.basenameWithoutExtension(entity.path);

            if (videoExtensions.contains(ext)) {
              final isSeries = RegExp(r'[sS]\d{1,2}[eE]\d{1,2}').hasMatch(fileName);

              if (isSeries) {
                // Import as series episode
                final parsed = _parseSeriesEpisode(fileName);
                final seriesTitle = parsed['seriesTitle'] as String;
                final seasonNum = parsed['season'] as int;
                final epNum = parsed['episode'] as int;

                final existingIdx = library.seriesList.indexWhere(
                  (s) => s.title.toLowerCase() == seriesTitle.toLowerCase(),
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
                  final s = library.seriesList[existingIdx];
                  final seasons = List<SeasonModel>.from(s.seasons);
                  final sIdx = seasons.indexWhere((season) => season.seasonNumber == seasonNum);
                  if (sIdx != -1) {
                    final eps = List<EpisodeModel>.from(seasons[sIdx].episodes);
                    eps.add(episode.copyWith(seriesId: s.id));
                    seasons[sIdx] = SeasonModel(
                      seasonNumber: seasonNum,
                      title: seasons[sIdx].title,
                      episodes: eps,
                    );
                  } else {
                    seasons.add(SeasonModel(
                      seasonNumber: seasonNum,
                      title: 'Temporada $seasonNum',
                      episodes: [episode.copyWith(seriesId: s.id)],
                    ));
                  }
                  await library.addSeries(s.copyWith(seasons: seasons));
                } else {
                  final sId = 'series_${DateTime.now().millisecondsSinceEpoch}_$importedCount';
                  final newS = SeriesModel(
                    id: sId,
                    title: seriesTitle,
                    genre: 'Escaneado',
                    releaseYear: DateTime.now().year,
                    synopsis: 'Importado da pasta ${p.basename(selectedDirectory)}',
                    dateAdded: DateTime.now(),
                    seasons: [
                      SeasonModel(
                        seasonNumber: seasonNum,
                        title: 'Temporada $seasonNum',
                        episodes: [episode.copyWith(seriesId: sId)],
                      )
                    ],
                  );
                  await library.addSeries(newS);
                }
              } else {
                // Import as movie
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
              // Import as song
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

            _scannedCount = importedCount;
            _scanStatusMessage = '$importedCount arquivos encontrados e adicionados...';
            notifyListeners();
          }
        }
      }
    } catch (e) {
      debugPrint('Erro na varredura de pasta: $e');
    } finally {
      _isScanning = false;
      _scanStatusMessage = 'Varredura concluída! $importedCount item(ns) adicionados.';
      notifyListeners();
    }

    return importedCount;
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
