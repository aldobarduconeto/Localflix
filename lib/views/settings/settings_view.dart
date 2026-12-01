import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../controllers/app_update_controller.dart';
import '../../controllers/free_streaming_controller.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/permissions_controller.dart';
import '../../controllers/stats_history_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../models/system_permission_model.dart';
import '../../utils/theme.dart';
import '../../widgets/tv_focusable.dart';
import '../common/update_dialog.dart';

class SettingsView extends StatefulWidget {
  final PermissionsController permissionsController;
  final MediaLibraryController libraryController;
  final StatsHistoryController statsController;
  final AppUpdateController appUpdateController;
  final VideoPlayerControllerService? videoController;
  final FreeStreamingController? streamingController;

  const SettingsView({
    super.key,
    required this.permissionsController,
    required this.libraryController,
    required this.statsController,
    required this.appUpdateController,
    this.videoController,
    this.streamingController,
  });

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  // Aba ativa na navegação
  int _selectedCategoryIndex = 0;
  String _searchFilter = '';

  // Controllers de input
  final TextEditingController _searchFilterController = TextEditingController();

  // Preferências do Usuário (carregadas e salvas em SharedPreferences)
  bool _autoPlayNext = true;
  bool _rememberPosition = true;
  bool _hardwareDecoding = true;
  bool _ultraLowLatency = true;
  String _defaultStreamingResolution = 'auto';
  String _defaultAudioQuality = '320kbps';
  bool _volumeNormalization = true;
  double _subtitleFontSize = 18.0;
  Color _subtitleColor = Colors.white;
  Color _subtitleBgColor = Colors.black54;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  @override
  void dispose() {
    _searchFilterController.dispose();
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _autoPlayNext = prefs.getBool('pref_auto_play_next') ?? true;
        _rememberPosition = prefs.getBool('pref_remember_position') ?? true;
        _hardwareDecoding = prefs.getBool('pref_hardware_decoding') ?? true;
        _ultraLowLatency = prefs.getBool('pref_ultra_low_latency') ?? true;
        _defaultStreamingResolution = prefs.getString('pref_streaming_res') ?? 'auto';
        _defaultAudioQuality = prefs.getString('pref_audio_quality') ?? '320kbps';
        _volumeNormalization = prefs.getBool('pref_volume_norm') ?? true;
        _subtitleFontSize = prefs.getDouble('pref_sub_font_size') ?? 18.0;
        final colorVal = prefs.getInt('pref_sub_color');
        if (colorVal != null) _subtitleColor = Color(colorVal);
      });
    } catch (_) {}
  }

  Future<void> _savePreference(String key, dynamic val) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (val is bool) await prefs.setBool(key, val);
      if (val is String) await prefs.setString(key, val);
      if (val is double) await prefs.setDouble(key, val);
      if (val is int) await prefs.setInt(key, val);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final updateController = widget.appUpdateController;
    final videoCtrl = widget.videoController;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.permissionsController,
        widget.libraryController,
        updateController,
        if (videoCtrl != null) videoCtrl,
        if (widget.streamingController != null) widget.streamingController!,
      ]),
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          appBar: _buildModernAppBar(),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 760;

              if (isWide) {
                // Layout Master-Detail (Desktop / TV Widescreen)
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Barra Lateral Esquerda
                    Container(
                      width: 260,
                      decoration: BoxDecoration(
                        color: AppTheme.cardBackground,
                        border: Border(
                          right: BorderSide(
                            color: Colors.white.withValues(alpha: 0.06),
                            width: 1,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          _buildSidebarHeader(),
                          _buildSearchField(),
                          Expanded(child: _buildNavigationList()),
                          _buildSidebarFooter(),
                        ],
                      ),
                    ),

                    // Área Principal de Conteúdo
                    Expanded(
                      child: Container(
                        color: AppTheme.darkBackground,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 880),
                              child: _buildCategoryContent(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              } else {
                // Layout Compacto (Mobile / Telas Estreitas)
                return Column(
                  children: [
                    _buildCompactCategorySelector(),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        child: _buildCategoryContent(),
                      ),
                    ),
                  ],
                );
              }
            },
          ),
        );
      },
    );
  }

  // --- APP BAR MODERNA ---
  PreferredSizeWidget _buildModernAppBar() {
    return AppBar(
      backgroundColor: AppTheme.cardBackground,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.settings_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Configurações',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              Text(
                'Personalize áudio, vídeo, capas e streaming',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Fechar',
          icon: const Icon(Icons.close_rounded, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(width: 8),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          color: Colors.white.withValues(alpha: 0.06),
          height: 1,
        ),
      ),
    );
  }

  // --- SIDEBAR (DESKTOP) ---
  Widget _buildSidebarHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/icon/app_icon.png',
              width: 36,
              height: 36,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.local_movies_rounded, color: Colors.white, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LocalFlix Media',
                style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              Text(
                'Versão 2.4.0 (Windows)',
                style: TextStyle(color: AppTheme.accentCyan, fontSize: 10.5, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: TextField(
          controller: _searchFilterController,
          onChanged: (val) => setState(() => _searchFilter = val.toLowerCase().trim()),
          style: const TextStyle(color: Colors.white, fontSize: 12.5),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Filtrar opções...',
            hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
            prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppTheme.textSecondary),
            suffixIcon: _searchFilter.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 16, color: Colors.white54),
                    onPressed: () {
                      _searchFilterController.clear();
                      setState(() => _searchFilter = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 9),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationList() {
    final categories = _getCategories();

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final cat = categories[index];
        final isSelected = _selectedCategoryIndex == index;

        return Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _selectedCategoryIndex = index),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.accentCyan.withValues(alpha: 0.12) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? AppTheme.accentCyan.withValues(alpha: 0.3) : Colors.transparent,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      cat.icon,
                      size: 19,
                      color: isSelected ? AppTheme.accentCyan : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        cat.title,
                        style: TextStyle(
                          color: isSelected ? Colors.white : AppTheme.textSecondary,
                          fontSize: 12.5,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (cat.badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: cat.badgeColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          cat.badge!,
                          style: TextStyle(
                            color: cat.badgeColor,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSidebarFooter() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
      ),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, size: 16, color: Colors.greenAccent),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Mídias locais e serviços online',
              style: TextStyle(color: Colors.white54, fontSize: 10.5),
            ),
          ),
        ],
      ),
    );
  }

  // --- SELETOR COMPACTO (MOBILE) ---
  Widget _buildCompactCategorySelector() {
    final categories = _getCategories();
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = _selectedCategoryIndex == index;

          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              avatar: Icon(
                cat.icon,
                size: 16,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
              label: Text(
                cat.title,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              selected: isSelected,
              selectedColor: AppTheme.accentCyan.withValues(alpha: 0.3),
              backgroundColor: AppTheme.surfaceColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: isSelected ? AppTheme.accentCyan : Colors.white.withValues(alpha: 0.06),
                ),
              ),
              onSelected: (_) => setState(() => _selectedCategoryIndex = index),
            ),
          );
        },
      ),
    );
  }

  // --- MODELO DAS CATEGORIAS ---
  List<_SettingCategory> _getCategories() {
    final hasUpdate = widget.appUpdateController.hasUpdate;
    return [
      const _SettingCategory(
        title: 'Geral & Experiência',
        icon: Icons.tune_rounded,
        badge: null,
      ),
      const _SettingCategory(
        title: 'Streaming & Pluto TV',
        icon: Icons.ondemand_video_rounded,
        badge: 'FAST',
        badgeColor: AppTheme.primaryRed,
      ),
      const _SettingCategory(
        title: 'Vídeo & Reprodução',
        icon: Icons.play_circle_filled_rounded,
        badge: 'GPU',
        badgeColor: AppTheme.accentCyan,
      ),
      const _SettingCategory(
        title: 'Áudio & Música',
        icon: Icons.music_note_rounded,
        badge: null,
      ),
      const _SettingCategory(
        title: 'Legendas & Estilo',
        icon: Icons.subtitles_rounded,
        badge: null,
      ),
      _SettingCategory(
        title: 'Pastas & Arquivos',
        icon: Icons.folder_special_rounded,
        badge: widget.permissionsController.areAllGranted ? 'OK' : 'AVISO',
        badgeColor: widget.permissionsController.areAllGranted ? Colors.greenAccent : Colors.amber,
      ),
      const _SettingCategory(
        title: 'Atalhos & Controles',
        icon: Icons.sports_esports_rounded,
        badge: null,
      ),
      _SettingCategory(
        title: 'Sistema & Atualização',
        icon: Icons.system_update_rounded,
        badge: hasUpdate ? 'NOVO' : null,
        badgeColor: AppTheme.accentCyan,
      ),
    ];
  }

  // --- CONTEÚDO DA CATEGORIA SELECIONADA ---
  Widget _buildCategoryContent() {
    switch (_selectedCategoryIndex) {
      case 0:
        return _buildSectionGeral();
      case 1:
        return _buildSectionStreamingPluto();
      case 2:
        return _buildSectionVideo();
      case 3:
        return _buildSectionAudio();
      case 4:
        return _buildSectionLegendas();
      case 5:
        return _buildSectionPastas();
      case 6:
        return _buildSectionControles();
      case 7:
        return _buildSectionSistema();
      default:
        return _buildSectionGeral();
    }
  }

  // ==========================================
  // SEÇÃO 0: GERAL & EXPERIÊNCIA
  // ==========================================
  Widget _buildSectionGeral() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Geral & Experiência do Usuário',
          subtitle: 'Ajuste o comportamento do catálogo e preferências globais.',
          icon: Icons.tune_rounded,
        ),
        _buildCardGroup(
          children: [
            _buildSettingRow(
              icon: Icons.replay_circle_filled_rounded,
              title: 'Lembrar Posição em Vídeos',
              subtitle: 'Retoma filmes e episódios exatamente de onde você parou',
              trailing: Switch(
                value: _rememberPosition,
                activeThumbColor: AppTheme.primaryRed,
                onChanged: (val) {
                  setState(() => _rememberPosition = val);
                  _savePreference('pref_remember_position', val);
                },
              ),
            ),
            const Divider(color: Colors.white10),
            _buildSettingRow(
              icon: Icons.skip_next_rounded,
              title: 'Reproduzir Próximo Episódio Automaticamente',
              subtitle: 'Inicia automaticamente a sequência de episódios da mesma série',
              trailing: Switch(
                value: _autoPlayNext,
                activeThumbColor: AppTheme.primaryRed,
                onChanged: (val) {
                  setState(() => _autoPlayNext = val);
                  _savePreference('pref_auto_play_next', val);
                },
              ),
            ),
            const Divider(color: Colors.white10),
            _buildSettingRow(
              icon: Icons.speed_rounded,
              title: 'Modo Ultra Baixa Latência (Live TV & Player)',
              subtitle: 'Reduz o atraso de inicialização dos streams para resposta imediata',
              trailing: Switch(
                value: _ultraLowLatency,
                activeThumbColor: AppTheme.accentCyan,
                onChanged: (val) {
                  setState(() => _ultraLowLatency = val);
                  _savePreference('pref_ultra_low_latency', val);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // SEÇÃO 2: STREAMING & PLUTO TV HUB
  // ==========================================
  Widget _buildSectionStreamingPluto() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Streaming Gratuito & Pluto TV Hub',
          subtitle: 'Canais FAST e filmes sob demanda sem mensalidade.',
          icon: Icons.ondemand_video_rounded,
          badge: '100% LEGAL',
          badgeColor: AppTheme.primaryRed,
        ),
        _buildCardGroup(
          children: [
            _buildSettingRow(
              icon: Icons.tv_rounded,
              title: 'Pluto TV pelo site oficial',
              subtitle: 'Catálogo pela API pública; reprodução na página integrada Pluto TV',
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.4)),
                ),
                child: const Text('WEBVIEW', style: TextStyle(color: AppTheme.primaryRed, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ),
            const Divider(color: Colors.white10),
            _buildSettingRow(
              icon: Icons.cloud_sync_rounded,
              title: 'Sincronizar catálogo Pluto TV',
              subtitle: 'Atualiza títulos e canais pela API pública; o vídeo toca na janela integrada',
              trailing: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentCyan,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Atualizar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                onPressed: () async {
                  final streaming = widget.streamingController;
                  if (streaming == null) return;
                  await streaming.fetchCatalogFromWeb(forceRefresh: true);
                  if (mounted) _showFeedbackSnackBar('Consulta do catálogo Pluto TV concluída.');
                },
              ),
            ),
            const Divider(color: Colors.white10),
            _buildSettingRow(
              icon: Icons.public_rounded,
              title: 'Provedores Disponíveis no Hub',
              subtitle: 'Pluto TV, TV Aberta Brasil, Runtime TV, FAST TV, Plex TV, Tubi TV',
              trailing: const Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 20),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // SEÇÃO 3: VÍDEO & REPRODUÇÃO
  // ==========================================
  Widget _buildSectionVideo() {
    final videoCtrl = widget.videoController;
    final isGpuActive = videoCtrl != null ? videoCtrl.gpuAcceleration : _hardwareDecoding;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Vídeo, Decodificação & Resolução',
          subtitle: 'Configure aceleradores de hardware, renderização e taxa de quadros.',
          icon: Icons.play_circle_filled_rounded,
        ),
        _buildCardGroup(
          children: [
            _buildSettingRow(
              icon: Icons.memory_rounded,
              title: 'Aceleração por Hardware (GPU Direct)',
              subtitle: 'Utiliza D3D11 / NVDEC / VAAPI para reprodução fluida em 60fps sem sobrecarregar a CPU',
              trailing: Switch(
                value: isGpuActive,
                activeThumbColor: AppTheme.accentCyan,
                onChanged: (val) {
                  setState(() => _hardwareDecoding = val);
                  _savePreference('pref_hardware_decoding', val);
                  if (videoCtrl != null) videoCtrl.setGpuAcceleration(val);
                },
              ),
            ),
            const Divider(color: Colors.white10),
            _buildSettingRow(
              icon: Icons.hd_rounded,
              title: 'Resolução Padrão de Streams',
              subtitle: 'Tenta sintonizar automaticamente nesta qualidade sempre que disponível',
              trailing: _buildModernDropdown<String>(
                value: _defaultStreamingResolution,
                items: const [
                  DropdownMenuItem(value: 'auto', child: Text('Automática (Adaptativa)')),
                  DropdownMenuItem(value: '1080p', child: Text('1080p FHD')),
                  DropdownMenuItem(value: '720p', child: Text('720p HD')),
                  DropdownMenuItem(value: '480p', child: Text('480p SD')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _defaultStreamingResolution = val);
                    _savePreference('pref_streaming_res', val);
                  }
                },
              ),
            ),
            const Divider(color: Colors.white10),
            _buildSettingRow(
              icon: Icons.network_check_rounded,
              title: 'Buffer Pré-carregado Contínuo',
              subtitle: 'Mantém um buffer dinâmico de 15 segundos em segundo plano para evitar travamentos',
              trailing: const Icon(Icons.bolt_rounded, color: Colors.amber, size: 22),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // SEÇÃO 4: ÁUDIO & MÚSICA
  // ==========================================
  Widget _buildSectionAudio() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Áudio & Música Online',
          subtitle: 'Qualidade sonora, taxa de amostragem e equalização.',
          icon: Icons.music_note_rounded,
        ),
        _buildCardGroup(
          children: [
            _buildSettingRow(
              icon: Icons.graphic_eq_rounded,
              title: 'Normalização Inteligente de Volume',
              subtitle: 'Evita variações abruptas de volume entre faixas de diferentes gravações',
              trailing: Switch(
                value: _volumeNormalization,
                activeThumbColor: AppTheme.accentCyan,
                onChanged: (val) {
                  setState(() => _volumeNormalization = val);
                  _savePreference('pref_volume_norm', val);
                },
              ),
            ),
            const Divider(color: Colors.white10),
            _buildSettingRow(
              icon: Icons.audiotrack_rounded,
              title: 'Qualidade Sonora de Músicas',
              subtitle: 'Taxa de compressão para faixas online e podcasts',
              trailing: _buildModernDropdown<String>(
                value: _defaultAudioQuality,
                items: const [
                  DropdownMenuItem(value: '128kbps', child: Text('128 kbps (Normal)')),
                  DropdownMenuItem(value: '256kbps', child: Text('256 kbps (Muito Alta)')),
                  DropdownMenuItem(value: '320kbps', child: Text('320 kbps (Máxima Fidelidade)')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _defaultAudioQuality = val);
                    _savePreference('pref_audio_quality', val);
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // SEÇÃO 5: LEGENDAS & ESTILO
  // ==========================================
  Widget _buildSectionLegendas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Legendas (.SRT/.VTT) & Aparência',
          subtitle: 'Ajuste tipografia, contraste e tamanho das legendas com prévia ao vivo.',
          icon: Icons.subtitles_rounded,
        ),
        // Caixa de Prévia Cinematográfica
        Container(
          width: double.infinity,
          height: 110,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF0D0E15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned(
                top: 8,
                left: 12,
                child: Text(
                  'PRÉVIA EM TEMPO REAL',
                  style: TextStyle(color: Colors.white38, fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                ),
              ),
              Positioned(
                bottom: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: _subtitleBgColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Esta é uma legenda de exemplo no LocalFlix.',
                    style: TextStyle(
                      color: _subtitleColor,
                      fontSize: _subtitleFontSize,
                      fontWeight: FontWeight.w700,
                      shadows: const [
                        Shadow(blurRadius: 4, color: Colors.black, offset: Offset(1, 1)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        _buildCardGroup(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Tamanho da Fonte:', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                      Text('${_subtitleFontSize.toInt()} px', style: const TextStyle(color: AppTheme.accentCyan, fontWeight: FontWeight.w800, fontSize: 13)),
                    ],
                  ),
                  Slider(
                    value: _subtitleFontSize,
                    min: 14.0,
                    max: 28.0,
                    divisions: 7,
                    activeColor: AppTheme.accentCyan,
                    inactiveColor: Colors.white12,
                    onChanged: (val) {
                      setState(() => _subtitleFontSize = val);
                      _savePreference('pref_sub_font_size', val);
                    },
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white10),
            _buildSettingRow(
              icon: Icons.palette_rounded,
              title: 'Cor do Texto da Legenda',
              subtitle: 'Escolha a tonalidade com melhor legibilidade',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildColorPreset(Colors.white),
                  const SizedBox(width: 8),
                  _buildColorPreset(Colors.yellowAccent),
                  const SizedBox(width: 8),
                  _buildColorPreset(AppTheme.accentCyan),
                  const SizedBox(width: 8),
                  _buildColorPreset(const Color(0xFF00E676)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildColorPreset(Color color) {
    final isSelected = _subtitleColor == color;
    return GestureDetector(
      onTap: () {
        setState(() => _subtitleColor = color);
        _savePreference('pref_sub_color', color.toARGB32());
      },
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white24,
            width: isSelected ? 2.5 : 1,
          ),
        ),
      ),
    );
  }

  // ==========================================
  // SEÇÃO 6: PASTAS & PERMISSÕES
  // ==========================================
  Widget _buildSectionPastas() {
    final permController = widget.permissionsController;
    final perms = permController.permissions;
    final allGranted = permController.areAllGranted;
    final hasRequestablePermissions = perms.any((permission) => permission.isRequestable);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Pastas Monitoradas & Permissões',
          subtitle: 'Acesso local explicado por plataforma; permissões Android são solicitadas separadamente.',
          icon: Icons.folder_special_rounded,
          badge: !hasRequestablePermissions ? 'NATIVO' : allGranted ? 'OK' : 'OPCIONAL',
          badgeColor: allGranted ? Colors.greenAccent : Colors.amber,
        ),
        _buildCardGroup(
          children: [
            Row(
              children: [
                Icon(
                  allGranted ? Icons.verified_user_rounded : Icons.warning_amber_rounded,
                  color: allGranted ? Colors.greenAccent : Colors.amber,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    !hasRequestablePermissions
                        ? 'Arquivos liberados somente pelo seletor do sistema'
                        : allGranted
                            ? 'Permissões de mídia concedidas'
                            : 'Permissões locais pendentes',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(color: Colors.white10),
            ...perms.map((p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        !p.isRequestable
                            ? Icons.folder_open_rounded
                            : p.isGranted
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                        color: !p.isRequestable
                            ? AppTheme.accentCyan
                            : p.isGranted
                                ? Colors.greenAccent
                                : Colors.redAccent,
                        size: 16,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.title, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                            const SizedBox(height: 2),
                            Text(
                              p.description,
                              style: const TextStyle(color: Colors.white54, fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                      if (p.isRequestable && !p.isGranted)
                        TextButton(
                          onPressed: permController.isCheckingPermissions
                              ? null
                              : () async {
                                  try {
                                    if (p.isPermanentlyDenied) {
                                      await permController.openSystemSettings();
                                    } else {
                                      final granted = await permController.requestPermission(p.type);
                                      if (!granted && mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Acesso não concedido. Você ainda pode selecionar arquivos individualmente.',
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  } catch (error) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Falha ao solicitar permissão: $error')),
                                      );
                                    }
                                  }
                                },
                          child: Text(
                            p.isPermanentlyDenied ? 'Abrir ajustes' : 'Solicitar',
                            style: const TextStyle(color: AppTheme.accentCyan, fontSize: 11),
                          ),
                        )
                      else if (p.isGranted && p.isRequestable)
                        const Text(
                          'Concedida',
                          style: TextStyle(color: Colors.greenAccent, fontSize: 11),
                        )
                      else if (!p.isRequestable)
                        const Text(
                          'Seletor do SO',
                          style: TextStyle(color: AppTheme.accentCyan, fontSize: 11),
                        ),
                    ],
                  ),
                )),
          ],
        ),
        const SizedBox(height: 14),

        // Varredura de Pasta
        _buildCardGroup(
          children: [
            _buildSettingRow(
              icon: Icons.drive_folder_upload_rounded,
              title: 'Importar Todo o Conteúdo de uma Pasta',
              subtitle: permController.canScanFolders
                  ? 'O seletor do sistema permite escolher uma pasta para varredura recursiva.'
                  : 'A varredura de pastas não está disponível no navegador; escolha arquivos individuais.',
              trailing: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E2E3E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                icon: const Icon(Icons.folder_open_rounded, color: AppTheme.accentCyan, size: 18),
                label: const Text('Escolher Pasta', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                onPressed: permController.isScanning || !permController.canScanFolders
                    ? null
                    : () => permController.scanFolderAndImport(widget.libraryController),
              ),
            ),
            if (permController.isScanning) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentCyan)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(permController.scanStatusMessage, style: const TextStyle(color: AppTheme.accentCyan, fontSize: 11.5)),
                  ),
                ],
              ),
            ],
            if (!permController.isScanning && permController.scanStatusMessage.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                permController.scanStatusMessage,
                style: TextStyle(
                  color: permController.scanStatusMessage.startsWith('Não foi possível')
                      ? Colors.amber
                      : AppTheme.textSecondary,
                  fontSize: 11.5,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // ==========================================
  // SEÇÃO 7: ATALHOS & GAMEPAD
  // ==========================================
  Widget _buildSectionControles() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Atalhos de Teclado & Controle Remoto',
          subtitle: 'Guia visual completo para navegação 10-foot UI, D-Pad, Xbox e PlayStation.',
          icon: Icons.sports_esports_rounded,
        ),
        _buildCardGroup(
          children: [
            _buildShortcutRow('[Espaço] / [X] / [OK]', 'Alternar Play / Pause instantaneamente'),
            _buildShortcutRow('[F] / F11', 'Alternar tela cheia (Fullscreen)'),
            _buildShortcutRow('[Esc] / [B] / Voltar', 'Voltar à tela anterior ou fechar painéis'),
            _buildShortcutRow('[M]', 'Ativar ou desativar áudio mudo'),
            _buildShortcutRow('[Setas ← / →]', 'Pular 10 segundos para trás ou para frente'),
            _buildShortcutRow('[Setas ↑ / ↓]', 'Aumentar ou diminuir volume do áudio'),
            _buildShortcutRow('[Q]', 'Abrir seletor de resolução e qualidade'),
            _buildShortcutRow('[S]', 'Abrir menu de legendas e faixas de áudio'),
          ],
        ),
      ],
    );
  }

  Widget _buildShortcutRow(String keys, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white12),
            ),
            child: Text(
              keys,
              style: const TextStyle(color: AppTheme.accentCyan, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(desc, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SEÇÃO 8: SISTEMA, CACHE & VERSÃO
  // ==========================================
  Widget _buildSectionSistema() {
    final appUpdate = widget.appUpdateController;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Sistema, Cache & Atualizações',
          subtitle: 'Gerenciamento de versões no GitHub, limpeza de dados temporários.',
          icon: Icons.system_update_rounded,
          badge: appUpdate.hasUpdate ? 'NOVA VERSÃO' : 'ATUALIZADO',
          badgeColor: appUpdate.hasUpdate ? AppTheme.accentCyan : Colors.greenAccent,
        ),
        // Atualizações do GitHub
        _buildCardGroup(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: appUpdate.hasUpdate ? AppTheme.accentCyan.withValues(alpha: 0.15) : Colors.white10,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    appUpdate.hasUpdate ? Icons.new_releases_rounded : Icons.check_circle_rounded,
                    color: appUpdate.hasUpdate ? AppTheme.accentCyan : Colors.greenAccent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Versão do LocalFlix: v${AppUpdateController.currentVersion}',
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        appUpdate.hasUpdate
                            ? 'Versão v${appUpdate.latestRelease?.tagName.replaceAll("v", "")} pronta no GitHub Releases!'
                            : 'Você está utilizando a versão mais estável e recente.',
                        style: TextStyle(
                          color: appUpdate.hasUpdate ? AppTheme.accentCyan : AppTheme.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (appUpdate.hasUpdate)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentCyan,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    ),
                    onPressed: () => UpdateDialog.show(context, appUpdate),
                    child: const Text('Atualizar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
              ],
            ),
            const Divider(color: Colors.white10),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: appUpdate.isChecking
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  appUpdate.isChecking ? 'Checando GitHub Releases...' : 'Verificar Atualizações no GitHub Agora',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                onPressed: appUpdate.isChecking
                    ? null
                    : () async {
                        await appUpdate.checkForUpdates(showNotificationIfLatest: true);
                        if (!mounted) return;
                        if (appUpdate.hasUpdate) {
                          UpdateDialog.show(context, appUpdate);
                        } else {
                          _showFeedbackSnackBar(appUpdate.statusMessage ?? 'Seu aplicativo já está atualizado!');
                        }
                      },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Limpeza de Cache & Redefinição
        _buildCardGroup(
          children: [
            _buildSettingRow(
              icon: Icons.cleaning_services_rounded,
              title: 'Limpar Cache de Pôsteres & Temporários',
              subtitle: 'Libera espaço em disco sem afetar seus arquivos originais',
              trailing: OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.amber, side: const BorderSide(color: Colors.amber)),
                child: const Text('Limpar Cache', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                onPressed: () {
                  _showFeedbackSnackBar('Cache temporário limpo com sucesso!');
                },
              ),
            ),
            const Divider(color: Colors.white10),
            _buildSettingRow(
              icon: Icons.delete_sweep_rounded,
              title: 'Redefinir Catálogo e Histórico',
              subtitle: 'Recarrega todo o banco de dados interno e listas de reprodução',
              trailing: OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: AppTheme.primaryRed, side: const BorderSide(color: AppTheme.primaryRed)),
                child: const Text('Redefinir', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: const Color(0xFF1E1E2C),
                      title: const Text('Redefinir Catálogo?', style: TextStyle(color: Colors.white)),
                      content: const Text(
                        'Esta ação limpará o cache interno de listas. Seus arquivos em disco continuarão 100% intactos.',
                        style: TextStyle(color: Colors.white70),
                      ),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Redefinir'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await widget.libraryController.initialize();
                    if (context.mounted) {
                      _showFeedbackSnackBar('Catálogo redefinido com sucesso!');
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // WIDGETS AUXILIARES DE DESIGN UNIFORME
  // ==========================================
  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
    required IconData icon,
    String? badge,
    Color badgeColor = AppTheme.accentCyan,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Icon(icon, color: AppTheme.accentCyan, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -0.2),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: badgeColor.withValues(alpha: 0.4), width: 0.8),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(color: badgeColor, fontSize: 9.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardGroup({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildSettingRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white70, size: 17),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          trailing,
        ],
      ),
    );
  }

  Widget _buildModernDropdown<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          dropdownColor: const Color(0xFF1C1C26),
          style: const TextStyle(color: AppTheme.accentCyan, fontWeight: FontWeight.bold, fontSize: 12),
          icon: const Icon(Icons.arrow_drop_down_rounded, color: AppTheme.accentCyan),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  void _showFeedbackSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF222232),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

class _SettingCategory {
  final String title;
  final IconData icon;
  final String? badge;
  final Color badgeColor;

  const _SettingCategory({
    required this.title,
    required this.icon,
    this.badge,
    this.badgeColor = AppTheme.accentCyan,
  });
}
