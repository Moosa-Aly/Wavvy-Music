import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      body: Center(
        child: Text(
          'Premium',
          style: AppTypography.headlineLgMobile.copyWith(
            color: AppColors.onSurface,
          ),
        ),
      ),
    );
  }
}
