import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../../controllers/app_update_controller.dart';
import '../../utils/theme.dart';
import '../../widgets/tv_focusable.dart';

class UpdateDialog extends StatelessWidget {
  final AppUpdateController updateController;

  const UpdateDialog({
    super.key,
    required this.updateController,
  });

  static void show(BuildContext context, AppUpdateController controller) {
    showDialog(
      context: context,
      barrierDismissible: !controller.isDownloading,
      builder: (ctx) => UpdateDialog(updateController: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: updateController,
      builder: (context, _) {
        final release = updateController.latestRelease;
        final isDownloading = updateController.isDownloading;
        final progress = updateController.downloadProgress;
        final status = updateController.statusMessage ?? '';

        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Dialog(
            backgroundColor: const Color(0xFF161622).withValues(alpha: 0.95),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: AppTheme.accentCyan.withValues(alpha: 0.3), width: 1.2),
            ),
            child: Container(
              padding: const EdgeInsets.all(22),
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.accentCyan.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.4)),
                        ),
                        child: const Icon(Icons.system_update_rounded, color: AppTheme.accentCyan, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nova Versão Disponível!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Text(
                                  'v${AppUpdateController.currentVersion}',
                                  style: TextStyle(color: Colors.white54, fontSize: 12),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 6),
                                  child: Icon(Icons.arrow_forward_rounded, size: 12, color: AppTheme.accentCyan),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Colors.greenAccent.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: Colors.greenAccent, width: 0.8),
                                  ),
                                  child: Text(
                                    release?.tagName ?? 'Atualização',
                                    style: const TextStyle(
                                      color: Colors.greenAccent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Release Name & Changelog Box
                  if (release != null) ...[
                    Text(
                      release.releaseName,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 160),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF101018),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          release.body,
                          style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Download Progress
                  if (isDownloading) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress > 0 ? progress : null,
                        minHeight: 8,
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accentCyan),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        status,
                        style: const TextStyle(color: AppTheme.accentCyan, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Actions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (!isDownloading) ...[
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Mais Tarde', style: TextStyle(color: Colors.white60)),
                        ),
                        const SizedBox(width: 8),
                      ],
                      TvFocusable(
                        onTap: isDownloading
                            ? null
                            : () async {
                                final success = await updateController.downloadAndInstall();
                                if (success && context.mounted) {
                                  Navigator.pop(context);
                                }
                              },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.accentCyan,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isDownloading ? Icons.hourglass_top_rounded : Icons.download_rounded,
                                color: Colors.black,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isDownloading ? 'Baixando...' : 'Baixar e Atualizar',
                                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
