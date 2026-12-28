import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/utils/app_colors.dart';
import 'package:center_for_biblical_studies/utils/text_styles.dart';
import 'package:center_for_biblical_studies/widgets/cbs_logo.dart';
import 'package:flutter/material.dart';

/// Sign-in and password screens on wide displays: the form beside the logo.
class DesktopLoginView extends StatelessWidget {
  const DesktopLoginView({
    super.key,
    required this.form,
    this.title,
  });

  final Widget form;

  /// Heading above the form; the sign-in wording when left out.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final slab = isDark ? CbsColors.darkSurface : Colors.white;
    final accent = isDark ? CbsColors.brandGold : CbsColors.primaryBrown;

    return Scaffold(
      body: Row(
        children: [
          SizedBox(
            width: 520,
            child: ColoredBox(
              color: slab,
              child: SafeArea(
                // Centred when there is room, scrollable when there is not.
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(56, 32, 56, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title ?? l10n.signInToYourAccount,
                          style: smallStyle18.copyWith(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            color:
                                isDark ? Colors.white : const Color(0xFF2A1608),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          alignment: Alignment.centerLeft,
                          child: Container(width: 56, height: 3, color: accent),
                        ),
                        const SizedBox(height: 28),
                        form,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [CbsColors.primaryBrown, Color(0xFF1C0F05)],
                ),
                border: Border(
                  left: BorderSide(color: CbsColors.brandGold, width: 8),
                ),
              ),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: CbsLogo(width: 440),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
