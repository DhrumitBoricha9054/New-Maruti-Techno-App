import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/date_formatters.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';

/// Shared modern warm-orange editorial app bar backdrop used consistently
/// across Home, inner tabs, and secondary screens.
class WarehouseDarkAppBar extends StatelessWidget {
  const WarehouseDarkAppBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.62, 1.0],
          colors: [
            Color(0xFFFFE1CA),
            Color(0xFFFFF2E8),
            AppColors.background,
          ],
        ),
      ),
      padding: EdgeInsets.only(top: topInset).add(padding),
      child: child,
    );
  }
}

/// Shared compact date caption (`DD-MM-YYYY`) anchored on the left side
/// directly below the company name across every screen.
class WarehouseHeaderDateBadge extends StatelessWidget {
  const WarehouseHeaderDateBadge({
    super.key,
    this.dateText,
  });

  final String? dateText;

  static String todayFormatted() =>
      formatDisplayDate(DateTime.now().toIso8601String());

  @override
  Widget build(BuildContext context) {
    final label = (dateText != null && dateText!.trim().isNotEmpty)
        ? formatDisplayDate(dateText!)
        : todayFormatted();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppLucideIcon(
          LucideGlyph.calendar,
          size: 11.5,
          strokeWidth: 1.9,
          color: AppColors.homeOrangeStrong,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.meta.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF7A5F4D),
            fontFeatures: const [FontFeature.tabularFigures()],
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

/// Shared upper-right circular Profile button matching the modern editorial
/// app bar design across all screens.
class WarehouseHeaderProfileButton extends StatelessWidget {
  const WarehouseHeaderProfileButton({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Profile',
      child: GestureDetector(
        key: const ValueKey('header-profile-btn'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.homeOrange.withValues(alpha: 0.16),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7C3A12).withValues(alpha: 0.10),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const AppLucideIcon(
            LucideGlyph.user,
            size: 19,
            strokeWidth: 1.9,
            color: Color(0xFF1A130E),
          ),
        ),
      ),
    );
  }
}

/// Identical top brand row used on every single screen:
/// enlarged NMT logo (`52×52` disc) + `New Maruti Techno` + `DD-MM-YYYY` date
/// on the left, and the single circular Profile icon on the upper right.
class WarehouseBrandBar extends StatelessWidget {
  const WarehouseBrandBar({
    super.key,
    this.onLogoTap,
    this.onOpenProfile,
  });

  final VoidCallback? onLogoTap;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final profileAction = onOpenProfile ?? onLogoTap;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onLogoTap ?? onOpenProfile,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.homeOrange.withValues(alpha: 0.18),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7C3A12).withValues(alpha: 0.12),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Image.asset(
              'assets/images/nmt_logo.png',
              width: 38,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: profileAction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'New Maruti Techno',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.35,
                    color: const Color(0xFF1A130E),
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                const WarehouseHeaderDateBadge(),
              ],
            ),
          ),
        ),
        if (profileAction != null) ...[
          const SizedBox(width: 10),
          WarehouseHeaderProfileButton(onTap: profileAction),
        ],
      ],
    );
  }
}

/// Standard inner-tab header used on Inward, Outward, and Item Catalog screens.
/// Displays the exact same [WarehouseBrandBar] as Home followed by the tab's
/// compact title and subtitle.
class WarehouseTabHeader extends StatelessWidget {
  const WarehouseTabHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onLogoTap,
    this.onOpenProfile,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onLogoTap;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    return WarehouseDarkAppBar(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          WarehouseBrandBar(
            onLogoTap: onLogoTap,
            onOpenProfile: onOpenProfile,
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(left: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.screenTitle.copyWith(
                    color: const Color(0xFF1A130E),
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.appBarSubtitle.copyWith(
                    color: const Color(0xFF7A5F4D),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard secondary-screen header used across Parties, Employees, Inventory,
/// Purchase (PI), Reports, History, and Users. Displays the exact same
/// [WarehouseBrandBar] as Home followed by a compact back-navigation title bar.
class WarehouseSubPageHeader extends StatelessWidget {
  const WarehouseSubPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onBack,
    this.backLabel,
    this.trailing,
    this.onOpenProfile,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onBack;
  final String? backLabel;
  final Widget? trailing;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final isRootRoute = ModalRoute.of(context)?.isFirst ?? true;
    final showBack = onBack != null || !isRootRoute;

    return WarehouseDarkAppBar(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          WarehouseBrandBar(
            onOpenProfile: onOpenProfile,
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (showBack) ...[
                GestureDetector(
                  key: const ValueKey('subpage-back-btn'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onBack ?? () => Navigator.of(context).maybePop(),
                  child: Container(
                    height: 36,
                    padding: backLabel != null
                        ? const EdgeInsets.symmetric(horizontal: 12)
                        : EdgeInsets.zero,
                    width: backLabel != null ? null : 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.homeOrange.withValues(alpha: 0.16),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF7C3A12).withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppLucideIcon(
                          LucideGlyph.chevronLeft,
                          size: 18,
                          strokeWidth: 2.0,
                          color: Color(0xFF1A130E),
                        ),
                        if (backLabel != null) ...[
                          const SizedBox(width: 2),
                          Text(
                            backLabel!,
                            style: AppTypography.badge.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1A130E),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.screenTitle.copyWith(
                        color: const Color(0xFF1A130E),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.25,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.appBarSubtitle.copyWith(
                        color: const Color(0xFF7A5F4D),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
        ],
      ),
    );
  }
}
