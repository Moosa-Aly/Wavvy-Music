import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../screens/profile_settings_screen.dart';
import '../screens/wavvy_settings_screen.dart';
import '../utils/page_transitions.dart';
import '../services/auth_service.dart';

class MainHeader extends StatelessWidget {
  const MainHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 24),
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
              child: Consumer<AuthService>(
                builder: (context, authService, child) {
                  final photoUrl = authService.userProfile?['photo_url'] as String?;
                  return Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfaceVariant,
                      image: photoUrl != null
                          ? DecorationImage(
                              image: NetworkImage(photoUrl),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: photoUrl == null
                        ? const Icon(Icons.person, size: 20, color: AppColors.onSurfaceVariant)
                        : null,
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
    );
  }
}
