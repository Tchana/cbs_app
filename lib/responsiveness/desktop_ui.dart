import 'package:center_for_biblical_studies/data/courses/course_data.dart';
import 'package:center_for_biblical_studies/data/library/library_data.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/shared/book_item.dart';
import 'package:center_for_biblical_studies/shared/cached_remote_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colours and type of the desktop and web layout, for light and dark mode.
class DesktopTheme {
  const DesktopTheme._({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.line,
    required this.accent,
    required this.onAccent,
    required this.bar,
  });

  static const gold = Color(0xFFF0C040);
  static const maxWidth = 1264.0;
  static const gutter = 32.0;

  static const _light = DesktopTheme._(
    isDark: false,
    canvas: Color(0xFFFAF6F0),
    surface: Colors.white,
    ink: Color(0xFF2A1608),
    muted: Color(0xFF7A6E64),
    line: Color(0xFFEADFCC),
    accent: Color(0xFF4A2C0A),
    onAccent: Colors.white,
    bar: Color(0xFF4A2C0A),
  );

  static const _dark = DesktopTheme._(
    isDark: true,
    canvas: Color(0xFF120C07),
    surface: Color(0xFF1E140A),
    ink: Color(0xFFFAF5EE),
    muted: Color(0xFFB9A48C),
    line: Color(0xFF35250F),
    accent: gold,
    onAccent: Color(0xFF2A1608),
    bar: Color(0xFF2B1A07),
  );

  static DesktopTheme of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color ink;
  final Color muted;
  final Color line;
  final Color accent;
  final Color onAccent;
  final Color bar;

  /// Serif used for headings and titles.
  TextStyle serif(double size, {Color? color, FontWeight? weight}) =>
      GoogleFonts.lora(
        fontSize: size,
        height: 1.25,
        color: color ?? ink,
        fontWeight: weight ?? FontWeight.w600,
      );

  TextStyle body(double size, {Color? color, FontWeight? weight}) => TextStyle(
        fontSize: size,
        height: 1.4,
        color: color ?? ink,
        fontWeight: weight ?? FontWeight.w400,
      );

  BoxDecoration card({double radius = 16}) => BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: line),
      );
}

/// Heading above a block of content, with an optional "see all" link.
class DesktopSectionHeader extends StatelessWidget {
  const DesktopSectionHeader(
    this.title, {
    super.key,
    this.actionLabel,
    this.onAction,
    this.large = false,
    this.detail,
    this.trailing,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool large;

  /// Small text next to the title, such as a count.
  final String? detail;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.serif(large ? 30 : 21),
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(width: 12),
                  Text(detail!, style: t.body(14, color: t.muted)),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: t.accent),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: t.body(14, color: t.accent, weight: FontWeight.w700),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A cover picture. On the web the cached loader can leave pictures black when
/// a page is shown again, so the browser's own cache is used there.
class _CoverImage extends StatelessWidget {
  const _CoverImage({required this.url, required this.fallback});

  final String url;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return CachedRemoteImage(
        url: url,
        fit: BoxFit.cover,
        error: fallback,
        placeholder: fallback,
      );
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
      frameBuilder: (_, child, frame, loadedAtOnce) =>
          loadedAtOnce || frame != null ? child : fallback,
    );
  }
}

/// A course's cover: its picture when it has one, otherwise a cover drawn
/// from the title, so that each course keeps its own colour.
class CourseCover extends StatelessWidget {
  const CourseCover({
    super.key,
    required this.course,
    this.showTitle = true,
    this.titleSize = 19,
  });

  final CourseData course;
  final bool showTitle;
  final double titleSize;

  static const _colours = [
    Color(0xFF5A3412), // brown
    Color(0xFF6E2C1E), // oxblood
    Color(0xFF3D4A25), // olive
    Color(0xFF23344F), // ink blue
    Color(0xFF1D4845), // teal
    Color(0xFF4B2546), // plum
    Color(0xFF855708), // ochre
  ];

  static int _seed(String text) =>
      text.codeUnits.fold(0, (hash, unit) => (hash * 31 + unit) & 0x3fffffff);

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final title = (course.title ?? '').trim();
    final picture = (course.courseCover ?? '').trim();
    final seed = _seed(course.id ?? title);
    final colour = _colours[seed % _colours.length];
    final drawn = CustomPaint(
      painter: _CoverPainter(colour: colour, variant: (seed ~/ 7) % 3),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (picture.isEmpty)
          drawn
        else
          _CoverImage(url: picture, fallback: drawn),
        if (showTitle) ...[
          if (picture.isNotEmpty)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xCC000000)],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(width: 28, height: 3, color: DesktopTheme.gold),
                const SizedBox(height: 8),
                Text(
                  title.isEmpty ? l10n.courseDefault : title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: t.serif(titleSize, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CoverPainter extends CustomPainter {
  const _CoverPainter({required this.colour, required this.variant});

  final Color colour;
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.clipRect(area);
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colour, Color.lerp(colour, Colors.black, 0.35)!],
        ).createShader(area),
    );

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.12);
    final centre = switch (variant) {
      0 => Offset(size.width, 0),
      1 => Offset(size.width * 0.82, size.height * 1.05),
      _ => Offset(size.width, size.height * 0.45),
    };
    for (var ring = 1; ring <= 6; ring++) {
      canvas.drawCircle(centre, ring * size.height * 0.19, stroke);
    }
  }

  @override
  bool shouldRepaint(_CoverPainter old) =>
      old.colour != colour || old.variant != variant;
}

/// A course in a grid: cover with its title, then teacher and lesson count.
class CourseTile extends StatefulWidget {
  const CourseTile({super.key, required this.course, this.onTap});

  static const height = 208.0;

  final CourseData course;
  final VoidCallback? onTap;

  @override
  State<CourseTile> createState() => _CourseTileState();
}

class _CourseTileState extends State<CourseTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final course = widget.course;
    final teacher =
        '${course.teacher?.firstName ?? ''} ${course.teacher?.lastName ?? ''}'
            .trim();
    final lessons = course.lessons?.length ?? 0;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: CourseTile.height,
        transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
        decoration: t.card().copyWith(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hovered ? 0.16 : 0.04),
              blurRadius: _hovered ? 22 : 8,
              offset: Offset(0, _hovered ? 10 : 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: course.locked == true
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            CourseCover(course: course),
                            Positioned(
                              top: 10,
                              right: 10,
                              child: LockedLabel(text: l10n.noAccess),
                            ),
                          ],
                        )
                      : CourseCover(course: course),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        teacher.isEmpty ? l10n.dash : teacher,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.body(13, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$lessons ${l10n.lessonsLabel}',
                        maxLines: 1,
                        style: t.body(12, color: t.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "No access" over a course cover.
class LockedLabel extends StatelessWidget {
  const LockedLabel({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xD9140D07),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_rounded, size: 14, color: DesktopTheme.gold),
          const SizedBox(width: 6),
          Text(
            text,
            style: t.body(12, color: Colors.white, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// A book shown by its cover, with title and author underneath.
class BookTile extends StatefulWidget {
  const BookTile({super.key, required this.book, this.onTap});

  /// Width divided by height of a whole tile.
  static const aspectRatio = 0.53;

  final LibraryData book;
  final VoidCallback? onTap;

  @override
  State<BookTile> createState() => _BookTileState();
}

class _BookTileState extends State<BookTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final book = widget.book;
    final title = (book.title ?? '').trim();
    final author = (book.author ?? '').trim();
    final cover = (book.bookCover ?? '').trim();
    final language = bookLanguageBadgeLabel(book.language, l10n);
    final blank = ColoredBox(
      color: t.line,
      child: Center(
        child: Icon(Icons.menu_book_rounded, color: t.muted, size: 32),
      ),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: double.infinity,
                transform: Matrix4.translationValues(0, _hovered ? -4 : 0, 0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(alpha: _hovered ? 0.3 : 0.16),
                      blurRadius: _hovered ? 18 : 10,
                      offset: Offset(0, _hovered ? 10 : 5),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (cover.isEmpty)
                      blank
                    else
                      _CoverImage(url: cover, fallback: blank),
                    if (language != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCC2A1608),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            language,
                            style: t.body(
                              11,
                              color: DesktopTheme.gold,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title.isEmpty ? l10n.dash : title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.serif(14),
            ),
            const SizedBox(height: 2),
            Text(
              author.isEmpty ? l10n.authorUnknown : author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.body(12, color: t.muted),
            ),
          ],
        ),
      ),
    );
  }
}
