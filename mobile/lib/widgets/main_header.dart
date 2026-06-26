import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../screens/profile_settings_screen.dart';
import '../screens/wavvy_settings_screen.dart';
import '../utils/page_transitions.dart';
import '../services/auth_service.dart';
import 'cached_avatar.dart';

class MainHeader extends StatelessWidget {
  const MainHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: kToolbarHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Stack(
          alignment: Alignment.center,
          children: [
          // Profile Picture on Left
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () {
                Navigator.push(context, SmoothPageRoute(page: const ProfileSettingsScreen()));
              },
              child: Selector<AuthService, String?>(
                selector: (context, auth) => auth.userProfileModel?.photoURL,
                builder: (context, photoUrl, child) {
                  return CachedAvatar(
                    radius: 16,
                    photoUrl: photoUrl,
                  );
                },
              ),
            ),
          ),
          
          // Logo Exactly in Center
          Image.asset(
            'assets/images/logo.png',
            width: 32,
            height: 32,
            color: AppColors.primaryContainer,
          ),
          
          // Settings on Right
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () {
                Navigator.push(context, SmoothPageRoute(page: const WavvySettingsScreen()));
              },
              icon: const Icon(
                Icons.settings_outlined,
                color: AppColors.onSurfaceVariant,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
}
