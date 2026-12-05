// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AppImageSkeleton extends StatelessWidget {
  const AppImageSkeleton({super.key});

  static Widget builder(BuildContext context) => const AppImageSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: '이미지 불러오는 중',
    child: IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.formSurface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}
