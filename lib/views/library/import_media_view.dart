import 'package:material_ui/material_ui.dart';
import '../../controllers/media_library_controller.dart';
import '../../models/media_type.dart';
import '../../utils/theme.dart';

class ImportMediaView extends StatefulWidget {
  final MediaLibraryController libraryController;

  const ImportMediaView({super.key, required this.libraryController});

  @override
  State<ImportMediaView> createState() => _ImportMediaViewState();
}

class _ImportMediaViewState extends State<ImportMediaView> {
  bool _isImporting = false;
  String? _statusMessage;

  Future<void> _handleImport(MediaType type) async {
    setState(() {
      _isImporting = true;
      _statusMessage = 'Selecionando arquivos do dispositivo...';
    });

    try {
      final count = await widget.libraryController.pickAndImportMedia(type: type);
      if (mounted) {
        setState(() {
          _statusMessage = count > 0
              ? '$count item(ns) importado(s) com sucesso!'
              : 'Nenhum arquivo selecionado.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Erro ao importar: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isImporting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: const Text('Importar Mídia Local'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gerenciador de Mídia Local',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Selecione arquivos de vídeo e áudio armazenados no seu dispositivo para assistir e ouvir localmente com o LocalFlix.',
              style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 24),

            if (_statusMessage != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppTheme.primaryRed, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _statusMessage!,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Import Movies Card
            _buildImportCard(
              title: 'Importar Filmes',
              subtitle: 'Formatos: MP4, MKV, AVI, MOV, WEBM',
              icon: Icons.movie_outlined,
              accentColor: AppTheme.primaryRed,
              onTap: () => _handleImport(MediaType.movie),
            ),
            const SizedBox(height: 16),

            // Import Series Card
            _buildImportCard(
              title: 'Importar Séries e Episódios',
              subtitle: 'Identificação automática de temporadas (ex: S01E02)',
              icon: Icons.tv_rounded,
              accentColor: AppTheme.accentCyan,
              onTap: () => _handleImport(MediaType.series),
            ),
            const SizedBox(height: 16),

            // Import Music Card
            _buildImportCard(
              title: 'Importar Músicas',
              subtitle: 'Formatos: MP3, FLAC, WAV, AAC, M4A, OGG',
              icon: Icons.music_note_rounded,
              accentColor: Colors.amber,
              onTap: () => _handleImport(MediaType.music),
            ),
            const SizedBox(height: 32),

            // Restore Sample Demo Data Button
            Center(
              child: TextButton.icon(
                icon: const Icon(Icons.refresh, color: Colors.white60),
                label: const Text(
                  'Restaurar Catálogo Demonstrativo',
                  style: TextStyle(color: Colors.white60),
                ),
                onPressed: () {
                  widget.libraryController.loadSampleData();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Catálogo demonstrativo carregado!')),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImportCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: accentColor, size: 28),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        trailing: _isImporting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryRed),
              )
            : const Icon(Icons.add_circle_outline, color: Colors.white70),
        onTap: _isImporting ? null : onTap,
      ),
    );
  }
}
