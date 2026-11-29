import 'package:material_ui/material_ui.dart';
import '../../controllers/stats_history_controller.dart';
import '../../models/media_type.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';

class StatsHistoryView extends StatelessWidget {
  final StatsHistoryController statsController;

  const StatsHistoryView({super.key, required this.statsController});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: statsController,
      builder: (context, _) {
        final stats = statsController.stats;
        final history = statsController.history;

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          appBar: AppBar(
            title: const Text('Estatísticas & Histórico'),
            actions: [
              if (history.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.delete_sweep_outlined, color: Colors.white70),
                  tooltip: 'Limpar Histórico',
                  onPressed: () => _confirmClearHistory(context),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tempo de Consumo',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 12),

                // Stat Cards Grid
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Vídeos Assistidos',
                        value: _formatHours(stats.totalVideoSeconds),
                        icon: Icons.movie_outlined,
                        accentColor: AppTheme.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Músicas Ouvidas',
                        value: _formatHours(stats.totalAudioSeconds),
                        icon: Icons.headphones_outlined,
                        accentColor: AppTheme.accentCyan,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Filmes & Séries',
                        value: '${stats.totalMoviesWatched + stats.totalEpisodesWatched}',
                        subtitle: '${stats.totalMoviesWatched} filmes • ${stats.totalEpisodesWatched} eps',
                        icon: Icons.tv,
                        accentColor: Colors.amber,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Total de Faixas',
                        value: '${stats.totalSongsPlayed}',
                        subtitle: 'reproduções de áudio',
                        icon: Icons.music_note,
                        accentColor: Colors.greenAccent,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // History Section
                const Text(
                  'Histórico Recente',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 12),

                if (history.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text(
                        'Nenhuma reprodução registrada recentemente.',
                        style: TextStyle(color: Colors.white38),
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: history.length,
                    itemBuilder: (ctx, index) {
                      final item = history[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBackground,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: _getMediaColor(item.mediaType).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              _getMediaIcon(item.mediaType),
                              color: _getMediaColor(item.mediaType),
                              size: 22,
                            ),
                          ),
                          title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            '${item.subtitle} • ${_formatDate(item.playedAt)}',
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                          trailing: Text(
                            AppFormatters.formatDuration(item.durationPlayed),
                            style: const TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    String? subtitle,
    required IconData icon,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: 28),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 10)),
          ],
        ],
      ),
    );
  }

  String _formatHours(int seconds) {
    final hours = seconds ~/ 3600;
    final mins = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${mins}m';
    } else {
      return '$mins min';
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Color _getMediaColor(MediaType type) {
    switch (type) {
      case MediaType.movie:
        return AppTheme.primaryRed;
      case MediaType.series:
        return AppTheme.accentCyan;
      case MediaType.music:
        return Colors.amber;
    }
  }

  IconData _getMediaIcon(MediaType type) {
    switch (type) {
      case MediaType.movie:
        return Icons.movie;
      case MediaType.series:
        return Icons.tv;
      case MediaType.music:
        return Icons.music_note;
    }
  }

  void _confirmClearHistory(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: const Text('Limpar Histórico?'),
        content: const Text('Isso removerá todo o histórico de reprodução. As estatísticas acumuladas serão mantidas.'),
        actions: [
          TextButton(child: const Text('Cancelar', style: TextStyle(color: Colors.white60)), onPressed: () => Navigator.pop(ctx)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
            child: const Text('Limpar'),
            onPressed: () {
              statsController.clearHistory();
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }
}
