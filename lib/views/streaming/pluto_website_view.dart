import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:webview_core/webview_core.dart';

class PlutoWebsiteView extends StatefulWidget {
  final String title;
  final String initialUrl;

  const PlutoWebsiteView({
    super.key,
    this.title = 'Pluto TV',
    this.initialUrl = 'https://pluto.tv/',
  });

  @override
  State<PlutoWebsiteView> createState() => _PlutoWebsiteViewState();
}

class _PlutoWebsiteViewState extends State<PlutoWebsiteView> {
  late final WebViewController _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController();
    unawaited(_initializeWebView());
  }

  Future<void> _initializeWebView() async {
    try {
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setBackgroundColor(const Color(0xFF09090D));
      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _loading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == false || !mounted) return;
            setState(() {
              _loading = false;
              _error = error.description;
            });
          },
        ),
      );
      await _controller.loadRequest(Uri.parse(widget.initialUrl));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Não foi possível carregar a Pluto TV: $error';
      });
    }
  }

  Future<void> _reload() async {
    if (!mounted) return;
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      await _controller.reload();
    } catch (error) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = 'Não foi possível recarregar a Pluto TV: $error';
        });
    }
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09090D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12141B),
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Recarregar Pluto TV',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_error == null)
            WebViewWidget(controller: _controller)
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.web_asset_off_rounded,
                        color: Colors.white54, size: 44),
                    const SizedBox(height: 14),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
        ],
      ),
    );
  }
}
