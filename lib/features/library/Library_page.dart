// ignore_for_file: file_names

import 'package:center_for_biblical_studies/data/controllers/data_controller.dart';
import 'package:center_for_biblical_studies/data/library/library_data.dart';
import 'package:center_for_biblical_studies/shared/open_remote_file.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/services/supabase_service.dart';
import 'package:center_for_biblical_studies/services/book_reading_progress_service.dart';
import 'package:center_for_biblical_studies/services/recent_access_service.dart';
import 'package:center_for_biblical_studies/shared/book_item.dart';
import 'package:center_for_biblical_studies/responsiveness/breakpoints.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_page_frame.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_shell_controller.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/utils/app_colors.dart';
import 'package:center_for_biblical_studies/utils/app_sizes.dart';
import 'package:center_for_biblical_studies/utils/text_styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

SliverGridDelegate _libraryBookGridDelegate(BuildContext context) {
  if (Adaptive.isCompact(context)) {
    return const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.66,
    );
  }
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: Adaptive.bookColumns(context),
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: Adaptive.bookAspectRatio(context),
  );
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({
    super.key,
    SupabaseService? apiService,
  }) : apiService = apiService ?? const SupabaseService.testable();

  final SupabaseService apiService;

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage>
    with TickerProviderStateMixin {
  final DataController dataController = Get.find<DataController>();
  final BookReadingProgressService _readingProgressService =
      BookReadingProgressService();
  TabController? _tabController;
  ContinueReadingEntry? _continueReading;
  List<BookType> _categories = const [
    BookType.bible,
    BookType.commentary,
    BookType.dictionnaire,
  ];

  DesktopShellController? _shellController;
  Worker? _searchWorker;
  bool _inlineSearchEnabled = false;
  BookType? _desktopCategoryFilter;

  DesktopShellController get _shell => _shellController!;

  Future<void> fetchData() async {
    final dataController = Get.find<DataController>();
    try {
      final books = await apiService.fetchBooks();
      dataController.setBooks(books);
      await _refreshContinueReading();
    } catch (_) {}
  }

  Future<void> _refreshContinueReading() async {
    final continueEntry = await _readingProgressService.resolveContinueReading(
      dataController.books,
    );
    if (mounted) {
      setState(() => _continueReading = continueEntry);
    }
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await apiService.fetchBookCategories();
      if (!mounted) return;
      setState(() {
        _categories = categories.isEmpty
            ? const [
                BookType.bible,
                BookType.commentary,
                BookType.dictionnaire,
              ]
            : categories;
      });
      _rebuildTabController();
    } catch (_) {
      _rebuildTabController();
    }
  }

  void _rebuildTabController() {
    _tabController?.dispose();
    _tabController = TabController(length: _categories.length + 1, vsync: this);
    if (mounted) setState(() {});
  }

  void _configureDesktopSearch(AppLocalizations l10n) {
    if (_inlineSearchEnabled || !Adaptive.isDesktop(context)) return;
    _inlineSearchEnabled = true;
    _shell.enableInlineSearch(l10n.librarySearchHint);
  }

  List<LibraryData> _filterBooks({
    required List<LibraryData> books,
    required String query,
    BookType? category,
  }) {
    var list = books;
    final q = query.trim().toLowerCase();

    if (category != null) {
      list = list.where((book) => book.category == category).toList();
    }

    if (q.isEmpty) return list;

    return list.where((book) {
      final title = (book.title ?? '').toLowerCase();
      final author = (book.author ?? '').toLowerCase();
      final categoryLabel = book.category?.name.toLowerCase() ?? '';
      final language = (book.language ?? '').toLowerCase();
      return title.contains(q) ||
          author.contains(q) ||
          categoryLabel.contains(q) ||
          language.contains(q);
    }).toList();
  }

  Future<void> _openBook(LibraryData book, AppLocalizations l10n) async {
    final url = (book.book ?? '').trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.noItemsFound)),
      );
      return;
    }
    RecentAccessService.markBookAccessed(book.id);
    await _readingProgressService.markLastOpened(book.id);
    if (mounted) await _refreshContinueReading();
    await openRemoteFile(url, title: book.title, bookId: book.id);
    if (mounted) await _refreshContinueReading();
  }

  @override
  void initState() {
    super.initState();
    _shellController = ensureDesktopShellController();
    _rebuildTabController();
    _loadCategories();
    fetchData();
    _searchWorker = ever<String>(_shell.searchQuery, (_) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!Adaptive.isDesktop(context)) return;
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _configureDesktopSearch(l10n);
    });
  }

  @override
  void dispose() {
    _searchWorker?.dispose();
    if (Get.isRegistered<DesktopShellController>()) {
      _shell.disableInlineSearch();
    }
    _inlineSearchEnabled = false;
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = Adaptive.isDesktop(context);
    final tabController = _tabController;

    if (tabController == null) {
      return const Scaffold(
        body: SafeArea(
          child: Center(
            child: CircularProgressIndicator(color: CbsColors.primaryBrown),
          ),
        ),
      );
    }

    return Obx(() {
      return Scaffold(
        backgroundColor:
            isDark ? CbsColors.darkBg : CbsColors.backgroundColor,
        appBar: isDesktop
            ? null
            : AppBar(
                title: Text(
                  l10n.library,
                  style: smallStyle18.copyWith(fontWeight: FontWeight.w600),
                ),
                centerTitle: false,
                actions: const [
                  Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(Icons.favorite_border_rounded),
                  ),
                ],
              ),
        body: SafeArea(
          child: isDesktop
              ? _buildDesktopBody(context, l10n, isDark)
              : _buildMobileBody(context, l10n, isDark, tabController),
        ),
      );
    });
  }

  Widget _buildDesktopBody(
    BuildContext context,
    AppLocalizations l10n,
    bool isDark,
  ) {
    final t = DesktopTheme.of(context);
    final filtered = _filterBooks(
      books: dataController.books.toList(),
      query: _shell.searchQuery.value,
      category: _desktopCategoryFilter,
    );
    final reading = _continueReading;

    Widget chip(String label, BookType? value) {
      final selected = _desktopCategoryFilter == value;
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => setState(() => _desktopCategoryFilter = value),
        labelStyle: t.body(
          13,
          color: selected ? t.onAccent : t.ink,
          weight: FontWeight.w600,
        ),
        selectedColor: t.accent,
        backgroundColor: t.surface,
        side: BorderSide(color: selected ? t.accent : t.line),
        shape: const StadiumBorder(),
      );
    }

    return DesktopPageFrame(
      padding: const EdgeInsets.symmetric(horizontal: DesktopTheme.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 26),
          DesktopSectionHeader(
            l10n.library,
            large: true,
            detail: '${filtered.length}',
            trailing: IconButton(
              onPressed: fetchData,
              tooltip: l10n.refresh,
              icon: const Icon(Icons.refresh_rounded),
              color: t.accent,
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              chip(l10n.libraryAllCategories, null),
              for (final c in _categories)
                chip(l10n.bookCategoryLabel(c.name), c),
            ],
          ),
          const SizedBox(height: 16),
          if (reading != null) ...[
            _DesktopContinueReading(
              entry: reading,
              l10n: l10n,
              onTap: () => _openBook(reading.book, l10n),
            ),
            const SizedBox(height: 16),
          ],
          Expanded(
            child: filtered.isEmpty
                ? _buildEmptyState(l10n)
                : LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 22.0;
                      final columns =
                          ((constraints.maxWidth + gap) / (190 + gap)).ceil();
                      final width =
                          (constraints.maxWidth - gap * (columns - 1)) /
                              columns;
                      return GridView.builder(
                        padding: const EdgeInsets.only(top: 6, bottom: 32),
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 26,
                          crossAxisSpacing: gap,
                          mainAxisExtent: width * 1.5 + 74,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (_, index) => BookTile(
                          book: filtered[index],
                          onTap: () => _openBook(filtered[index], l10n),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBody(
    BuildContext context,
    AppLocalizations l10n,
    bool isDark,
    TabController tabController,
  ) {
    return DesktopPageFrame(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          gapH20,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: isDark
                    ? CbsColors.darkElevated
                    : CbsColors.primaryBrown.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? CbsColors.darkBorder.withValues(alpha: 0.9)
                      : CbsColors.primaryBrown.withValues(alpha: 0.18),
                ),
              ),
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerHeight: 0,
                controller: tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color:
                      isDark ? CbsColors.brandGold : CbsColors.primaryBrown,
                  borderRadius: BorderRadius.circular(8),
                ),
                labelColor:
                    isDark ? CbsColors.brownNight : CbsColors.white,
                unselectedLabelColor: isDark
                    ? CbsColors.caramel
                    : CbsColors.primaryBrown.withValues(alpha: 0.85),
                labelStyle: smallStyle18.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                unselectedLabelStyle: smallStyle18.copyWith(
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                labelPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                padding: EdgeInsets.zero,
                tabs: [
                  Tab(text: l10n.tabAll),
                  ..._categories
                      .map((c) => Tab(text: _categoryLabel(c, l10n))),
                ],
              ),
            ),
          ),
          gapH16,
          Expanded(
            child: TabBarView(
              controller: tabController,
              children: [
                _buildAllTab(l10n),
                ..._categories.map((c) => _buildCategoryTab(c, l10n)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(AppLocalizations l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_rounded,
              size: 48,
              color: CbsColors.hintColor,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.noItemsFound,
              textAlign: TextAlign.center,
              style: smallStyle18.copyWith(
                color: CbsColors.hintColor,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllTab(AppLocalizations l10n) {
    final items = dataController.books.toList();
    if (items.isEmpty) return _buildEmptyState(l10n);

    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: items.length,
            gridDelegate: _libraryBookGridDelegate(context),
            itemBuilder: (_, index) => BookItem(
              book: items[index],
              compact: !Adaptive.isCompact(context),
              onPressed: () => _openBook(items[index], l10n),
            ),
          ),
        ),
        if (_continueReading != null) ...[
          const SizedBox(height: 6),
          _buildContinueReading(l10n, _continueReading!),
        ],
      ],
    );
  }

  Widget _buildContinueReading(
    AppLocalizations l10n,
    ContinueReadingEntry entry,
  ) {
    final book = entry.book;
    final title = (book.title ?? '').trim();
    final author = (book.author ?? '').trim();
    final progress = entry.progress.clamp(0.0, 1.0);
    final hasCover = (book.bookCover ?? '').trim().isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? CbsColors.darkElevated : CbsColors.white;
    final borderColor = isDark
        ? CbsColors.goldDeep.withValues(alpha: 0.7)
        : CbsColors.primaryBrown.withValues(alpha: 0.14);
    final titleColor =
        isDark ? CbsColors.darkTextPrimary : CbsColors.primaryDark[800];
    final subtitleColor =
        isDark ? CbsColors.darkTextSecondary : CbsColors.hintColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.continueReading,
          style: smallStyle18.copyWith(
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openBook(book, l10n),
            child: Ink(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Container(
                      height: 64,
                      width: 46,
                      decoration: BoxDecoration(
                        color: isDark
                            ? CbsColors.darkSurface
                            : CbsColors.primaryBrown.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: hasCover
                            ? Image.network(
                                book.bookCover!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    _bookCoverFallback(),
                              )
                            : _bookCoverFallback(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.isEmpty ? l10n.dash : title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: smallStyle18.copyWith(
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            author.isEmpty
                                ? l10n.authorUnknown
                                : l10n.authorPrefix(author),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: smallStyle18.copyWith(
                              color: subtitleColor,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                              backgroundColor: isDark
                                  ? CbsColors.darkProgressBg
                                  : CbsColors.primaryBrown
                                      .withValues(alpha: 0.15),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isDark
                                    ? CbsColors.brandGold
                                    : CbsColors.primaryBrown,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.bookDownloadProgress(
                              (progress * 100).round(),
                            ),
                            style: smallStyle18.copyWith(
                              color: isDark
                                  ? CbsColors.brandGold
                                  : CbsColors.primaryBrown,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _bookCoverFallback() {
    return Center(
      child: Icon(
        Icons.menu_book_rounded,
        size: 22,
        color: CbsColors.primaryBrown.withValues(alpha: 0.55),
      ),
    );
  }

  Widget _buildCategoryTab(BookType category, AppLocalizations l10n) {
    final items =
        dataController.books.where((book) => book.category == category).toList();

    if (items.isEmpty) return _buildEmptyState(l10n);

    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: items.length,
            gridDelegate: _libraryBookGridDelegate(context),
            itemBuilder: (_, index) => BookItem(
              book: items[index],
              compact: !Adaptive.isCompact(context),
              onPressed: () => _openBook(items[index], l10n),
            ),
          ),
        ),
        if (_continueReading != null) ...[
          const SizedBox(height: 6),
          _buildContinueReading(l10n, _continueReading!),
        ],
      ],
    );
  }

  String _categoryLabel(BookType category, AppLocalizations l10n) {
    return l10n.bookCategoryLabel(category.name);
  }

  SupabaseService get apiService => widget.apiService;
}

class _DesktopContinueReading extends StatelessWidget {
  const _DesktopContinueReading({
    required this.entry,
    required this.l10n,
    required this.onTap,
  });

  final ContinueReadingEntry entry;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final title = (entry.book.title ?? '').trim();

    return Material(
      color: t.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: t.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
          child: Row(
            children: [
              Icon(Icons.bookmark_rounded, color: t.accent),
              const SizedBox(width: 14),
              Text(
                l10n.continueReading,
                style: t.body(13, color: t.muted, weight: FontWeight.w600),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title.isEmpty ? l10n.dash : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.serif(16),
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 160,
                child: LinearProgressIndicator(
                  value: entry.progress.clamp(0.0, 1.0),
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(999),
                  backgroundColor: t.line,
                  color: t.accent,
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.chevron_right_rounded, color: t.accent),
            ],
          ),
        ),
      ),
    );
  }
}
