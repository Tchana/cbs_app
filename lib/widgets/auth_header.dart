import 'package:center_for_biblical_studies/utils/app_colors.dart';
import 'package:center_for_biblical_studies/utils/text_styles.dart';
import 'package:center_for_biblical_studies/widgets/cbs_logo.dart';
import 'package:flutter/material.dart';

/// Top of the sign-in and password screens on phones: logo, then the title.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: CbsColors.primaryBrown,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          child: Column(
            children: [
              const CbsLogo(width: 210),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: smallStyle18.copyWith(
                  color: CbsColors.primaryYellow,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
