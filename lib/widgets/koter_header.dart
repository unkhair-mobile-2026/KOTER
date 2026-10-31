import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_text_styles.dart';

/// Header logo Koter dengan emblem tiket konser melingkar
class KoterHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showLogoGlow;

  const KoterHeader({
    super.key,
    this.title = 'Koter',
    this.subtitle = 'Informasi dan Pemesanan Tiket Konser\ndi Kota Ternate',
    this.showLogoGlow = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Emblem Logo Melingkar
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withOpacity(0.35),
            border: Border.all(
              color: Colors.white.withOpacity(0.9),
              width: 2.2,
            ),
            boxShadow: showLogoGlow
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.4),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Ikon Tiket & Bintang/Sparkle
                Icon(
                  Icons.confirmation_number_outlined,
                  size: 42,
                  color: Colors.white,
                ),
                Positioned(
                  top: 14,
                  right: 14,
                  child: Icon(
                    Icons.auto_awesome,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Brand Title
        Text(
          title,
          style: AppTextStyles.brandTitle,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),

        // Subtitle
        Text(
          subtitle,
          style: AppTextStyles.brandSubtitle,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
