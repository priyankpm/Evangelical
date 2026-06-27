import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../common_utility/common_utility.dart';

class SmallBackgroundPaws extends StatelessWidget {
  final Widget child;
  final int pawCount;
  final double maxPawSize;
  final double minPawSize;
  const SmallBackgroundPaws({
    super.key,
    required this.child,
    this.pawCount = 7,
    this.maxPawSize = 48,
    this.minPawSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    return  Stack(
      children: [
        SvgPicture.asset('assets/Icons/small_paws.svg'),
        SafeArea(child: child),
      ],
    );
  }
}
