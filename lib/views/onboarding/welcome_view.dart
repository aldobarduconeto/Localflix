import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../controllers/permissions_controller.dart';
import '../../models/system_permission_model.dart';
import '../../utils/theme.dart';

class WelcomeGate extends StatefulWidget {
  final PermissionsController permissionsController;
  final Widget home;
  final Future<void> Function() onContinue;

  const WelcomeGate({
    super.key,
    required this.permissionsController,
    required this.home,
    required this.onContinue,
  });

  @override
  State<WelcomeGate> createState() => _WelcomeGateState();
}

class _WelcomeGateState extends State<WelcomeGate> {
  static const String _welcomePreferenceKey = 'localflix_welcome_seen_v1';

  bool _isLoadingPreference = true;
  bool _hasSeenWelcome = false;
  bool _isStarting = false;
  String? _startupError;

  @override
  void initState() {
    super.initState();
    _loadWelcomeState();
  }

  Future<void> _loadWelcomeState() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final hasSeenWelcome =
          preferences.getBool(_welcomePreferenceKey) ?? false;
      if (!mounted) return;
      setState(() {
        _isLoadingPreference = false;
        _hasSeenWelcome = hasSeenWelcome;
      });
      if (hasSeenWelcome) await _startHome();
    } catch (error) {
      debugPrint(
          'Não foi possível carregar o estado da tela de boas-vindas: $error');
      if (mounted) {
        setState(() {
          _isLoadingPreference = false;
          _hasSeenWelcome = false;
        });
      }
    }
  }

  Future<void> _completeWelcome() async {
    if (_isStarting) return;
    setState(() {
      _isStarting = true;
      _startupError = null;
    });

    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_welcomePreferenceKey, true);
    } catch (error) {
      debugPrint('Não foi possível salvar a conclusão das boas-vindas: $error');
    }

    await _startHome();
  }

  Future<void> _startHome() async {
    if (!_isStarting && mounted) {
      setState(() => _isStarting = true);
    }
    try {
      await widget.onContinue();
      if (!mounted) return;
      setState(() {
        _hasSeenWelcome = true;
        _isStarting = false;
      });
    } catch (error) {
      debugPrint('Falha ao iniciar os serviços do LocalFlix: $error');
      if (!mounted) return;
      setState(() {
        _hasSeenWelcome = false;
        _isStarting = false;
        _startupError =
            'Não foi possível iniciar alguns serviços. Tente novamente.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingPreference || (_hasSeenWelcome && _isStarting)) {
      return const _WelcomeLoadingView();
    }
    if (_hasSeenWelcome) return widget.home;

    return WelcomeView(
      permissionsController: widget.permissionsController,
      isStarting: _isStarting,
      startupError: _startupError,
      onContinue: _completeWelcome,
    );
  }
}

class WelcomeView extends StatefulWidget {
  final PermissionsController permissionsController;
  final bool isStarting;
  final String? startupError;
  final Future<void> Function() onContinue;

  const WelcomeView({
    super.key,
    required this.permissionsController,
    required this.isStarting,
    required this.onContinue,
    this.startupError,
  });

  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends State<WelcomeView> {
  final Set<AppPermissionType> _pendingRequests = {};

  Future<void> _requestPermission(SystemPermissionItem permission) async {
    if (_pendingRequests.contains(permission.type)) return;
    setState(() => _pendingRequests.add(permission.type));

    try {
      if (permission.isPermanentlyDenied) {
        await widget.permissionsController.openSystemSettings();
      } else {
        final granted = await widget.permissionsController
            .requestPermission(permission.type);
        if (!granted && mounted) {
          _showMessage(
            'Acesso não concedido. Você ainda pode escolher arquivos individualmente pelo seletor do sistema.',
          );
        }
      }
    } catch (error) {
      if (mounted)
        _showMessage('Não foi possível solicitar a permissão: $error');
    } finally {
      if (mounted) setState(() => _pendingRequests.remove(permission.type));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF090A0E), Color(0xFF17111A), Color(0xFF090A0E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final contentWidth =
                  (constraints.maxWidth - 40).clamp(0, 980).toDouble();
              return SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHero(),
                        const SizedBox(height: 32),
                        const Text(
                          'Tudo para assistir e ouvir, em um só lugar',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 14),
                        _buildFeatures(contentWidth),
                        const SizedBox(height: 30),
                        _buildPermissionsCard(),
                        const SizedBox(height: 14),
                        _buildNetworkDisclosure(),
                        if (widget.startupError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            widget.startupError!,
                            style: const TextStyle(color: Colors.amberAccent),
                          ),
                        ],
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed:
                                widget.isStarting || _pendingRequests.isNotEmpty
                                    ? null
                                    : widget.onContinue,
                            icon: widget.isStarting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.play_arrow_rounded),
                            label: Text(
                              widget.isStarting
                                  ? 'Preparando o LocalFlix...'
                                  : 'Entrar no LocalFlix',
                            ),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              textStyle: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Center(
                          child: Text(
                            'Permissões são opcionais. Você pode continuar sem concedê-las.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppTheme.textSecondary, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryRed.withValues(alpha: 0.3),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(Icons.movie_filter_rounded,
              size: 34, color: Colors.white),
        ),
        const SizedBox(width: 16),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LocalFlix',
                style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1),
              ),
              SizedBox(height: 3),
              Text(
                'Seu entretenimento. Seu controle.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeatures(double availableWidth) {
    final cardWidth =
        availableWidth >= 700 ? (availableWidth - 14) / 2 : availableWidth;
    const features = [
      _WelcomeFeature(
        icon: Icons.video_library_outlined,
        title: 'Biblioteca pessoal',
        description:
            'Organize e reproduza filmes, séries e músicas dos arquivos que você escolher.',
      ),
      _WelcomeFeature(
        icon: Icons.live_tv_rounded,
        title: 'Ao vivo e streaming',
        description:
            'Acesse canais ao vivo e descubra filmes e séries disponíveis em serviços online.',
      ),
      _WelcomeFeature(
        icon: Icons.high_quality_rounded,
        title: 'Player ajustável',
        description:
            'Controle qualidade quando a fonte permitir, legendas, avanço e retomada da reprodução.',
      ),
      _WelcomeFeature(
        icon: Icons.queue_music_rounded,
        title: 'Música e coleções',
        description:
            'Explore playlists, pesquise faixas e mantenha suas favoritas organizadas.',
      ),
      _WelcomeFeature(
        icon: Icons.search_rounded,
        title: 'Busca e descoberta',
        description:
            'Pesquise sua biblioteca e, quando estiver online, consulte catálogos e metadados.',
      ),
      _WelcomeFeature(
        icon: Icons.gamepad_rounded,
        title: 'Controle flexível',
        description:
            'Use toque, teclado, controle remoto ou gamepad para navegar e reproduzir.',
      ),
    ];

    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: features
          .map((feature) =>
              SizedBox(width: cardWidth, child: _FeatureCard(feature: feature)))
          .toList(),
    );
  }

  Widget _buildPermissionsCard() {
    return _DisclosureCard(
      icon: Icons.verified_user_outlined,
      title: 'Arquivos e permissões',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Nenhuma permissão é solicitada automaticamente. No Android, vídeo e áudio são pedidos separadamente quando a versão do sistema oferece permissões distintas; versões antigas podem usar uma permissão compartilhada para mídia. Não solicitamos acesso amplo a todos os arquivos.',
            style: TextStyle(color: AppTheme.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: widget.permissionsController,
            builder: (context, _) {
              final controller = widget.permissionsController;
              return Column(
                children: [
                  if (controller.isCheckingPermissions)
                    const LinearProgressIndicator(minHeight: 2),
                  for (final permission in controller.permissions)
                    _PermissionRow(
                      permission: permission,
                      isPending: _pendingRequests.contains(permission.type),
                      onPressed: () => _requestPermission(permission),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          const Text(
            'No iOS, Windows, macOS, Linux e navegador, o seletor nativo pede acesso somente aos arquivos ou pastas escolhidos. Acesso à mídia não é necessário para entrar.',
            style:
                TextStyle(color: AppTheme.textMuted, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkDisclosure() {
    return const _DisclosureCard(
      icon: Icons.wifi_rounded,
      title: 'Recursos que usam internet',
      child: Text(
        'Ao escolher Entrar, o app carrega catálogos online e pode verificar atualizações em segundo plano. Catálogos, busca de música, metadados e streams enviam solicitações aos respectivos serviços. O Android declara a permissão de internet na instalação; iOS, desktops e navegadores não oferecem um pedido geral de permissão de rede. Os arquivos locais continuam disponíveis sem reprodução online.',
        style: TextStyle(color: AppTheme.textSecondary, height: 1.45),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final SystemPermissionItem permission;
  final bool isPending;
  final VoidCallback onPressed;

  const _PermissionRow({
    required this.permission,
    required this.isPending,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = !permission.isRequestable
        ? AppTheme.accentCyan
        : permission.isGranted
            ? Colors.greenAccent
            : Colors.amber;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Row(
        children: [
          Icon(permission.icon, color: statusColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(permission.title,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 3),
                Text(
                  permission.description,
                  style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isPending)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (permission.isRequestable && !permission.isGranted)
            TextButton(
              onPressed: onPressed,
              child: Text(
                  permission.isPermanentlyDenied ? 'Ajustes' : 'Solicitar'),
            )
          else
            Text(
              permission.isRequestable ? 'Concedida' : 'Sob demanda',
              style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600),
            ),
        ],
      ),
    );
  }
}

class _DisclosureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _DisclosureCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.accentCyan, size: 21),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _WelcomeFeature {
  final IconData icon;
  final String title;
  final String description;

  const _WelcomeFeature({
    required this.icon,
    required this.title,
    required this.description,
  });
}

class _FeatureCard extends StatelessWidget {
  final _WelcomeFeature feature;

  const _FeatureCard({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 128),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(feature.icon, color: AppTheme.primaryRedLight, size: 24),
          const SizedBox(height: 10),
          Text(feature.title,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text(
            feature.description,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _WelcomeLoadingView extends StatelessWidget {
  const _WelcomeLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Preparando o LocalFlix...'),
          ],
        ),
      ),
    );
  }
}
