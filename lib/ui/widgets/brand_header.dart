import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme_tokens.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    this.isDuelMode = false,
    this.trailing,
  });

  final bool isDuelMode;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final title = isDuelMode ? AppConfig.duelName : AppConfig.appName;

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            'assets/icon/app_icon.png',
            width: 44,
            height: 44,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: t.accentGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShaderMask(
                shaderCallback: (bounds) => t.accentGradient.createShader(bounds),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                AppConfig.slogan,
                style: TextStyle(
                  fontSize: 12,
                  color: t.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
