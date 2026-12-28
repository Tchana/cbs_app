import 'package:flutter/material.dart';

/// The school's logo with its name. The image is white, so [color] tints it.
class CbsLogo extends StatelessWidget {
  const CbsLogo({super.key, this.width = 200, this.color = Colors.white});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/cbs_logo.png',
        width: width,
        color: color,
        semanticLabel: 'Center for Biblical Studies',
      );
}
