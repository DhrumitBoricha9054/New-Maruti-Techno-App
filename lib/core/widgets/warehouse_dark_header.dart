import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';

/// Curved dark gradient app bar (135°, #4A2414 -> #161B26 at 68%, bottom radius 26).
class WarehouseDarkAppBar extends StatelessWidget {
  const WarehouseDarkAppBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 22),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.appBarGradient,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppSpacing.appBarRadius),
        ),
      ),
      padding: EdgeInsets.only(top: topInset).add(padding),
      child: child,
    );
  }
}

/// Standard inner-tab header used on Inward, Outward, and Item Catalog screens.
class WarehouseTabHeader extends StatelessWidget {
  const WarehouseTabHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onLogoTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onLogoTap;

  @override
  Widget build(BuildContext context) {
    return WarehouseDarkAppBar(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: AppTypography.screenTitle),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.appBarSubtitle),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: onLogoTap,
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Image.asset(
                'assets/images/nmt_logo.png',
                width: 29,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
