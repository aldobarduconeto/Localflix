import 'package:material_ui/material_ui.dart';
import '../../controllers/sleep_timer_controller.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';

class SleepTimerSheet extends StatelessWidget {
  final SleepTimerController sleepTimerController;

  const SleepTimerSheet({super.key, required this.sleepTimerController});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sleepTimerController,
      builder: (context, _) {
        final isActive = sleepTimerController.isActive;
        final remaining = sleepTimerController.remainingTime;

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
                    'Temporizador de Sono (Sleep Timer)',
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

              if (isActive) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.accentCyan.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Reprodução será pausada em:',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppFormatters.formatDuration(remaining),
                            style: const TextStyle(
                              color: AppTheme.accentCyan,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white12,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Cancelar'),
                        onPressed: () => sleepTimerController.cancelTimer(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              const Text(
                'Definir tempo para pausar:',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 12),

              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildTimerOption(context, '15 minutos', const Duration(minutes: 15)),
                  _buildTimerOption(context, '30 minutos', const Duration(minutes: 30)),
                  _buildTimerOption(context, '45 minutos', const Duration(minutes: 45)),
                  _buildTimerOption(context, '60 minutos', const Duration(minutes: 60)),
                  _buildTimerOption(context, '90 minutos', const Duration(minutes: 90)),
                ],
              ),

              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTimerOption(BuildContext context, String label, Duration duration) {
    return ActionChip(
      backgroundColor: AppTheme.cardBackground,
      side: const BorderSide(color: Colors.white24),
      label: Text(label, style: const TextStyle(color: Colors.white)),
      onPressed: () {
        sleepTimerController.startTimer(duration);
        Navigator.pop(context);
      },
    );
  }
}
