import 'package:material_ui/material_ui.dart';
import '../../controllers/tmdb_controller.dart';
import '../../utils/theme.dart';

class EditMetadataDialog extends StatefulWidget {
  final String currentTitle;
  final String currentGenre;
  final int currentYear;
  final String currentSynopsis;
  final Function(String title, String genre, int year, String synopsis) onSave;

  const EditMetadataDialog({
    super.key,
    required this.currentTitle,
    required this.currentGenre,
    required this.currentYear,
    required this.currentSynopsis,
    required this.onSave,
  });

  @override
  State<EditMetadataDialog> createState() => _EditMetadataDialogState();
}

class _EditMetadataDialogState extends State<EditMetadataDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _genreController;
  late final TextEditingController _yearController;
  late final TextEditingController _synopsisController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.currentTitle);
    _genreController = TextEditingController(text: widget.currentGenre);
    _yearController = TextEditingController(text: widget.currentYear.toString());
    _synopsisController = TextEditingController(text: widget.currentSynopsis);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _genreController.dispose();
    _yearController.dispose();
    _synopsisController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1B1B26),
      title: const Text('Editar Informações', style: TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _titleController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Título',
                      labelStyle: TextStyle(color: Colors.white60),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.movie_filter_rounded, color: AppTheme.accentCyan),
                  tooltip: 'Preencher com TMDB',
                  onPressed: () async {
                    final tmdb = TmdbController();
                    final result = await tmdb.searchMovie(_titleController.text) ??
                        await tmdb.searchSeries(_titleController.text);
                    if (!mounted) return;
                    if (result != null) {
                      _titleController.text = result.title;
                      _yearController.text = result.releaseYear.toString();
                      if (result.overview.isNotEmpty) {
                        _synopsisController.text = result.overview;
                      }
                      setState(() {});
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _genreController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Gênero',
                      labelStyle: TextStyle(color: Colors.white60),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: TextField(
                    controller: _yearController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Ano',
                      labelStyle: TextStyle(color: Colors.white60),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _synopsisController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Sinopse',
                labelStyle: TextStyle(color: Colors.white60),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          child: const Text('Cancelar', style: TextStyle(color: Colors.white60)),
          onPressed: () => Navigator.pop(context),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
          child: const Text('Salvar'),
          onPressed: () {
            widget.onSave(
              _titleController.text.trim(),
              _genreController.text.trim(),
              int.tryParse(_yearController.text) ?? widget.currentYear,
              _synopsisController.text.trim(),
            );
            Navigator.pop(context);
          },
        ),
      ],
    );
  }
}
