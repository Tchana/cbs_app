import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:center_for_biblical_studies/features/reader/document_frame_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// A browser frame showing either a reader page ([html]) or an address ([url]).
///
/// A reader page runs sandboxed with its own origin: it loads scripts from a
/// CDN and renders files people uploaded, so it must not be able to reach the
/// app's signed-in session.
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

  /// The file the reader page shows. The sandboxed page cannot fetch it from
  /// every server, so the app hands it over.
  final Uint8List? bytes;
  final DocumentFrameController? controller;

  /// Receives what the reader page reports.
  final ValueChanged<String>? onMessage;

  @override
  State<DocumentFrame> createState() => _DocumentFrameState();
}

class _DocumentFrameState extends State<DocumentFrame> {
  web.HTMLIFrameElement? _frame;
  JSFunction? _listener;

  @override
  void initState() {
    super.initState();
    widget.controller?.sender = (command) {
      _frame?.contentWindow?.postMessage(command.jsify(), '*'.toJS);
    };
    _listener = ((web.MessageEvent event) {
      // Only this frame's messages. strictEquals: comparing a window from
      // another origin any other way is a security error.
      final child = _frame?.contentWindow;
      final source = event.source;
      if (child == null || source == null) return;
      if (!source.strictEquals(child as JSAny).toDart) return;
      final data = event.data.dartify();
      if (data is! String) return;
      final bytes = widget.bytes;
      if (data.contains('"type":"ready"') && bytes != null) {
        child.postMessage(JSObject()..['fileBytes'] = bytes.toJS, '*'.toJS);
      }
      widget.onMessage?.call(data);
    }).toJS;
    web.window.addEventListener('message', _listener);
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _listener);
    widget.controller?.sender = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (element) {
        final frame = element as web.HTMLIFrameElement;
        _frame = frame;
        frame.style
          ..border = 'none'
          ..width = '100%'
          ..height = '100%';
        final html = widget.html;
        if (html != null) {
          frame.setAttribute('sandbox', 'allow-scripts allow-popups');
          frame.setAttribute('srcdoc', html);
        } else {
          frame.src = widget.url ?? '';
        }
      },
    );
  }
}
