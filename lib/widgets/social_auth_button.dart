import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

enum SocialType { google, apple }

/// Tombol otentikasi sosial pihak ketiga (Google / Apple)
class SocialAuthButton extends StatelessWidget {
  final SocialType type;
  final VoidCallback onTap;

  const SocialAuthButton({
    super.key,
    required this.type,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isGoogle = type == SocialType.google;
    final label = isGoogle ? 'Google' : 'Apple';

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.socialButtonBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.socialButtonBorder,
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isGoogle) ...[
                // Google "G" icon style
                Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      'G',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFEA4335), // Red
                      ),
                    ),
                  ),
                ),
              ] else ...[
                // Apple logo
                const Icon(
                  Icons.apple,
                  size: 20,
                  color: Colors.white,
                ),
              ],
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
