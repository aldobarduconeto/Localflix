# 🎬 LocalFlix - Hub Multimídia Inteligente & Streaming

> **O ecossistema multimídia definitivo desenvolvido 100% em Flutter & Dart sob arquitetura MVC estrita.**  
> Reproduza sua biblioteca local de filmes, séries e músicas, assista a canais ao vivo (Live TV FAST) e catálogos gratuitos de Pluto TV, Runtime e Plex sem necessidade de login, busque músicas e playlists abertas no Spotify e controle tudo na sua TV com Gamepads e D-Pad.

---

## 📑 Tabela de Conteúdos

1. [Visão Geral do Projeto](#-visão-geral-do-projeto)
2. [Arquitetura MVC & Estrutura de Código](#-arquitetura-mvc--estrutura-de-código)
3. [Recursos & Funcionalidades](#-recursos--funcionalidades)
   - [Mídia Local (Filmes, Séries & Músicas)](#1-mídia-local-filmes-séries--músicas)
   - [Live TV FAST (Pluto TV, Runtime & Plex)](#2-live-tv-fast-canais-ao-vivo-sem-login)
   - [Catálogo On-Demand Gratuito](#3-catálogo-on-demand-gratuito-filmes--séries)
   - [Streaming & Busca de Músicas do Spotify](#4-spotify-online-busca--reprodução-gratuita)
   - [Player de Vídeo Moderno & Clean](#5-player-de-vídeo-moderno--clean)
   - [Aceleração por GPU & Buffer de Rede Ultra](#6-aceleração-por-gpu--buffer-de-rede-ultra)
   - [Integração Completa com TMDB](#7-the-movie-database-tmdb--capas-oficiais)
   - [Android TV, Controles Remotos & Gamepads](#8-suporte-a-android-tv-d-pad--gamepads)
   - [Atualizações Automáticas via GitHub Releases](#9-in-app-auto-update-github-releases)
   - [Permissões do Sistema Operacional](#10-gerenciamento-de-permissões-do-sistema)
4. [Central de Configurações](#-central-de-configurações)
5. [CI/CD GitHub Actions & Multiplataforma](#-cicd-github-actions--distribuição-multiplataforma)
6. [Instalador Windows com Inno Setup](#-instalador-windows-inno-setup)
7. [Identidade Visual & Ícones do Aplicativo](#-identidade-visual--ícones)
8. [Guia de Instalação e Execução](#-guia-de-instalação-e-execução)
9. [Dependências Principais](#-dependências-principais)
10. [Licença e Créditos](#-licença-e-créditos)

---

## 🌟 Visão Geral do Projeto

O **LocalFlix** foi projetado para suprir a necessidade de um agregador de entretenimento moderno, clean, unificado e de alto desempenho. O aplicativo atua simultaneamente como:
- Um poderoso **Media Center local** para arquivos de vídeo (`.mp4`, `.mkv`, `.avi`, `.mov`) e áudio (`.mp3`, `.flac`, `.wav`, `.aac`, `.m4a`).
- Um **receptor de TV ao Vivo (FAST)** com streams HLS de alta estabilidade e guia eletrônico de programação (EPG).
- Uma plataforma de **conteúdo sob demanda gratuito**, integrando catálogos de streaming licenciados que dispensam cadastros e assinaturas.
- Uma estação de **músicas e podcasts online**, conectada ao ecossistema aberto do Spotify.

Tudo isso encapsulado em uma interface refinada em modo escuro cinematográfico (*dark obsidian*), com efeitos de **Glassmorphism**, transições em 60fps e total responsividade para telas móveis, desktops e televisores inteligentes.

---

## 🏛️ Arquitetura MVC & Estrutura de Código

O projeto adota rigorosamente a separação de responsabilidades pelo padrão **Model-View-Controller (MVC)**, garantindo manutenibilidade, testabilidade e desacoplamento total entre a lógica de negócios e as camadas de renderização.

```
lib/
├── models/                               # [MODEL] Definições de entidades, regras e parsing
│   ├── app_release_model.dart            # Versões do GitHub Releases e compatibilidade SemVer
│   ├── audio_equalizer_model.dart        # Bandas de frequência, presets e ganhos dB
│   ├── bookmark_model.dart               # Marcadores de cena com anotações temporais
│   ├── cast_device_model.dart            # Dispositivos de transmissão na rede (Chromecast, Smart TV, DLNA)
│   ├── free_streaming_model.dart         # Filmes e Séries gratuitos sob demanda (VOD)
│   ├── live_channel_model.dart           # Canais ao vivo FAST (Pluto TV, Runtime, Plex)
│   ├── lyrics_model.dart                 # Parser de arquivos LRC e letras sincronizadas
│   ├── media_type.dart                   # Enums e extensões de tipos de mídia
│   ├── movie_model.dart                  # Filmes locais, caminhos, resolução e progresso
│   ├── music_model.dart                  # Faixas de áudio locais, metadados ID3 e artistas
│   ├── online_music_model.dart           # Faixas e Playlists do Spotify (Online Streaming)
│   ├── playback_stats_model.dart         # Métricas de consumo, histórico e estatísticas
│   ├── series_model.dart                 # Séries, Temporadas e Episódios locais
│   ├── subtitle_model.dart               # Legendas (.SRT/.VTT) e offset de sincronização
│   ├── system_permission_model.dart      # Permissões do sistema operacional e pastas
│   ├── tmdb_media_model.dart             # Metadados e pôsteres oficiais do TMDB
│   └── video_resolution_model.dart       # Resoluções (Auto, 1080p, 720p, 480p, 360p)
│
├── controllers/                          # [CONTROLLER] Gerenciamento de estado reativo e regras
│   ├── app_update_controller.dart        # Checagem de novas versões no GitHub, download e setup
│   ├── audio_equalizer_controller.dart   # Equalizador Pro 5 bandas, Bass Boost e Surround 3D
│   ├── audio_player_controller_service.dart # Player unificado para áudio local e streaming
│   ├── bookmark_controller.dart          # Gerenciamento de marcadores de momentos e cenas
│   ├── cast_controller.dart              # Descoberta de Smart TVs, Chromecast e DLNA na rede
│   ├── free_streaming_controller.dart    # Catálogo sob demanda gratuito sem necessidade de login
│   ├── live_tv_controller.dart           # Sintonizador de canais ao vivo (Pluto TV, Runtime, Plex)
│   ├── lyrics_controller.dart            # Sincronização em tempo real de letras de músicas (Karaoke)
│   ├── media_library_controller.dart     # Catálogo local de filmes, séries, músicas e favoritos
│   ├── online_music_controller.dart      # Busca em tempo real e extração de músicas Spotify
│   ├── permissions_controller.dart       # Solicitação de permissões e varredura de pastas
│   ├── sleep_timer_controller.dart       # Temporizador de sono para auto-pausa
│   ├── stats_history_controller.dart     # Histórico de reprodução e métricas de consumo
│   ├── subtitle_controller.dart          # Parser, sincronizador e seletor de legendas
│   ├── tmdb_controller.dart              # Higienização de títulos, busca e cache TMDB
│   └── video_player_controller_service.dart # Player de vídeo, aceleração GPU e Buffer Ultra
│
├── views/                                # [VIEW] Telas e componentes visuais desacoplados
│   ├── common/
│   │   ├── edit_metadata_dialog.dart     # Edição de metadados de mídia
│   │   ├── sleep_timer_sheet.dart        # Seletor de tempo para desligamento automático
│   │   └── update_dialog.dart            # Diálogo glassmorphism de nova versão e download
│   ├── home/
│   │   ├── home_view.dart                # Dashboard unificado e navegação adaptável
│   │   └── local_media_library_tab.dart  # Visualização de Filmes e Séries locais
│   ├── live/
│   │   └── live_tv_view.dart             # Aba de TV Ao Vivo (Pluto TV, Runtime e Plex)
│   ├── music/
│   │   ├── audio_equalizer_sheet.dart    # Interface do Equalizador Pro com sliders verticais
│   │   ├── music_player_sheet.dart       # Player moderno de música com Glassmorphism
│   │   ├── music_view.dart               # Comutador: Spotify Online vs. Músicas Locais
│   │   ├── online_music_search_view.dart # Busca em tempo real de músicas e playlists Spotify
│   │   ├── online_playlist_detail_sheet.dart # Painel detalhado de playlist online
│   │   ├── playlist_detail_view.dart     # Faixas de playlists locais customizadas
│   │   ├── playlists_view.dart           # Gerenciador de playlists locais
│   │   └── synced_lyrics_sheet.dart      # Exibição de letras sincronizadas em tempo real
│   ├── player/
│   │   ├── bookmarks_sheet.dart          # Painel de cenas marcadas e anotações
│   │   ├── cast_device_sheet.dart        # Seletor de transmissão para Smart TV / Chromecast
│   │   ├── local_video_player_view.dart  # Player cinematográfico com gestos e HUD
│   │   ├── subtitles_sheet.dart          # Seletor e ajuste fino de legendas (.SRT)
│   │   └── video_quality_sheet.dart      # Seletor de resolução (Auto, 1080p, 720p, etc.)
│   ├── settings/
│   │   └── settings_view.dart            # Central completa de configurações e sistema
│   ├── stats/
│   │   └── stats_history_view.dart       # Painel de estatísticas e histórico de mídia
│   └── streaming/
│       ├── free_streaming_detail_view.dart # Detalhes de VOD, temporadas e episódios
│       └── free_streaming_view.dart      # Catálogo de filmes e séries sob demanda
│
├── services/                             # Serviços e pontes de hardware
│   └── tv_input_service.dart             # Captura global de eventos de controle remoto e gamepad
│
├── widgets/                              # Componentes reutilizáveis
│   ├── media_card.dart                   # Card com pôster, progresso e badges informativos
│   ├── mini_player.dart                  # Mini player flutuante em Glassmorphism
│   └── tv_focusable.dart                 # Anel de foco luminoso (10-Foot UI) e auto-scroll
│
├── utils/                                # Utilitários e Estilização
│   ├── formatters.dart                   # Formatação de duração, bytes e datas
│   └── theme.dart                        # Design System, cores, gradientes e sombras
│
└── main.dart                             # Ponto de entrada, injeção de dependências e setup
```

---

## 🚀 Recursos & Funcionalidades

### 1. Mídia Local (Filmes, Séries & Músicas)
- **Varredura Recursiva Automática:** Permite selecionar qualquer pasta ou diretório do sistema e indexar todos os vídeos e áudios compatíveis.
- **Detecção de Séries e Episódios:** Agrupamento automático por pastas, identificando padrões de episódios (`S01E01`, `1x01`) e montando a hierarquia de temporadas.
- **Progresso e Retomada:** Armazenamento automático da minutagem exata de onde você parou, permitindo continuar a reprodução com um clique.
- **Histórico & Estatísticas:** Acompanhamento do tempo total assistido/ouvido, itens concluídos e registros diários.

### 2. Live TV FAST (Canais ao Vivo sem Login)
- **Canais Gratuitos:** Sintonização direta de dezenas de canais lineares de **Pluto TV**, **Runtime TV** e **Plex Live**.
- **Categorização Temática:** Filmes, Séries, Notícias, Anime, Desenhos, Retrô, Curiosidades e Estilo de Vida.
- **Guia Eletrônico (EPG):** Exibição da atração atual, barra de progresso do programa no ar e próxima atração.
- **Comutação Rápida:** Troca instantânea de canal no player sem travamentos ou tela preta.

### 3. Catálogo On-Demand Gratuito (Filmes & Séries)
- **Filmes e Séries Completos:** Acesso a obras de domínio público, produções independentes e catálogos gratuitos licenciados de Pluto TV, Runtime e Plex.
- **Filtros Dinâmicos:** Filtre instantaneamente por gênero (Ação, Comédia, Suspense, Terror, Clássicos, Drama, Documentários).
- **Player Dedicado:** Suporte a seleção de episódios de séries gratuitas com reprodução sequencial automática.

### 4. Spotify Online (Busca & Reprodução Gratuita)
- **Busca em Tempo Real:** Pesquise músicas, artistas, álbuns e playlists diretamente no aplicativo.
- **Playlists em Destaque:** Curadoria com as paradas de maior sucesso (*Top 50 Brasil*, *Today's Top Hits Global*, *Rock Classics*, *Lo-Fi Beats*, etc.).
- **Player em Glassmorphism:**
  - Arte do álbum em alta resolução com cantos arredondados e iluminação ambiental dinâmica.
  - Indicador de fidelidade sonora (`320K LOSSLESS`).
  - Barra de progresso ultra-fina, controle de volume, modos *Shuffle* (Aleatório) e *Repeat* (Repetição).
  - Fila de reprodução dinâmica e Temporizador de Sono (*Sleep Timer*).
- **Mini Player Flutuante:** Controle a música de fundo enquanto navega por outros menus do aplicativo.

### 5. Player de Vídeo Moderno & Clean
- **HUD Translúcido & Minimalista:** Controles limpos que desaparecem suavemente após alguns segundos de inatividade.
- **Controle por Gestos:**
  - Arraste vertical à esquerda para controlar o brilho da tela.
  - Arraste vertical à direita para controlar o volume de áudio.
  - Toque duplo nas laterais para avançar (+10s) ou retroceder (-10s).
- **Seletor de Resolução Dinâmico:** Alterne entre **Auto**, **1080p Full HD**, **720p HD**, **480p SD** e **360p** em transmissões HLS/VOD.
- **Suporte a Legendas Externas:** Carregue arquivos `.srt` ou `.vtt`, com ajuste fino de sincronização de milissegundos e personalização de cor e tamanho da fonte.
- **Marcadores de Cena (Bookmarks):** Salve pontos memoráveis do filme com comentários e acesse-os rapidamente por uma lista lateral.

### 6. Aceleração por GPU & Buffer de Rede Ultra
- **Decodificação Nativa por Hardware (GPU):**
  - Utiliza renderização direta na placa de vídeo (Direct3D no Windows, Metal no macOS/iOS, Vulkan no Linux e MediaCodec no Android).
  - Reprodução fluida a 60fps sem sobrecarga da CPU ou elevação de temperatura do dispositivo.
  - Badge luminoso **GPU** visível no player indicando que a decodificação por hardware está operando em tempo real.
- **Buffer Ultra & Consumo Máximo de Rede:**
  - Aceleração de tráfego de rede via headers de streaming de alta velocidade (`Connection: keep-alive`, `Accept-Encoding: identity`, `X-Buffer-Boost: unlimited`, `X-Max-Bitrate-Request: true`).
  - Satura a banda larga do usuário para manter cache local contínuo de vídeo, eliminando paradas de *buffering* em conteúdos 1080p FHD.

### 7. The Movie Database (TMDB) & Capas Oficiais
- **Busca e Higienização de Títulos:** Algoritmo que remove nomes de releases e codecs de arquivos locais (`x264`, `BluRay`, `1080p`, `WEB-DL`, etc.) para encontrar a correspondência exata no banco global do TMDB.
- **Pôsteres em Alta Definição:** Download automático de capas oficiais, pôsteres em formatos `w342`, `w500` e originais, além de sinopse e ano de lançamento.
- **Cache Local Inteligente:** Funciona mesmo sem conexão com a internet através do banco de capas previamente sincronizado.
- **Chave de API Customizada:** Opção nas configurações para inserir e salvar sua própria chave v3 do TMDB com teste instantâneo de conexão.

### 8. Suporte a Android TV, D-Pad & Gamepads
Projetado desde o primeiro dia com a filosofia **10-Foot UI** para salas de estar:
- **Navegação Direcional (D-Pad):** Navegue fluidamente entre categorias, canais e filmes com o controle remoto convencional da TV.
- **Auto-Scroll no Foco:** Ao navegar com o direcional, a tela rola suavemente para manter o elemento focado sempre visível e centralizado.
- **Componente `TvFocusable`:** Escala cinematográfica suave (`1.06x`) e borda luminosa ciano ao redor do item ativo.
- **Compatibilidade com Gamepads (Xbox, PlayStation, Bluetooth):**
  - `[A]` / `X` (Cross): Selecionar / Abrir.
  - `[B]` / `○` (Circle): Voltar / Fechar painéis.
  - `[X]` / `□` (Square) ou `Start`: Play / Pause instantâneo.
  - `[Y]` / `△` (Triangle): Atalho rápido de resolução de vídeo.
  - `[L1]` / `[R1]`: Retroceder e avançar 10 segundos.
  - Direcionais `[↑]` / `[↓]`: Ajuste de volume.

### 9. In-App Auto-Update (GitHub Releases)
- **Checagem Automática:** Ao iniciar, o aplicativo consulta a API do GitHub Releases (`/repos/aldo/localflix/releases/latest`) para identificar novas versões.
- **Comparação Semântica (SemVer):** Identifica se a tag remota é mais recente que a versão instalada.
- **Download em Streaming:** Progresso percentual e velocidade em tempo real exibidos em diálogo com visual Glassmorphism.
- **Instalação Automática:**
  - No **Windows**, executa o instalador `.exe` baixado no diretório temporário.
  - No **Android**, dispara a intent de instalação do `.apk`.
  - No **macOS/Linux**, abre o pacote ou exibe o atalho de atualização.

### 10. Gerenciamento de Permissões do Sistema
- Solicitação amigável e sob demanda de permissões essenciais:
  - Armazenamento e Leitura de Arquivos de Vídeo (`READ_MEDIA_VIDEO`).
  - Leitura de Arquivos de Áudio (`READ_MEDIA_AUDIO`).
  - Gerenciamento Amplo de Armazenamento (`MANAGE_EXTERNAL_STORAGE`).
- Atalho direto para as Configurações do Sistema Operacional caso o usuário tenha marcado "Não perguntar novamente".

---

## ⚙️ Central de Configurações

A tela de configurações reúne tudo em um painel unificado:
1. **Cabeçalho LocalFlix:** Exibição da versão ativa (`v1.0.0`), status de conexão e identidade do app.
2. **The Movie Database (TMDB):** Campo para inserção da Chave de API, botão de teste de conexão, botão de sincronização em lote e seletor de qualidade dos pôsteres.
3. **Permissões do Sistema Operacional:** Diagnóstico em tempo real de cada permissão, com botão de "Solicitar Todas" ou concessão individual.
4. **Pastas Monitoradas & Varredura:** Botão para seleção de pasta e monitoramento recursivo com importação automática para o catálogo.
5. **Preferências de Vídeo & Streaming:** Seletor de resolução padrão, alternador de **Aceleração por GPU**, chave de **Buffer Ultra**, reprodução automática do próximo episódio e retenção de ponto de parada.
6. **Áudio & Spotify:** Seleção de bitrate (320kbps vs. 128kbps) e normalização de volume.
7. **Legendas & Acessibilidade:** Slider de tamanho de fonte (14px a 26px) com amostra ao vivo e seletor de cor.
8. **Controles & Gamepads:** Tabela explicativa de todos os atalhos para controle remoto e manetes de jogos.
9. **Atualizações do Aplicativo (GitHub Releases):** Card interativo informando a versão atual, status no GitHub, switch de verificação automática e botão de atualização manual com diálogo de instalação.
10. **Cache & Dados:** Limpeza de arquivos temporários de capas e botão de redefinição segura do catálogo local.

---

## 📦 CI/CD GitHub Actions & Distribuição Multiplataforma

O repositório inclui a esteira completa automatizada no arquivo [`.github/workflows/release.yml`](file:///.github/workflows/release.yml), executada automaticamente ao criar uma tag de versão (ex: `git tag v1.0.0 && git push origin v1.0.0`):

| Plataforma | Formato Gerado | Ferramenta / Runner | Descrição |
| :--- | :--- | :--- | :--- |
| 🪟 **Windows** | `LocalFlix-Windows-Setup.exe` | `windows-latest` + Inno Setup | Instalador completo de 64 bits com atalhos e assistente |
| 🤖 **Android** | `LocalFlix-Android.apk` | `ubuntu-latest` + Flutter CLI | Pacote universal APK para celulares, tablets e Android TV |
| 🍏 **macOS** | `LocalFlix-macOS.dmg` | `macos-latest` + `hdiutil` | Imagem de disco DMG arrastável para a pasta Aplicativos |
| 📱 **iOS** | `LocalFlix-iOS.ipa` | `macos-latest` + Flutter Build | Pacote IPA pronto para assinatura e deploy |
| 🐧 **Linux** | `LocalFlix-Linux-amd64.deb` | `ubuntu-latest` + `dpkg-deb` | Pacote Debian com atalho `.desktop` e ícone integrado |

Ao final de todas as compilações, o job unificado coleta todos os instaladores e cria automaticamente uma nova publicação no **GitHub Releases** com changelog gerado a partir dos commits.

---

## 🪟 Instalador Windows (Inno Setup)

Para a compilação nativa no Windows, foi desenvolvido o script oficial do Inno Setup em [`windows/installer/inno_setup.iss`](file:///windows/installer/inno_setup.iss):
- **Arquitetura:** x64 exclusiva com compressão `lzma2/ultra64`.
- **Assistente Multilíngue:** Suporte oficial aos idiomas Português (Brasil), Inglês e Espanhol.
- **Atalhos Automáticos:** Criação de atalho na Área de Trabalho e no Menu Iniciar.
- **Desinstalador Integrado:** Registro nativo nas "Configurações de Aplicativos e Recursos" do Windows.
- **Associação de Ícone:** Vinculação ao ícone [`windows/installer/app_icon.ico`](file:///windows/installer/app_icon.ico).

---

## 🎨 Identidade Visual & Ícones

O aplicativo conta com uma identidade visual cinematográfica moderna com o ícone temático *dark obsidian*:
- **Fundo:** Squircle em tom ônix profundo com gradientes escuros.
- **Símbolo:** Carretel de película cinematográfica metálico com iluminação volumétrica.
- **Paleta de Cores:**
  - Primária: Vermelho Cinema (`#E50914`)
  - Acento: Ciano Neon / Aqua (`#00E5FF`)
  - Fundo: Dark Obsidian (`#0F0F14`)
  - Cards: Superfícies Translúcidas (`#1A1A24`)

### Arquivos de Ícone Criados:
- **Assets Gerais:** [`assets/icon/app_icon.png`](file:///assets/icon/app_icon.png) e [`assets/images/app_icon.png`](file:///assets/images/app_icon.png).
- **Android Mipmaps:** Ícones gerados em todas as densidades no diretório `android/app/src/main/res/`:
  - `mipmap-mdpi/ic_launcher.png` (48x48)
  - `mipmap-hdpi/ic_launcher.png` (72x72)
  - `mipmap-xhdpi/ic_launcher.png` (96x96)
  - `mipmap-xxhdpi/ic_launcher.png` (144x144)
  - `mipmap-xxxhdpi/ic_launcher.png` (192x192)
- **Windows Executável:** [`windows/installer/app_icon.ico`](file:///windows/installer/app_icon.ico) com múltiplas resoluções até 256x256.

---

## 🛠️ Guia de Instalação e Execução

### Pré-requisitos
- [Flutter SDK](https://flutter.dev) (versão 3.19.0 ou superior)
- [Dart SDK](https://dart.dev) (versão 3.3.0 ou superior)
- Git instalado
- Emulador Android, dispositivo físico ou ambiente Desktop (Windows com Visual Studio C++, macOS com Xcode ou Linux com clang/cmake).

### Passos para Execução:

1. **Clone o repositório:**
   ```bash
   git clone https://github.com/aldo/localflix.git
   cd localflix
   ```

2. **Obtenha as dependências do projeto:**
   ```bash
   flutter pub get
   ```

3. **Execute no dispositivo ou plataforma desejada:**
   ```bash
   # Executar no Windows Desktop
   flutter run -d windows

   # Executar no Android (Smartphone ou Android TV)
   flutter run -d android

   # Executar no macOS
   flutter run -d macos

   # Executar no Linux
   flutter run -d linux
   ```

4. **Gerar builds manuais de produção:**
   ```bash
   # Gerar APK de produção para Android
   flutter build apk --release

   # Gerar executável para Windows
   flutter build windows --release
   ```

---

## 📚 Dependências Principais

- **Reprodução Multimídia:**
  - `video_player` / `chewie`: Núcleo de decodificação e controle de vídeo.
  - `audioplayers`: Motor de áudio de alta performance para reprodução local e online.
- **Rede & APIs:**
  - `http`: Comunicação com GitHub Releases, TMDB API e streams de áudio/vídeo.
- **Acesso ao Sistema de Arquivos & Permissões:**
  - `file_picker`: Seletor de diretórios e arquivos em todas as plataformas.
  - `permission_handler`: Gerenciamento unificado de permissões no Android e iOS.
  - `path_provider`: Localização segura de pastas temporárias, downloads e documentos.
  - `path`: Manipulação de caminhos de arquivos cross-platform.
- **Persistência de Dados:**
  - `shared_preferences`: Armazenamento de preferências do usuário, flags de GPU e histórico.
- **Hardware & Navegação:**
  - `gamepad`: Captura de botões de controladores de jogos.
  - `open_filex`: Abertura e disparo de instaladores baixados pelo atualizador.

---

## 📄 Licença e Créditos

Este projeto é disponibilizado sob a licença **MIT**.
- Metadados e imagens providos pela API comunitária do [The Movie Database (TMDB)](https://www.themoviedb.org/).
- Conteúdos de Live TV e VOD operados publicamente sob modelos FAST por Pluto TV, Runtime TV e Plex.
- Curadoria de áudio integrada com as paradas públicas do Spotify.
