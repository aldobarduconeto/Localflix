import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../../controllers/cast_controller.dart';
import '../../models/cast_device_model.dart';
import '../../utils/theme.dart';

class CastDeviceSheet extends StatelessWidget {
  final CastController castController;
  final String mediaTitle;

  const CastDeviceSheet({
    super.key,
    required this.castController,
    required this.mediaTitle,
  });

  static void show(BuildContext context, CastController controller, String mediaTitle) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => CastDeviceSheet(
        castController: controller,
        mediaTitle: mediaTitle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: castController,
      builder: (context, _) {
        final cast = castController;
        final connected = cast.connectedDevice;

        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF14141E).withValues(alpha: 0.94),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- CABEÇALHO ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.accentCyan.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            cast.isCasting ? Icons.cast_connected_rounded : Icons.cast_rounded,
                            color: AppTheme.accentCyan,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Transmitir para Dispositivo',
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Reproduzindo: $mediaTitle',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white54, fontSize: 11),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      icon: cast.isSearching
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentCyan),
                            )
                          : const Icon(Icons.refresh_rounded, color: Colors.white70),
                      onPressed: cast.isSearching ? null : () => cast.searchDevices(),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(color: Colors.white10),

                // --- DISPOSITIVO ATUALMENTE CONECTADO ---
                if (connected != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.accentCyan.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cast_connected_rounded, color: AppTheme.accentCyan, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                connected.name,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              Text(
                                'Conectado em ${connected.ipAddress} (${connected.iconName})',
                                style: const TextStyle(color: AppTheme.accentCyan, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => cast.disconnect(),
                          child: const Text('Desconectar', style: TextStyle(color: Colors.redAccent, fontSize: 11)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // --- LISTA DE DISPOSITIVOS DETECTADOS ---
                const Text(
                  'Dispositivos na Rede Local (Wi-Fi):',
                  style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),

                ...cast.discoveredDevices.map((device) {
                  final isThisConnected = connected?.id == device.id;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E2C),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isThisConnected ? AppTheme.accentCyan : Colors.white10,
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        _getDeviceIcon(device.type),
                        color: isThisConnected ? AppTheme.accentCyan : Colors.white70,
                      ),
                      title: Text(
                        device.name,
                        style: TextStyle(
                          color: isThisConnected ? AppTheme.accentCyan : Colors.white,
                          fontWeight: isThisConnected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        '${device.iconName} • ${device.ipAddress}',
                        style: const TextStyle(color: Colors.white38, fontSize: 10),
                      ),
                      trailing: isThisConnected
                          ? const Icon(Icons.check_circle_rounded, color: AppTheme.accentCyan, size: 20)
                          : const Icon(Icons.chevron_right_rounded, color: Colors.white38, size: 20),
                      onTap: () async {
                        await cast.connectToDevice(device);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Transmitindo "$mediaTitle" para ${device.name}!'),
                              backgroundColor: const Color(0xFF1E1E2C),
                            ),
                          );
                          Navigator.pop(context);
                        }
                      },
                    ),
                  );
                }),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _getDeviceIcon(CastDeviceType type) {
    switch (type) {
      case CastDeviceType.chromecast:
        return Icons.cast_rounded;
      case CastDeviceType.smartTv:
        return Icons.tv_rounded;
      case CastDeviceType.dlna:
        return Icons.speaker_group_rounded;
      case CastDeviceType.airplay:
        return Icons.airplay_rounded;
    }
  }
}
