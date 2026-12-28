import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:center_for_biblical_studies/features/reader/document_frame_controller.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_win_floating/webview_plugin.dart';

/// The Windows desktop counterpart of the browser frame, on WebView2.
class DocumentFrame extends StatefulWidget {
  const DocumentFrame({
    super.key,
    this.html,
    this.url,
    this.bytes,
    this.controller,
    this.onMessage,
  });

  final String? html;
  final String? url;
  final Uint8List? bytes;
  final DocumentFrameController? controller;
  final ValueChanged<String>? onMessage;

  @override
  State<DocumentFrame> createState() => _DocumentFrameState();
}

class _DocumentFrameState extends State<DocumentFrame> {
  /// The file is passed to the page a piece at a time, so its size does not
  /// matter.
  static const _pieceSize = 512 * 1024;

  late final WebViewController _web;
  bool _delivered = false;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'ReaderHost',
        onMessageReceived: (message) =>
            widget.onMessage?.call(message.message),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => _deliver(),
          onNavigationRequest: (request) {
            // A link inside a document opens in the browser; the reader stays.
            if (widget.html != null && request.url.startsWith('http')) {
              launchUrl(
                Uri.parse(request.url),
                mode: LaunchMode.externalApplication,
              );
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );
    widget.controller?.sender = (command) {
      _web.runJavaScript('reader.command(${jsonEncode(command)})');
    };
    final html = widget.html;
    if (html != null) {
      _web.loadHtmlString(html);
    } else {
      _web.loadRequest(Uri.parse(widget.url!));
    }
  }

  Future<void> _deliver() async {
    final bytes = widget.bytes;
    if (bytes == null || _delivered) return;
    _delivered = true;
    for (var start = 0; start < bytes.length; start += _pieceSize) {
      if (!mounted) return;
      final end = math.min(start + _pieceSize, bytes.length);
      final piece = base64Encode(Uint8List.sublistView(bytes, start, end));
      await _web.runJavaScript('reader.chunk("$piece")');
    }
    if (mounted) await _web.runJavaScript('reader.done()');
  }

  @override
  void dispose() {
    widget.controller?.sender = null;
    final platform = _web.platform;
    if (platform is WindowsPlatformWebViewController) {
      platform.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _web);
}
