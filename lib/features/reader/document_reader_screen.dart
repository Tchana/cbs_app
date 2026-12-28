import 'dart:convert';

import 'package:center_for_biblical_studies/features/reader/document_frame.dart';
import 'package:center_for_biblical_studies/features/reader/reader_page_html.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/services/book_reading_progress_service.dart';
import 'package:center_for_biblical_studies/shared/document_web_viewer_html.dart';
import 'package:center_for_biblical_studies/shared/remote_file_kind.dart';
import 'package:center_for_biblical_studies/shared/resolve_storage_view_url.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// The reading room of the web app and the Windows app: a file is read inside
/// the app instead of being downloaded.
class DocumentReaderScreen extends StatefulWidget {
  const DocumentReaderScreen({
    super.key,
    required this.url,
    this.title,
    this.bookId,
  });

  final String url;
  final String? title;
  final String? bookId;

  @override
  State<DocumentReaderScreen> createState() => _DocumentReaderScreenState();
}

class _DocumentReaderScreenState extends State<DocumentReaderScreen> {
  final _progress = BookReadingProgressService();
  final _frame = DocumentFrameController();
  final _pageField = TextEditingController();
  final _pageFocus = FocusNode();

  String? _signedUrl;
  Uint8List? _bytes;
  String? _html;
  bool? _htmlDark;
  double? _received;
  bool _failed = false;

  /// The server answered, but could not give the file.
  bool _unavailable = false;

  int _startPage = 1;
  int _page = 0;
  int _pages = 0;
  double _share = 0;
  double _zoom = 1;
  bool _hasPanel = false;
  bool _panelOpen = false;

  String get _bookId => widget.bookId?.trim() ?? '';
  bool get _isPdf => remoteFileKindFromUrl(widget.url) == RemoteFileKind.pdf;
  bool get _isWord => remoteFileUrlIsTrackableWord(widget.url);

  /// PDF and Word are drawn by the app's own pages, from the file's bytes.
  bool get _isDocument => _isPdf || _isWord;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    _pageField.dispose();
    _pageFocus.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    var start = 1;
    if (_bookId.isNotEmpty) {
      await _progress.markLastOpened(_bookId);
      start = await _progress.getResumePage(_bookId);
    }
    final signed = await resolveStorageViewUrl(widget.url);
    if (!mounted) return;
    setState(() {
      _startPage = start;
      _signedUrl = signed;
    });
    if (_isDocument) await _download(signed);
  }

  Future<void> _download(String signed) async {
    setState(() {
      _failed = false;
      _received = null;
    });
    try {
      final response = await Dio().get<List<int>>(
        signed,
        options: Options(responseType: ResponseType.bytes),
        onReceiveProgress: (received, total) {
          if (mounted && total > 0) {
            setState(() => _received = received / total);
          }
        },
      );
      final data = response.data!;
      if (mounted) setState(() => _bytes = Uint8List.fromList(data));
    } catch (e) {
      debugPrint('Could not load the document: $e');
      if (mounted) {
        setState(() {
          _failed = true;
          _unavailable = e is DioException && e.response != null;
        });
      }
    }
  }

  void _onMessage(String raw) {
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    if (!mounted) return;
    switch (data['type']) {
      case 'loaded':
        setState(() {
          _pages = (data['pages'] as num?)?.toInt() ?? 0;
          _hasPanel = data['panel'] == true;
        });
      case 'panel':
        setState(() => _panelOpen = data['open'] == true);
      case 'zoom':
        setState(() => _zoom = (data['zoom'] as num).toDouble());
      case 'page':
        final page = (data['page'] as num?)?.toInt() ?? 0;
        final pages = (data['pages'] as num?)?.toInt() ?? 0;
        if (page <= 0 || pages <= 0) return;
        setState(() {
          _page = page;
          _pages = pages;
          _share = (data['share'] as num?)?.toDouble() ?? page / pages;
        });
        if (!_pageFocus.hasFocus) _pageField.text = '$page';
        if (_bookId.isNotEmpty) {
          _progress.recordPageProgress(
            bookId: _bookId,
            currentPage: page,
            totalPages: pages,
          );
        }
    }
  }

  Future<void> _launch(String url) => launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );

  /// Saved under the title: stored names are random.
  Future<void> _saveFile(String signed) async {
    final stored = fileNameFromUrl(widget.url);
    final title = (widget.title ?? '').trim();
    final extension = extensionFromFileName(stored);
    final name = title.isEmpty || extension.isEmpty
        ? stored
        : title.toLowerCase().endsWith('.$extension')
            ? title
            : '$title.$extension';
    await _launch(await resolveStorageDownloadUrl(
      widget.url,
      signed: signed,
      fileName: name,
    ));
  }

  static String _css(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  ReaderColors _colors(DesktopTheme t) => ReaderColors(
        stage: t.isDark ? '#0c0805' : '#efe7da',
        panel: _css(t.surface),
        ink: _css(t.ink),
        muted: _css(t.muted),
        line: _css(t.line),
        accent: _css(t.accent),
        dark: t.isDark,
      );

  /// The page is built once; a later light/dark switch is sent to it.
  void _followTheme(DesktopTheme t) {
    if (_html == null || _htmlDark == t.isDark) return;
    _htmlDark = t.isDark;
    final colors = _colors(t);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _frame.send('theme', colors.variables);
    });
  }

  String _buildHtml(AppLocalizations l10n, DesktopTheme t) {
    _htmlDark = t.isDark;
    return buildReaderHtml(
      word: _isWord,
      startPage: _startPage,
      colors: _colors(t),
      labels: ReaderLabels(
        pages: l10n.translate('viewer_pages'),
        contents: l10n.translate('viewer_contents'),
        preparing: l10n.translate('viewer_preparing'),
        failed: l10n.translate('viewer_failed'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final t = DesktopTheme.of(context);
    _followTheme(t);

    return Scaffold(
      backgroundColor: t.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _toolbar(l10n, t),
            SizedBox(
              height: 3,
              child: LinearProgressIndicator(
                value: _page > 0 ? _share.clamp(0, 1).toDouble() : 0,
                color: DesktopTheme.gold,
                backgroundColor: t.line,
              ),
            ),
            Expanded(child: _body(l10n, t)),
          ],
        ),
      ),
    );
  }

  Widget _toolbar(AppLocalizations l10n, DesktopTheme t) {
    final title = (widget.title ?? '').trim();
    final signed = _signedUrl;

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 900;

        String subtitle = '';
        if (_isPdf) {
          subtitle = _pages == 0
              ? 'PDF'
              : wide
                  ? 'PDF  ·  ${l10n.translateWithParams('viewer_page_count', {
                        'n': '$_pages'
                      })}'
                  : l10n.pageCounter(_page, _pages);
        } else if (_isWord) {
          subtitle = l10n.translate('viewer_word');
          if (!wide && _page > 0) subtitle = '${(_share * 100).round()} %';
        }

        return Container(
          height: 64,
          color: t.surface,
          padding: EdgeInsets.symmetric(horizontal: wide ? 14 : 4),
          child: Row(
            children: [
              _button(
                t,
                Icons.arrow_back_rounded,
                MaterialLocalizations.of(context).backButtonTooltip,
                () => Navigator.of(context).maybePop(),
              ),
              if (_hasPanel)
                _button(
                  t,
                  Icons.view_sidebar_outlined,
                  l10n.translate('viewer_panel'),
                  () => _frame.send('togglePanel'),
                  selected: _panelOpen,
                ),
              if (wide && _isDocument) ...[
                const SizedBox(width: 8),
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: DesktopTheme.gold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _isPdf
                        ? Icons.picture_as_pdf_rounded
                        : Icons.description_rounded,
                    color: t.accent,
                    size: 21,
                  ),
                ),
              ],
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.isNotEmpty ? title : l10n.documentViewer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.serif(wide ? 17 : 15),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.body(12, color: t.muted),
                      ),
                  ],
                ),
              ),
              if (wide && _isPdf && _pages > 0) ...[
                _pageControl(l10n, t),
                const SizedBox(width: 10),
              ],
              if (wide && _isWord && _page > 0) ...[
                _pill(t, [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      '${(_share * 100).round()} %',
                      style: t.body(13, weight: FontWeight.w600),
                    ),
                  ),
                ]),
                const SizedBox(width: 10),
              ],
              if (_isDocument && _page > 0) ...[
                _zoomControl(l10n, t, wide),
                const SizedBox(width: 6),
              ],
              if (signed != null) ...[
                _button(
                  t,
                  Icons.download_rounded,
                  l10n.translate('viewer_download'),
                  () => _saveFile(signed),
                ),
                if (wide)
                  _button(
                    t,
                    Icons.open_in_new_rounded,
                    l10n.openInBrowser,
                    () => _launch(signed),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _button(
    DesktopTheme t,
    IconData icon,
    String tooltip,
    VoidCallback onPressed, {
    bool selected = false,
    double size = 40,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      style: selected
          ? IconButton.styleFrom(
              backgroundColor: DesktopTheme.gold.withValues(alpha: 0.2),
            )
          : null,
      icon: Icon(icon, size: size * 0.52, color: selected ? t.accent : t.ink),
    );
  }

  Widget _pill(DesktopTheme t, List<Widget> children) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.line),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }

  Widget _pageControl(AppLocalizations l10n, DesktopTheme t) {
    return _pill(t, [
      _button(
        t,
        Icons.chevron_left_rounded,
        l10n.translate('viewer_prev_page'),
        () => _frame.send('step', -1),
        size: 32,
      ),
      SizedBox(
        width: 48,
        child: TextField(
          controller: _pageField,
          focusNode: _pageFocus,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: t.body(13, weight: FontWeight.w700),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: t.canvas,
            contentPadding: const EdgeInsets.symmetric(vertical: 7),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(7),
              borderSide: BorderSide.none,
            ),
          ),
          onSubmitted: (value) {
            final page = int.tryParse(value);
            if (page != null) _frame.send('goTo', page);
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(left: 6, right: 2),
        child: Text('/ $_pages', style: t.body(13, color: t.muted)),
      ),
      _button(
        t,
        Icons.chevron_right_rounded,
        l10n.translate('viewer_next_page'),
        () => _frame.send('step', 1),
        size: 32,
      ),
    ]);
  }

  Widget _zoomControl(AppLocalizations l10n, DesktopTheme t, bool wide) {
    return _pill(t, [
      _button(
        t,
        Icons.remove_rounded,
        l10n.translate('viewer_zoom_out'),
        () => _frame.send('zoomBy', 1 / 1.15),
        size: 32,
      ),
      if (wide)
        Tooltip(
          message: l10n.translate('viewer_zoom_reset'),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _frame.send('zoomReset'),
            child: SizedBox(
              width: 50,
              height: 32,
              child: Center(
                child: Text(
                  '${(_zoom * 100).round()} %',
                  style: t.body(12.5, weight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),
      _button(
        t,
        Icons.add_rounded,
        l10n.translate('viewer_zoom_in'),
        () => _frame.send('zoomBy', 1.15),
        size: 32,
      ),
    ]);
  }

  Widget _body(AppLocalizations l10n, DesktopTheme t) {
    final signed = _signedUrl;

    if (_failed) {
      return _notice(
        t,
        Icons.cloud_off_rounded,
        // In a browser, a download manager may have taken the file.
        _unavailable
            ? l10n.translate('viewer_unavailable')
            : kIsWeb
            ? '${l10n.fileLoadError}\n\n${l10n.translate('viewer_download_manager')}'
            : l10n.fileLoadError,
        l10n.retry,
        Icons.refresh_rounded,
        () => _download(signed!),
      );
    }
    if (signed == null || (_isDocument && _bytes == null)) {
      return _loading(l10n, t);
    }
    if (_isDocument) {
      return DocumentFrame(
        html: _html ??= _buildHtml(l10n, t),
        bytes: _bytes,
        controller: _frame,
        onMessage: _onMessage,
      );
    }

    final kind = remoteFileKindFromUrl(widget.url);
    if (kind == RemoteFileKind.image || kind == RemoteFileKind.text) {
      return DocumentFrame(url: signed);
    }

    // Other office formats need an online converter, which can only fetch
    // files that are reachable from the internet.
    final host = Uri.parse(signed).host;
    final public = host != 'localhost' && host != '127.0.0.1';
    if (public && remoteFileUrlNeedsDocsViewer(widget.url)) {
      final page = buildOfficeOnlineViewerHtml(signed);
      final address = RegExp(r'src="(https://view\.officeapps[^"]+)"')
          .firstMatch(page)!
          .group(1)!;
      return DocumentFrame(url: address);
    }
    return _notice(
      t,
      Icons.description_outlined,
      l10n.translate('viewer_no_preview'),
      l10n.translate('viewer_download'),
      Icons.download_rounded,
      () => _saveFile(signed),
    );
  }

  Widget _loading(AppLocalizations l10n, DesktopTheme t) {
    final received = _received;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 46,
            height: 46,
            child: CircularProgressIndicator(
              value: received,
              strokeWidth: 3,
              color: t.accent,
              backgroundColor: t.line,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            received == null
                ? l10n.viewerLoading
                : l10n.translateWithParams('viewer_downloading', {
                    'percent': '${(received * 100).round()}'
                  }),
            style: t.body(14, color: t.muted),
          ),
        ],
      ),
    );
  }

  Widget _notice(
    DesktopTheme t,
    IconData icon,
    String message,
    String action,
    IconData actionIcon,
    VoidCallback onPressed,
  ) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(28),
        decoration: t.card(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: t.accent),
            const SizedBox(height: 14),
            Text(message, textAlign: TextAlign.center, style: t.body(14)),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: t.accent,
                foregroundColor: t.onAccent,
              ),
              icon: Icon(actionIcon, size: 18),
              label: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}
