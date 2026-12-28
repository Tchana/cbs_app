import 'package:center_for_biblical_studies/data/courses/course_data.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/breakpoints.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/utils/app_colors.dart';
import 'package:center_for_biblical_studies/utils/app_sizes.dart';
import 'package:center_for_biblical_studies/utils/text_styles.dart';
import 'package:flutter/material.dart';

class CourseCard extends StatelessWidget {
  const CourseCard({
    super.key,
    required this.courseData,
    this.onPressed,
  });

  final CourseData courseData;
  final VoidCallback? onPressed;

  String get _teacherName {
    final t = courseData.teacher;
    if (t == null) return '';
    return '${t.firstName ?? ''} ${t.lastName ?? ''}'.trim();
  }

  @override
  Widget build(BuildContext context) {
    if (Adaptive.isDesktop(context)) {
      return CourseTile(course: courseData, onTap: onPressed);
    }

    return _MobileCourseCard(
      courseData: courseData,
      onPressed: onPressed,
      teacherName: _teacherName,
    );
  }
}

class _MobileCourseCard extends StatelessWidget {
  const _MobileCourseCard({
    required this.courseData,
    required this.onPressed,
    required this.teacherName,
  });

  final CourseData courseData;
  final VoidCallback? onPressed;
  final String teacherName;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? CbsColors.darkSurface : CbsColors.white;
    final border = isDark
        ? CbsColors.darkBorder.withValues(alpha: 0.9)
        : CbsColors.primaryBrown.withValues(alpha: 0.2);
    final iconBg = isDark
        ? CbsColors.darkElevated
        : CbsColors.primaryBrown.withValues(alpha: 0.12);
    final iconColor = isDark ? CbsColors.brandGold : CbsColors.primaryBrown;
    final titleColor =
        isDark ? CbsColors.darkTextPrimary : CbsColors.primaryDark[800];
    final subtitleColor =
        isDark ? CbsColors.darkTextMetadata : CbsColors.hintColor;
    final chevronColor = isDark
        ? CbsColors.brandGold.withValues(alpha: 0.85)
        : CbsColors.hintColor;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: iconBg,
                    ),
                    child: Icon(
                      courseData.locked == true
                          ? Icons.lock_outline_rounded
                          : Icons.menu_book_rounded,
                      size: 26,
                      color: iconColor,
                    ),
                  ),
                  gapW12,
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          courseData.title ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: smallStyle18.copyWith(
                            fontWeight: FontWeight.w600,
                            color: titleColor,
                            fontSize: 15,
                          ),
                        ),
                        if (teacherName.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            teacherName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: verySmallStyle12.copyWith(
                              color: subtitleColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 2),
                        if (courseData.locked == true)
                          Text(
                            (AppLocalizations.of(context) ??
                                    AppLocalizations(const Locale('fr')))
                                .noAccess,
                            style: verySmallStyle12.copyWith(
                              color: iconColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: chevronColor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
