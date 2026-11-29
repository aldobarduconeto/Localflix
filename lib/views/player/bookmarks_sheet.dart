import 'package:material_ui/material_ui.dart';
import '../../controllers/bookmark_controller.dart';
import '../../models/media_type.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';

class BookmarksSheet extends StatefulWidget {
  final String mediaId;
  final MediaType mediaType;
  final Duration currentPosition;
  final BookmarkController bookmarkController;
  final ValueChanged<Duration> onSeekTo;

  const BookmarksSheet({
    super.key,
    required this.mediaId,
    required this.mediaType,
    required this.currentPosition,
    required this.bookmarkController,
    required this.onSeekTo,
  });

  @override
  State<BookmarksSheet> createState() => _BookmarksSheetState();
}

class _BookmarksSheetState extends State<BookmarksSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  bool _isAdding = false;

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.bookmarkController,
      builder: (context, _) {
        final bookmarks = widget.bookmarkController.getBookmarksForMedia(widget.mediaId);

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Color(0xFF1B1B26),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Marcadores de Cena',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Button or form to add new bookmark
              if (!_isAdding)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.bookmark_add, size: 20),
                  label: Text(
                    'Marcar momento atual (${AppFormatters.formatDuration(widget.currentPosition)})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    setState(() {
                      _isAdding = true;
                      _titleController.text = 'Cena em ${AppFormatters.formatDuration(widget.currentPosition)}';
                    });
                  },
                )
              else
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: _titleController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Título do Marcador',
                          labelStyle: TextStyle(color: Colors.white60),
                          border: UnderlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _noteController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Observação ou Nota (Opcional)',
                          labelStyle: TextStyle(color: Colors.white60),
                          border: UnderlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            child: const Text('Cancelar', style: TextStyle(color: Colors.white60)),
                            onPressed: () => setState(() => _isAdding = false),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
                            child: const Text('Salvar'),
                            onPressed: () {
                              widget.bookmarkController.addBookmark(
                                mediaId: widget.mediaId,
                                mediaType: widget.mediaType,
                                position: widget.currentPosition,
                                title: _titleController.text,
                                note: _noteController.text,
                              );
                              setState(() => _isAdding = false);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              if (bookmarks.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Nenhum marcador adicionado para este vídeo.',
                      style: TextStyle(color: Colors.white38),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: bookmarks.length,
                    itemBuilder: (ctx, index) {
                      final bm = bookmarks[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBackground,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.accentCyan.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              AppFormatters.formatDuration(bm.position),
                              style: const TextStyle(
                                color: AppTheme.accentCyan,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          title: Text(bm.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          subtitle: bm.note.isNotEmpty
                              ? Text(bm.note, style: const TextStyle(color: Colors.white54, fontSize: 12))
                              : null,
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20, color: Colors.white38),
                            onPressed: () => widget.bookmarkController.deleteBookmark(bm.id),
                          ),
                          onTap: () {
                            widget.onSeekTo(bm.position);
                            Navigator.pop(context);
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
