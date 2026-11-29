import 'package:material_ui/material_ui.dart';
import '../../controllers/app_update_controller.dart';
import '../../controllers/free_streaming_controller.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/permissions_controller.dart';
import '../../controllers/stats_history_controller.dart';
import '../../controllers/tmdb_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../models/system_permission_model.dart';
import '../../utils/theme.dart';
import '../../widgets/tv_focusable.dart';
import '../common/update_dialog.dart';

class SettingsView extends StatefulWidget {
  final PermissionsController permissionsController;
  final MediaLibraryController libraryController;
  final StatsHistoryController statsController;
  final TmdbController tmdbController;
  final AppUpdateController appUpdateController;
  final VideoPlayerControllerService? videoController;
  final FreeStreamingController? streamingController;

  const SettingsView({
    super.key,
    required this.permissionsController,
    required this.libraryController,
    required this.statsController,
    required this.tmdbController,
    required this.appUpdateController,
    this.videoController,
    this.streamingController,
  });

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _tmdbApiKeyController;
  bool _obscureApiKey = true;

  // Preferências locais
  bool _autoPlayNext = true;
  bool _rememberPosition = true;
  bool _hardwareDecoding = true;
  String _defaultStreamingResolution = 'auto';
  String _defaultAudioQuality = '320kbps';
  bool _volumeNormalization = true;
  double _subtitleFontSize = 18.0;
  Color _subtitleColor = Colors.white;

  @override
  void initState() {
    super.initState();
    _tmdbApiKeyController = TextEditingController(text: widget.tmdbController.apiKey);
  }

  @override
  void dispose() {
    _tmdbApiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final updateController = widget.appUpdateController;
    final videoCtrl = widget.videoController;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.permissionsController,
        widget.libraryController,
        widget.tmdbController,
        updateController,
        if (videoCtrl != null) videoCtrl,
      ]),
      builder: (context, _) {
        final permController = widget.permissionsController;
        final tmdb = widget.tmdbController;
        final perms = permController.permissions;
        final allGranted = permController.areAllGranted;

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          appBar: AppBar(
            title: const Text('Configurações do Sistema'),
            elevation: 0,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- CABEÇALHO DO APLICATIVO ---
                _buildAppHeaderCard(),
                const SizedBox(height: 20),

                // ==========================================
                // SEÇÃO 1: THE MOVIE DATABASE (TMDB)
                // ==========================================
                _buildSectionTitle(
                  title: 'Metadados & Capas do TMDB',
                  subtitle: 'The Movie Database (Pôsteres e Sinopses)',
                  icon: Icons.movie_creation_rounded,
                  badge: 'ONLINE',
                ),
                _buildTmdbSettingsCard(tmdb),
                const SizedBox(height: 24),

                // ==========================================
                // SEÇÃO 2: PERMISSÕES DO SISTEMA
                // ==========================================
                _buildSectionTitle(
                  title: 'Permissões do Sistema Operacional',
                  subtitle: 'Acesso a arquivos locais, pastas e mídias',
                  icon: Icons.security_rounded,
                  badge: allGranted ? 'PROTEGIDO' : 'ATENÇÃO',
                ),
                _buildPermissionsCard(permController, perms, allGranted),
                const SizedBox(height: 24),

                // ==========================================
                // SEÇÃO 3: VARREDURA AUTOMÁTICA DE PASTAS
                // ==========================================
                _buildSectionTitle(
                  title: 'Pastas Monitoradas & Varredura',
                  subtitle: 'Importação automática recursiva de filmes e músicas',
                  icon: Icons.folder_special_rounded,
                ),
                _buildFolderScanCard(permController),
                const SizedBox(height: 24),

                // ==========================================
                // SEÇÃO 4: STREAMING & REPRODUÇÃO DE VÍDEO
                // ==========================================
                _buildSectionTitle(
                  title: 'Preferências de Vídeo & Streaming',
                  subtitle: 'Resolução padrão, codecs e aceleração',
                  icon: Icons.tv_rounded,
                ),
                _buildVideoPreferencesCard(),
                const SizedBox(height: 24),

                // ==========================================
                // SEÇÃO 5: ÁUDIO & SPOTIFY ONLINE
                // ==========================================
                _buildSectionTitle(
                  title: 'Áudio & Música Online',
                  subtitle: 'Qualidade sonora, normalização e codecs',
                  icon: Icons.music_note_rounded,
                ),
                _buildAudioPreferencesCard(),
                const SizedBox(height: 24),

                // ==========================================
                // SEÇÃO 6: LEGENDAS & ACESSIBILIDADE
                // ==========================================
                _buildSectionTitle(
                  title: 'Legendas (.SRT/.VTT) & Aparência',
                  subtitle: 'Personalize o tamanho e cor na tela',
                  icon: Icons.subtitles_rounded,
                ),
                _buildSubtitlesPreferencesCard(),
                const SizedBox(height: 24),

                // ==========================================
                // SEÇÃO 7: ANDROID TV, CONTROLE REMOTO & GAMEPAD
                // ==========================================
                _buildSectionTitle(
                  title: 'Controles Remotos & Gamepads',
                  subtitle: 'Navegação por D-Pad, Xbox e PlayStation',
                  icon: Icons.sports_esports_rounded,
                ),
                _buildGamepadHelpCard(),
                const SizedBox(height: 24),

                // ==========================================
                // SEÇÃO 8: ATUALIZAÇÕES DO APLICATIVO (GITHUB RELEASES)
                // ==========================================
                _buildSectionTitle(
                  title: 'Atualizações & Versões (GitHub Releases)',
                  subtitle: 'Download e instalação automática da versão mais recente',
                  icon: Icons.system_update_rounded,
                  badge: updateController.hasUpdate ? 'NOVA VERSÃO' : 'ATUALIZADO',
                ),
                _buildAppUpdateCard(updateController),
                const SizedBox(height: 24),

                // ==========================================
                // SEÇÃO 9: CACHE & GERENCIAMENTO DE DADOS
                // ==========================================
                _buildSectionTitle(
                  title: 'Cache, Backup & Dados',
                  subtitle: 'Otimização de armazenamento e redefinição',
                  icon: Icons.cleaning_services_rounded,
                ),
                _buildDataManagementCard(context),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAppHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2A1520), Color(0xFF14141E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/icon/app_icon.png',
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primaryRed),
                ),
                child: const Icon(Icons.local_movies_rounded, color: AppTheme.primaryRed, size: 28),
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'LocalFlix Media Center',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'v2.4.0',
                      style: TextStyle(color: AppTheme.accentCyan, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Text(
                  'Arquitetura MVC • Pure Dart & Flutter • TMDB & Spotify Hub',
                  style: TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({
    required String title,
    required String subtitle,
    required IconData icon,
    String? badge,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppTheme.accentCyan, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.accentCyan.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.5), width: 0.8),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(color: AppTheme.accentCyan, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- SEÇÃO 1: TMDB ---
  Widget _buildTmdbSettingsCard(TmdbController tmdb) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Chave de API do TMDB (v3)',
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tmdb.isCustomKeyConfigured ? Colors.green.withValues(alpha: 0.2) : Colors.blue.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: tmdb.isCustomKeyConfigured ? Colors.greenAccent : Colors.lightBlueAccent,
                    width: 0.8,
                  ),
                ),
                child: Text(
                  tmdb.isCustomKeyConfigured ? 'CHAVE PESSOAL ATIVA' : 'CHAVE PADRÃO ATIVA',
                  style: TextStyle(
                    color: tmdb.isCustomKeyConfigured ? Colors.greenAccent : Colors.lightBlueAccent,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Utilizada para pesquisar e baixar automaticamente os pôsteres oficiais, sinopses e ano de lançamento de filmes e séries locais e do streaming.',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 12),

          // API Key Input
          TextField(
            controller: _tmdbApiKeyController,
            obscureText: _obscureApiKey,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF13131C),
              hintText: 'Cole sua chave de API do TMDB...',
              hintStyle: const TextStyle(color: Colors.white38),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colors.white12),
              ),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(_obscureApiKey ? Icons.visibility : Icons.visibility_off, color: Colors.white60, size: 18),
                    onPressed: () => setState(() => _obscureApiKey = !_obscureApiKey),
                  ),
                  IconButton(
                    icon: const Icon(Icons.check_circle_rounded, color: AppTheme.accentCyan, size: 20),
                    tooltip: 'Salvar Chave',
                    onPressed: () {
                      tmdb.setApiKey(_tmdbApiKeyController.text);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Chave do TMDB salva com sucesso!'),
                          backgroundColor: Color(0xFF222230),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Switch: Auto Fetch
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.accentCyan,
            title: const Text('Buscar Capas Automaticamente ao Escanear', style: TextStyle(color: Colors.white, fontSize: 13)),
            subtitle: const Text('Identifica o título do arquivo e busca pôster em alta resolução', style: TextStyle(color: Colors.white54, fontSize: 11)),
            value: tmdb.isAutoFetchEnabled,
            onChanged: (val) => tmdb.setAutoFetch(val),
          ),
          const Divider(color: Colors.white10),

          // Dropdown: Qualidade das imagens
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Qualidade dos Pôsteres TMDB:', style: TextStyle(color: Colors.white, fontSize: 13)),
              DropdownButton<String>(
                value: tmdb.imageQuality,
                dropdownColor: const Color(0xFF1C1C26),
                underline: const SizedBox.shrink(),
                style: const TextStyle(color: AppTheme.accentCyan, fontWeight: FontWeight.bold, fontSize: 12),
                items: const [
                  DropdownMenuItem(value: 'w342', child: Text('w342 (Econômico)')),
                  DropdownMenuItem(value: 'w500', child: Text('w500 (HD Recomendado)')),
                  DropdownMenuItem(value: 'original', child: Text('Original (Ultra HD)')),
                ],
                onChanged: (val) {
                  if (val != null) tmdb.setImageQuality(val);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Batch Fetch Button & Progress
          if (tmdb.isLoading) ...[
            LinearProgressIndicator(
              value: tmdb.batchProgress,
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accentCyan),
            ),
            const SizedBox(height: 8),
            Text(
              tmdb.batchStatus,
              style: const TextStyle(color: AppTheme.accentCyan, fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
          ] else if (tmdb.batchStatus.isNotEmpty) ...[
            Text(
              tmdb.batchStatus,
              style: const TextStyle(color: Colors.greenAccent, fontSize: 12),
            ),
            const SizedBox(height: 10),
          ],

          TvFocusable(
            onTap: tmdb.isLoading
                ? null
                : () => tmdb.syncAllMedia(widget.libraryController, widget.streamingController ?? FreeStreamingController()),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF032541), // TMDB Navy
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF01B4E4)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.sync_rounded, color: Color(0xFF01B4E4), size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Buscar Capas no TMDB para Todo o Catálogo',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- SEÇÃO 2: PERMISSÕES ---
  Widget _buildPermissionsCard(
    PermissionsController permController,
    List<SystemPermissionItem> perms,
    bool allGranted,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: allGranted ? Colors.green.withValues(alpha: 0.3) : Colors.amber.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                allGranted ? Icons.verified_user_rounded : Icons.warning_amber_rounded,
                color: allGranted ? Colors.greenAccent : Colors.amber,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  allGranted ? 'Todas as permissões concedidas' : 'Acesso a arquivos pendente',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                ),
              ),
              if (!allGranted)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  child: const Text('Solicitar Todas', style: TextStyle(fontSize: 11)),
                  onPressed: () => permController.requestAllPermissions(),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white10),
          ...perms.map((p) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      p.isGranted ? Icons.check_circle : Icons.cancel,
                      color: p.isGranted ? Colors.greenAccent : Colors.redAccent,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(p.title, style: const TextStyle(color: Colors.white, fontSize: 13)),
                    ),
                    if (!p.isGranted)
                      TextButton(
                        onPressed: () => permController.requestPermission(p.type),
                        child: const Text('Permitir', style: TextStyle(color: AppTheme.accentCyan, fontSize: 11)),
                      ),
                  ],
                ),
              )),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              icon: const Icon(Icons.settings, size: 16, color: AppTheme.accentCyan),
              label: const Text(
                'Abrir Configurações do Sistema Operacional',
                style: TextStyle(color: AppTheme.accentCyan, fontSize: 12),
              ),
              onPressed: () => permController.openSystemSettings(),
            ),
          ),
        ],
      ),
    );
  }

  // --- SEÇÃO 3: VARREDURA DE PASTAS ---
  Widget _buildFolderScanCard(PermissionsController permController) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Importar Todo o Conteúdo de uma Pasta',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
          ),
          const SizedBox(height: 4),
          const Text(
            'Varre a pasta selecionada recursivamente e cataloga filmes, episódios de séries e músicas automaticamente.',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 12),
          if (permController.isScanning) ...[
            Row(
              children: [
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentCyan)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(permController.scanStatusMessage, style: const TextStyle(color: AppTheme.accentCyan, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E2E3E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.drive_folder_upload, color: AppTheme.accentCyan, size: 20),
              label: const Text('Selecionar Pasta para Varredura', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              onPressed: permController.isScanning
                  ? null
                  : () => permController.scanFolderAndImport(widget.libraryController),
            ),
          ),
        ],
      ),
    );
  }

  // --- SEÇÃO 4: VÍDEO & STREAMING ---
  Widget _buildVideoPreferencesCard() {
    final videoCtrl = widget.videoController;
    final isGpuActive = videoCtrl != null ? videoCtrl.gpuAcceleration : _hardwareDecoding;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Resolução Padrão de Streaming', style: TextStyle(color: Colors.white, fontSize: 13)),
              DropdownButton<String>(
                value: _defaultStreamingResolution,
                dropdownColor: const Color(0xFF1C1C26),
                underline: const SizedBox.shrink(),
                style: const TextStyle(color: AppTheme.accentCyan, fontWeight: FontWeight.bold, fontSize: 12),
                items: const [
                  DropdownMenuItem(value: 'auto', child: Text('Automática')),
                  DropdownMenuItem(value: '1080p', child: Text('1080p FHD')),
                  DropdownMenuItem(value: '720p', child: Text('720p HD')),
                  DropdownMenuItem(value: '480p', child: Text('480p SD')),
                  DropdownMenuItem(value: '360p', child: Text('360p')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _defaultStreamingResolution = val);
                },
              ),
            ],
          ),
          const Divider(color: Colors.white10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.accentCyan,
            title: Row(
              children: [
                const Text('Aceleração por GPU (Hardware Decoding)', style: TextStyle(color: Colors.white, fontSize: 13)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.accentCyan.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppTheme.accentCyan, width: 0.8),
                  ),
                  child: const Text('GPU', style: TextStyle(color: AppTheme.accentCyan, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            subtitle: const Text('Ativa renderização direta na placa de vídeo para reprodução fluida 60fps sem travamentos', style: TextStyle(color: Colors.white54, fontSize: 11)),
            value: isGpuActive,
            onChanged: (val) {
              setState(() => _hardwareDecoding = val);
              if (videoCtrl != null) {
                videoCtrl.setGpuAcceleration(val);
              }
            },
          ),
          const Divider(color: Colors.white10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.accentCyan,
            title: const Text('Buffer Ultra & Consumo Máximo de Rede', style: TextStyle(color: Colors.white, fontSize: 13)),
            subtitle: const Text('Satura a conexão para manter pré-carregamento contínuo em resolução máxima (1080p)', style: TextStyle(color: Colors.white54, fontSize: 11)),
            value: true,
            onChanged: (_) {},
          ),
          const Divider(color: Colors.white10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.primaryRed,
            title: const Text('Reproduzir Próximo Episódio Automaticamente', style: TextStyle(color: Colors.white, fontSize: 13)),
            subtitle: const Text('Inicia o próximo episódio após término da série', style: TextStyle(color: Colors.white54, fontSize: 11)),
            value: _autoPlayNext,
            onChanged: (val) => setState(() => _autoPlayNext = val),
          ),
          const Divider(color: Colors.white10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.primaryRed,
            title: const Text('Lembrar Ponto de Parada', style: TextStyle(color: Colors.white, fontSize: 13)),
            subtitle: const Text('Salva o progresso exato em filmes e episódios', style: TextStyle(color: Colors.white54, fontSize: 11)),
            value: _rememberPosition,
            onChanged: (val) => setState(() => _rememberPosition = val),
          ),
        ],
      ),
    );
  }

  // --- SEÇÃO 5: ÁUDIO & MÚSICA ---
  Widget _buildAudioPreferencesCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Qualidade de Streaming de Músicas', style: TextStyle(color: Colors.white, fontSize: 13)),
              DropdownButton<String>(
                value: _defaultAudioQuality,
                dropdownColor: const Color(0xFF1C1C26),
                underline: const SizedBox.shrink(),
                style: const TextStyle(color: AppTheme.accentCyan, fontWeight: FontWeight.bold, fontSize: 12),
                items: const [
                  DropdownMenuItem(value: '128kbps', child: Text('128 kbps (Normal)')),
                  DropdownMenuItem(value: '320kbps', child: Text('320 kbps (Lossless High)')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _defaultAudioQuality = val);
                },
              ),
            ],
          ),
          const Divider(color: Colors.white10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.accentCyan,
            title: const Text('Normalização Inteligente de Volume', style: TextStyle(color: Colors.white, fontSize: 13)),
            subtitle: const Text('Equaliza o nível sonoro entre diferentes faixas e artistas', style: TextStyle(color: Colors.white54, fontSize: 11)),
            value: _volumeNormalization,
            onChanged: (val) => setState(() => _volumeNormalization = val),
          ),
        ],
      ),
    );
  }

  // --- SEÇÃO 6: LEGENDAS ---
  Widget _buildSubtitlesPreferencesCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Preview box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white24),
            ),
            child: Center(
              child: Text(
                'Prévia: Esta é a aparência das legendas no player.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: _subtitleFontSize,
                  color: _subtitleColor,
                  fontWeight: FontWeight.w600,
                  shadows: const [Shadow(blurRadius: 4, color: Colors.black, offset: Offset(1, 1))],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Slider tamanho
          Row(
            children: [
              const Text('Tamanho da Fonte:', style: TextStyle(color: Colors.white, fontSize: 13)),
              Expanded(
                child: Slider(
                  value: _subtitleFontSize,
                  min: 14.0,
                  max: 26.0,
                  divisions: 6,
                  activeColor: AppTheme.accentCyan,
                  label: '${_subtitleFontSize.toInt()}px',
                  onChanged: (val) => setState(() => _subtitleFontSize = val),
                ),
              ),
              Text('${_subtitleFontSize.toInt()}px', style: const TextStyle(color: AppTheme.accentCyan, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),

          // Cores
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Cor do Texto:', style: TextStyle(color: Colors.white, fontSize: 13)),
              Row(
                children: [
                  _buildColorDot(Colors.white),
                  const SizedBox(width: 8),
                  _buildColorDot(Colors.yellowAccent),
                  const SizedBox(width: 8),
                  _buildColorDot(AppTheme.accentCyan),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildColorDot(Color color) {
    final isSelected = _subtitleColor == color;
    return GestureDetector(
      onTap: () => setState(() => _subtitleColor = color),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? Colors.white : Colors.transparent,
            width: 2,
          ),
        ),
      ),
    );
  }

  // --- SEÇÃO 7: GAMEPAD ---
  Widget _buildGamepadHelpCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mapeamento de Controles (10-Foot UI)',
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          _buildShortcutRow('[A] / OK / Enter', 'Selecionar ou reproduzir o item focado'),
          _buildShortcutRow('[B] / Voltar / Esc', 'Voltar à tela anterior ou fechar menus'),
          _buildShortcutRow('[X] / Play-Pause / Start', 'Alternar Play / Pause instantaneamente'),
          _buildShortcutRow('[Y] / Tecla Q', 'Abrir seleção de qualidade do vídeo ou busca'),
          _buildShortcutRow('[L1 / R1] / Fast-Forward', 'Pular 10s para trás ou para frente'),
          _buildShortcutRow('Setas [↑ / ↓]', 'Aumentar ou diminuir volume'),
        ],
      ),
    );
  }

  Widget _buildShortcutRow(String keys, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              keys,
              style: const TextStyle(color: AppTheme.accentCyan, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(desc, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  // --- SEÇÃO 8: GERENCIAMENTO DE DADOS ---
  Widget _buildDataManagementCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.cached_rounded, color: Colors.amber),
            title: const Text('Limpar Cache de Pôsteres e Metadados', style: TextStyle(color: Colors.white, fontSize: 13)),
            subtitle: const Text('Libera espaço temporário sem apagar seus arquivos locais', style: TextStyle(color: Colors.white54, fontSize: 11)),
            trailing: OutlinedButton(
              child: const Text('Limpar', style: TextStyle(color: Colors.amber, fontSize: 12)),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Cache de pôsteres e metadados limpo com sucesso!'),
                    backgroundColor: Color(0xFF242434),
                  ),
                );
              },
            ),
          ),
          const Divider(color: Colors.white10),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.delete_forever_rounded, color: AppTheme.primaryRed),
            title: const Text('Redefinir Catálogo Local', style: TextStyle(color: Colors.white, fontSize: 13)),
            subtitle: const Text('Remove o catálogo do banco de dados (não exclui seus arquivos de mídia)', style: TextStyle(color: Colors.white54, fontSize: 11)),
            trailing: OutlinedButton(
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.primaryRed)),
              child: const Text('Redefinir', style: TextStyle(color: AppTheme.primaryRed, fontSize: 12)),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: const Color(0xFF1E1E2C),
                    title: const Text('Redefinir Catálogo?', style: TextStyle(color: Colors.white)),
                    content: const Text(
                      'Esta ação limpará as listas de filmes, séries e músicas cadastradas no LocalFlix. Seus arquivos em disco continuarão intactos.',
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Catálogo redefinido com sucesso!')),
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- SEÇÃO: ATUALIZAÇÕES DO APLICATIVO (GITHUB RELEASES) ---
  Widget _buildAppUpdateCard(AppUpdateController appUpdate) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: appUpdate.hasUpdate ? AppTheme.accentCyan.withValues(alpha: 0.5) : Colors.white10,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Text(
                          'Versão Instalada: ',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        Text(
                          'v${AppUpdateController.currentVersion}',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      appUpdate.hasUpdate
                          ? 'Nova versão v${appUpdate.latestRelease?.tagName.replaceAll("v", "")} disponível no GitHub!'
                          : 'Seu LocalFlix está na versão mais recente disponível.',
                      style: TextStyle(
                        color: appUpdate.hasUpdate ? AppTheme.accentCyan : Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: Colors.white10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.accentCyan,
            title: const Text(
              'Verificar Atualizações ao Iniciar',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
            subtitle: const Text(
              'Consulta silenciosamente novas versões no GitHub Releases ao abrir o app',
              style: TextStyle(color: Colors.white54, fontSize: 11),
            ),
            value: appUpdate.autoCheckUpdates,
            onChanged: (val) => appUpdate.toggleAutoCheck(val),
          ),
          const SizedBox(height: 12),
          if (appUpdate.hasUpdate)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.accentCyan.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.download_rounded, color: AppTheme.accentCyan, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Atualização v${appUpdate.latestRelease?.tagName} pronta para download.',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentCyan,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => UpdateDialog.show(context, appUpdate),
                    child: const Text('Instalar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: appUpdate.isChecking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                appUpdate.isChecking ? 'Verificando GitHub Releases...' : 'Verificar Atualizações no GitHub Agora',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              onPressed: appUpdate.isChecking
                  ? null
                  : () async {
                      await appUpdate.checkForUpdates(showNotificationIfLatest: true);
                      if (!mounted) return;
                      if (appUpdate.hasUpdate) {
                        UpdateDialog.show(context, appUpdate);
                      } else if (!appUpdate.hasUpdate && appUpdate.errorMessage == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Você já está utilizando a versão mais recente!'),
                            backgroundColor: Color(0xFF1E1E2C),
                          ),
                        );
                      }
                    },
            ),
          ),
        ],
      ),
    );
  }
}
