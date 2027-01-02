import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/utils/date_formatters.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:flutter_application_1/features/profile/presentation/pages/profile_page.dart';

const List<BoxShadow> _kHomeCardShadow = [
  BoxShadow(
    color: Color(0x0E111827),
    blurRadius: 24,
    offset: Offset(0, 8),
  ),
  BoxShadow(
    color: Color(0x06111827),
    blurRadius: 6,
    offset: Offset(0, 2),
  ),
];

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.session,
    required this.soundService,
    required this.onNavigatePageKey,
    required this.onOpenCustomers,
    required this.onOpenUsers,
    this.onOpenPi,
    this.onOpenInventory,
    this.onOpenEmployees,
    this.onOpenReports,
  });

  final UserSession session;
  final SoundEffectService soundService;
  final ValueChanged<String> onNavigatePageKey;
  final VoidCallback onOpenCustomers;
  final VoidCallback onOpenUsers;
  final VoidCallback? onOpenPi;
  final VoidCallback? onOpenInventory;
  final VoidCallback? onOpenEmployees;
  final VoidCallback? onOpenReports;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.homeCanvas,
      child: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          final topInset = MediaQuery.paddingOf(context).top;

          return Stack(
            children: [
              // Seamless warm-peach curved-arc backdrop framing the header and greeting hero.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: topInset + 228,
                child: const _WarmHeaderBackdrop(),
              ),
              Column(
                children: [
                  // Pinned top row so pull-to-refresh glides cleanly beneath without a white gap.
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 10),
                    child: WarehouseBrandBar(
                      onOpenProfile: () => _showOperatorSheet(context),
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.homeOrangeStrong,
                      backgroundColor: AppColors.homeCard,
                      onRefresh: () async {
                        context
                            .read<DashboardBloc>()
                            .add(const DashboardLoaded());
                      },
                      child: ListView(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          MediaQuery.paddingOf(context).bottom + 104,
                        ),
                        children: [
                          _buildBody(context, state),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, DashboardState state) {
    if (state.status == DashboardStatus.loading && state.summary == null) {
      return const DashboardSkeleton();
    }
    if (state.status == DashboardStatus.failure && state.summary == null) {
      return WarehouseErrorCard(
        title: 'Could not load dashboard',
        subtitle: state.errorMessage ?? 'Check your connection.',
        onRetry: () =>
            context.read<DashboardBloc>().add(const DashboardLoaded()),
      );
    }
    final summary = state.summary;
    if (summary == null) return const SizedBox.shrink();

    final kpis = summary.kpis;
    final sections = <Widget>[
      _TimeGreetingHero(userName: session.firstName),
      const SizedBox(height: 16),
      _QuickOverviewGrid(
        kpis: kpis,
        allItems: summary.allItems,
        session: session,
        onNavigatePageKey: onNavigatePageKey,
        onOpenCustomers: onOpenCustomers,
      ),
      if (summary.dailyActivity.isNotEmpty) ...[
        const SizedBox(height: 14),
        _DailyActivityChartCard(points: summary.dailyActivity),
      ],
      const SizedBox(height: 14),
      _InwardStatusCard(kpis: kpis),
      if (summary.piMonthly.isNotEmpty &&
          session.hasAccess(PageAccessKey.pi)) ...[
        const SizedBox(height: 14),
        _PiMonthlyChartCard(
          points: summary.piMonthly,
          onTapOpenPi: onOpenPi,
        ),
      ],
      if (session.hasAccess(PageAccessKey.employees)) ...[
        const SizedBox(height: 14),
        _EmployeesTodayCard(
          employeesToday: summary.employeesToday,
          onTap: onOpenEmployees,
        ),
      ],
      if (session.hasAccess(PageAccessKey.inventory) ||
          session.hasAccess(PageAccessKey.outward)) ...[
        const SizedBox(height: 14),
        _InventoryAlertsCard(
          alerts: summary.inventoryAlerts,
          onTapOpen: onOpenInventory,
        ),
      ],
      const SizedBox(height: 14),
      _TodayPlatingUsedCard(items: summary.todayPlatingUsed),
      const SizedBox(height: 14),
      _OpenInwardCustomersCard(
        customers: summary.openInwardCustomers,
        onTapCustomer: (cust) => _showCustomerOpenDetailsSheet(
          context,
          cust.customerId,
          cust.customerName,
        ),
        onTapAllInwards: session.hasAccess(PageAccessKey.inward)
            ? () => onNavigatePageKey(PageAccessKey.inward)
            : null,
      ),
    ];

    return _HomeAnimatedBody(children: sections);
  }

  void _showOperatorSheet(BuildContext context) {
    final summary = context.read<DashboardBloc>().state.summary;
    AuthBloc? authBloc;
    try {
      authBloc = context.read<AuthBloc>();
    } catch (_) {
      authBloc = null;
    }

    final allowMotion = AppMotion.enabled(context);
    final profileWidget = ProfilePage(
      session: session,
      soundService: soundService,
      summary: summary,
      onOpenCustomers: onOpenCustomers,
      onOpenUsers: onOpenUsers,
      onOpenPi: onOpenPi,
      onOpenInventory: onOpenInventory,
      onOpenEmployees: onOpenEmployees,
      onOpenReports: onOpenReports,
    );

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration:
            allowMotion ? const Duration(milliseconds: 300) : Duration.zero,
        reverseTransitionDuration:
            allowMotion ? const Duration(milliseconds: 220) : Duration.zero,
        pageBuilder: (routeContext, _, _) {
          if (authBloc != null) {
            return BlocProvider<AuthBloc>.value(
              value: authBloc,
              child: profileWidget,
            );
          }
          return profileWidget;
        },
        transitionsBuilder: (context, animation, _, child) {
          if (!allowMotion) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

class _WarmHeaderBackdrop extends StatelessWidget {
  const _WarmHeaderBackdrop();

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(
      painter: _PeachArcBackdropPainter(),
      child: SizedBox.expand(),
    );
  }
}

class _PeachArcBackdropPainter extends CustomPainter {
  const _PeachArcBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Base warm cream-peach gradient fading cleanly into the #F6F7F9 canvas.
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomCenter,
        stops: [0.0, 0.55, 0.85, 1.0],
        colors: [
          Color(0xFFFFF8F2),
          Color(0xFFFFF5EC),
          Color(0xFFFAF6F3),
          AppColors.homeCanvas,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), basePaint);

    // Sweeping upper-right warm peach radial glow matching the reference.
    final upperArcRect = Rect.fromCircle(
      center: Offset(w * 0.96, h * 0.14),
      radius: w * 0.72,
    );
    final upperGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.35, -0.35),
        radius: 0.92,
        colors: [
          const Color(0xFFFFBE8A).withValues(alpha: 0.62),
          const Color(0xFFFFD8B8).withValues(alpha: 0.36),
          const Color(0xFFFFF2E6).withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(upperArcRect);
    canvas.drawCircle(
      Offset(w * 0.96, h * 0.14),
      w * 0.72,
      upperGlow,
    );

    // Crisp translucent white curved arc sweeping from top-center to right.
    final arcPath = Path()
      ..moveTo(w * 0.50, 0)
      ..quadraticBezierTo(w * 0.80, h * 0.24, w * 0.52, h * 0.62);
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = Colors.white.withValues(alpha: 0.62);
    canvas.drawPath(arcPath, arcPaint);

    // Soft secondary lower-right peach curve sweeping smoothly beneath the stock row.
    final lowerCenter = Offset(w * 1.08, h * 0.98);
    final lowerRadius = w * 0.34;
    final lowerPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.2, -0.2),
        radius: 0.95,
        colors: [
          const Color(0xFFFFB278).withValues(alpha: 0.50),
          const Color(0xFFFFD8B8).withValues(alpha: 0.22),
          AppColors.homeCanvas.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.62, 1.0],
      ).createShader(Rect.fromCircle(center: lowerCenter, radius: lowerRadius));
    canvas.drawCircle(lowerCenter, lowerRadius, lowerPaint);

    // Subtle left corner warm ambient kiss.
    final leftGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.85, -0.4),
        radius: 0.85,
        colors: [
          const Color(0xFFFFDFC7).withValues(alpha: 0.28),
          const Color(0xFFFFDFC7).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w * 0.6, h * 0.7));
    canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.6, h * 0.7), leftGlow);
  }

  @override
  bool shouldRepaint(covariant _PeachArcBackdropPainter oldDelegate) => false;
}

class _TimeGreetingHero extends StatefulWidget {
  const _TimeGreetingHero({required this.userName});

  final String userName;

  @override
  State<_TimeGreetingHero> createState() => _TimeGreetingHeroState();
}

enum _DayPhase { morning, afternoon, evening, night }

class _TimeGreetingHeroState extends State<_TimeGreetingHero>
    with TickerProviderStateMixin {
  late final AnimationController _ambientCtrl;
  late final AnimationController _spinCtrl;
  late final AnimationController _enterCtrl;

  _DayPhase get _phase {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return _DayPhase.morning;
    if (hour >= 12 && hour < 17) return _DayPhase.afternoon;
    if (hour >= 17 && hour < 21) return _DayPhase.evening;
    return _DayPhase.night;
  }

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.enabled(context)) {
      _ambientCtrl.repeat(reverse: true);
      _spinCtrl.repeat();
      if (_enterCtrl.isDismissed) {
        _enterCtrl.forward();
      }
    } else {
      _ambientCtrl.stop();
      _spinCtrl.stop();
      _enterCtrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    _spinCtrl.dispose();
    _enterCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);
    final phase = _phase;
    final (greeting, accent) = switch (phase) {
      _DayPhase.morning => (
          'Good Morning',
          const Color(0xFFD97706),
        ),
      _DayPhase.afternoon => (
          'Good Afternoon',
          const Color(0xFFE56A1B),
        ),
      _DayPhase.evening => (
          'Good Evening',
          const Color(0xFFE56A1B),
        ),
      _DayPhase.night => (
          'Good Night',
          const Color(0xFF4338CA),
        ),
    };

    final displayName =
        widget.userName.trim().isNotEmpty ? widget.userName.trim() : 'there';

    final isSun = phase == _DayPhase.afternoon;

    final hero = LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final artWidth = (maxW * 0.48).clamp(136.0, 186.0);
        final artRightOffset = maxW < 340 ? -42.0 : -34.0;
        final rightTextPad =
            (artWidth + artRightOffset + 6.0).clamp(108.0, 156.0);

        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 118),
          child: SizedBox(
            width: double.infinity,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                // Transparent warehouse & orange forklift illustration on the right.
                Positioned(
                  right: artRightOffset,
                  bottom: -14,
                  width: artWidth,
                  child: IgnorePointer(
                    child: Image.asset(
                      'assets/images/hero_warehouse.png',
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomRight,
                    ),
                  ),
                ),

                // Crisp open editorial greeting text directly on the warm peach backdrop.
                Padding(
                  padding: EdgeInsets.only(right: rightTextPad, top: 8, bottom: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: AnimatedBuilder(
                              animation:
                                  Listenable.merge([_ambientCtrl, _spinCtrl]),
                              builder: (context, _) {
                                final pulse = motion
                                    ? Curves.easeInOut
                                        .transform(_ambientCtrl.value)
                                    : 0.5;
                                final floatY =
                                    motion ? (pulse - 0.5) * 2.0 : 0.0;
                                final spinAngle = (motion && isSun)
                                    ? _spinCtrl.value * math.pi * 2
                                    : 0.0;
                                final tiltAngle = (motion && !isSun)
                                    ? (pulse - 0.5) * 0.14
                                    : 0.0;

                                return Transform.translate(
                                  offset: Offset(0, floatY),
                                  child: Transform.rotate(
                                    angle: isSun ? spinAngle : tiltAngle,
                                    child: CustomPaint(
                                      size: const Size.square(21),
                                      painter: _CelestialGlyphPainter(
                                        phase: phase,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                greeting,
                                maxLines: 1,
                                softWrap: false,
                                style: GoogleFonts.spaceGrotesk(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                  letterSpacing: 0.35,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Welcome back,',
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.1,
                          color: const Color(0xFF4B5563),
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        displayName,
                        maxLines: 2,
                        softWrap: true,
                        style: GoogleFonts.outfit(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.45,
                          color: const Color(0xFF161B26),
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!motion) return hero;
    return AnimatedBuilder(
      animation: _enterCtrl,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_enterCtrl.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - t)),
            child: child,
          ),
        );
      },
      child: hero,
    );
  }
}

class _CelestialGlyphPainter extends CustomPainter {
  const _CelestialGlyphPainter({
    required this.phase,
    required this.color,
  });

  final _DayPhase phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    final solid = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (phase) {
      case _DayPhase.afternoon:
        final c = Offset(w / 2, h / 2);
        canvas.drawCircle(c, w * 0.22, fill);
        canvas.drawCircle(c, w * 0.22, stroke);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final p1 = Offset(
            c.dx + math.cos(a) * w * 0.34,
            c.dy + math.sin(a) * w * 0.34,
          );
          final p2 = Offset(
            c.dx + math.cos(a) * w * 0.44,
            c.dy + math.sin(a) * w * 0.44,
          );
          canvas.drawLine(p1, p2, stroke);
        }
      case _DayPhase.morning:
        final horizonY = h * 0.68;
        final c = Offset(w / 2, horizonY);
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: w * 0.24),
          math.pi,
          math.pi,
          true,
          fill,
        );
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: w * 0.24),
          math.pi,
          math.pi,
          false,
          stroke,
        );
        for (final deg in [-150.0, -120.0, -90.0, -60.0, -30.0]) {
          final a = deg * math.pi / 180;
          final p1 = Offset(
            c.dx + math.cos(a) * w * 0.34,
            c.dy + math.sin(a) * w * 0.34,
          );
          final p2 = Offset(
            c.dx + math.cos(a) * w * 0.43,
            c.dy + math.sin(a) * w * 0.43,
          );
          canvas.drawLine(p1, p2, stroke);
        }
        canvas.drawLine(
          Offset(w * 0.14, horizonY),
          Offset(w * 0.86, horizonY),
          stroke,
        );
      case _DayPhase.evening:
        final horizonY = h * 0.60;
        final c = Offset(w / 2, horizonY);
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: w * 0.24),
          math.pi,
          math.pi,
          true,
          fill,
        );
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: w * 0.24),
          math.pi,
          math.pi,
          false,
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.14, horizonY),
          Offset(w * 0.86, horizonY),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.26, horizonY + h * 0.14),
          Offset(w * 0.74, horizonY + h * 0.14),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.36, horizonY + h * 0.26),
          Offset(w * 0.64, horizonY + h * 0.26),
          stroke,
        );
      case _DayPhase.night:
        final outer = Path()
          ..addOval(
            Rect.fromCircle(center: Offset(w * 0.46, h * 0.54), radius: w * 0.32),
          );
        final cut = Path()
          ..addOval(
            Rect.fromCircle(center: Offset(w * 0.62, h * 0.42), radius: w * 0.28),
          );
        final moon = Path.combine(PathOperation.difference, outer, cut);
        canvas.drawPath(moon, fill);
        canvas.drawPath(moon, stroke);
        canvas.drawCircle(Offset(w * 0.76, h * 0.26), w * 0.055, solid);
        canvas.drawCircle(Offset(w * 0.84, h * 0.46), w * 0.038, solid);
    }
  }

  @override
  bool shouldRepaint(covariant _CelestialGlyphPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.color != color;
}

class _QuickOverviewGrid extends StatelessWidget {
  const _QuickOverviewGrid({
    required this.kpis,
    required this.allItems,
    required this.session,
    required this.onNavigatePageKey,
    required this.onOpenCustomers,
  });

  final DashboardKpis kpis;
  final List<DashboardItemSummary> allItems;
  final UserSession session;
  final ValueChanged<String> onNavigatePageKey;
  final VoidCallback onOpenCustomers;

  @override
  Widget build(BuildContext context) {
    final itemsTap = session.hasAccess(PageAccessKey.item)
        ? () => onNavigatePageKey(PageAccessKey.item)
        : null;
    final partiesTap =
        session.hasAccess(PageAccessKey.customer) ? onOpenCustomers : null;
    final inwardTap = session.hasAccess(PageAccessKey.inward)
        ? () => onNavigatePageKey(PageAccessKey.inward)
        : null;
    final outwardTap = session.hasAccess(PageAccessKey.outward)
        ? () => onNavigatePageKey(PageAccessKey.outward)
        : null;

    final sellCount =
        allItems.where((e) => e.itemType.toLowerCase() == 'customer').length;
    final piCount =
        allItems.where((e) => e.itemType.toLowerCase() == 'supplier').length;
    final itemsMeta = (sellCount + piCount) > 0
        ? '$sellCount sell · $piCount PI'
        : 'Active catalog';

    final totalParties = kpis.totalCustomers + kpis.totalSuppliers;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _KpiSummaryCard(
                title: 'Total Items',
                value: '${kpis.totalItems}',
                trailingText: itemsMeta,
                icon: LucideGlyph.package,
                iconBg: const Color(0xFFF1F3F6),
                iconColor: AppColors.homeInk,
                onTap: itemsTap,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KpiSummaryCard(
                title: 'Total Parties',
                value: '$totalParties',
                trailingText:
                    '${kpis.totalCustomers} cus · ${kpis.totalSuppliers} sup',
                icon: LucideGlyph.users,
                iconBg: const Color(0xFFFFF4E0),
                iconColor: const Color(0xFFD97706),
                onTap: partiesTap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _KpiSummaryCard(
                title: 'Inward Entries',
                value: '${kpis.totalInwards}',
                trailingText: inwardTap != null ? 'View all' : 'Entries',
                trailingHighlight: inwardTap != null,
                icon: LucideGlyph.arrowDownToLine,
                iconBg: AppColors.homeOrangeTint,
                iconColor: AppColors.homeOrangeStrong,
                onTap: inwardTap,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KpiSummaryCard(
                title: 'Outward Entries',
                value: '${kpis.totalOutwards}',
                trailingText: outwardTap != null ? 'View all' : 'Dispatched',
                trailingHighlight: outwardTap != null,
                icon: LucideGlyph.truck,
                iconBg: const Color(0xFFE3F5EC),
                iconColor: AppColors.success,
                onTap: outwardTap,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KpiSummaryCard extends StatefulWidget {
  const _KpiSummaryCard({
    required this.title,
    required this.value,
    required this.trailingText,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.trailingHighlight = false,
    this.onTap,
  });

  final String title;
  final String value;
  final String trailingText;
  final LucideGlyph icon;
  final Color iconBg;
  final Color iconColor;
  final bool trailingHighlight;
  final VoidCallback? onTap;

  @override
  State<_KpiSummaryCard> createState() => _KpiSummaryCardState();
}

class _KpiSummaryCardState extends State<_KpiSummaryCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);
    final card = AnimatedScale(
      scale: (_pressed && motion) ? 0.975 : 1.0,
      duration: motion ? const Duration(milliseconds: 120) : Duration.zero,
      curve: Curves.easeOut,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.homeCard,
          borderRadius: BorderRadius.circular(20),
          boxShadow: _kHomeCardShadow,
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 2,
                    style: AppTypography.meta.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.homeMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: widget.iconBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: AppLucideIcon(
                    widget.icon,
                    size: 16,
                    color: widget.iconColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                widget.value,
                maxLines: 1,
                style: AppTypography.statValue.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeInk,
                  height: 1.05,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.trailingText,
              maxLines: 2,
              style: AppTypography.badge.copyWith(
                fontSize: 11,
                fontWeight:
                    widget.trailingHighlight ? FontWeight.w700 : FontWeight.w500,
                color: widget.trailingHighlight
                    ? AppColors.homeOrangeStrong
                    : AppColors.homeMuted,
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.onTap == null) return card;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: card,
    );
  }
}

class _EmployeesTodayCard extends StatelessWidget {
  const _EmployeesTodayCard({
    required this.employeesToday,
    this.onTap,
  });

  final EmployeesTodaySummary employeesToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final activeWorkers =
        employeesToday.presentCount + employeesToday.absentCount;

    return WarehouseCard(
      onTap: onTap,
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.homeOrangeTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const AppLucideIcon(
                  LucideGlyph.users,
                  size: 16,
                  color: AppColors.homeOrangeStrong,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Employees Today',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeInk,
                      ),
                    ),
                    Text(
                      employeesToday.date.isNotEmpty
                          ? 'Daily attendance · ${formatDisplayDate(employeesToday.date)}'
                          : 'Daily attendance summary',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.meta.copyWith(
                        fontSize: 11,
                        color: AppColors.homeMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Text(
                  'Open',
                  style: AppTypography.badge.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeOrangeStrong,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _EmployeeStatTile(
                  label: 'ACTIVE WORKERS',
                  value: '$activeWorkers',
                  valueColor: AppColors.homeInk,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _EmployeeStatTile(
                  label: 'PRESENT TODAY',
                  value: '${employeesToday.presentCount}',
                  valueColor: employeesToday.presentCount > 0
                      ? AppColors.success
                      : AppColors.homeInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _EmployeeStatTile(
                  label: 'ABSENT TODAY',
                  value: '${employeesToday.absentCount}',
                  valueColor: employeesToday.absentCount > 0
                      ? AppColors.critical
                      : AppColors.homeInk,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _EmployeeStatTile(
                  label: 'HOURS TODAY',
                  value: '${employeesToday.totalHours.toStringAsFixed(1)}h',
                  valueColor: AppColors.homeInk,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmployeeStatTile extends StatelessWidget {
  const _EmployeeStatTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.homeSoftSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.badge.copyWith(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
              color: AppColors.homeMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.statValue.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: valueColor,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyActivityChartCard extends StatefulWidget {
  const _DailyActivityChartCard({required this.points});

  final List<DailyActivityPoint> points;

  @override
  State<_DailyActivityChartCard> createState() =>
      _DailyActivityChartCardState();
}

class _DailyActivityChartCardState extends State<_DailyActivityChartCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final ScrollController _scrollCtrl;
  bool _started = false;
  bool _scrolledToLatest = false;
  bool _canScroll = false;
  bool _atStart = true;
  bool _atEnd = true;
  int? _selectedIdx;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _scrollCtrl = ScrollController()..addListener(_syncScrollButtons);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initScrollPosition());
  }

  void _initScrollPosition() {
    if (!mounted || !_scrollCtrl.hasClients) return;
    final max = _scrollCtrl.position.maxScrollExtent;
    if (!_scrolledToLatest && max > 0.5) {
      _scrolledToLatest = true;
      _scrollCtrl.jumpTo(max);
    }
    _syncScrollButtons();
  }

  void _syncScrollButtons() {
    if (!mounted || !_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    final max = pos.maxScrollExtent;
    final nextCan = max > 1.0;
    final nextStart = !nextCan || pos.pixels <= 1.0;
    final nextEnd = !nextCan || pos.pixels >= max - 1.0;
    if (nextCan != _canScroll || nextStart != _atStart || nextEnd != _atEnd) {
      setState(() {
        _canScroll = nextCan;
        _atStart = nextStart;
        _atEnd = nextEnd;
      });
    }
  }

  void _scrollBy(double delta) {
    if (!_scrollCtrl.hasClients) return;
    final target = (_scrollCtrl.offset + delta)
        .clamp(0.0, _scrollCtrl.position.maxScrollExtent);
    _scrollCtrl.animateTo(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowMotion = AppMotion.enabled(context);
    if (allowMotion && !_started) {
      _started = true;
      _ctrl.forward(from: 0);
    } else if (!allowMotion) {
      _ctrl.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant _DailyActivityChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncScrollButtons());
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  static const List<String> _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _monthKeyFromPoint(DailyActivityPoint p) {
    final date = p.date.trim();
    if (date.length >= 7 && RegExp(r'^\d{4}-\d{2}').hasMatch(date)) {
      return date.substring(0, 7);
    }
    return p.label.isNotEmpty ? p.label : date;
  }

  static String _formatMonthLabel(String key) {
    if (key.length >= 7 && RegExp(r'^\d{4}-\d{2}').hasMatch(key)) {
      final year = key.substring(2, 4);
      final month = int.tryParse(key.substring(5, 7)) ?? 1;
      final idx = (month - 1).clamp(0, 11);
      return '${_monthNames[idx]} $year';
    }
    return key.length > 7 ? key.substring(0, 7) : key;
  }

  static String _currentMonthKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  List<DailyActivityPoint> _aggregateMonthly(List<DailyActivityPoint> raw) {
    final grouped = <String, ({int inward, int outward})>{};
    for (final p in raw) {
      final key = _monthKeyFromPoint(p);
      final prev = grouped[key];
      grouped[key] = (
        inward: (prev?.inward ?? 0) + p.inwardCount,
        outward: (prev?.outward ?? 0) + p.outwardCount,
      );
    }
    final currentKey = _currentMonthKey();
    grouped.putIfAbsent(currentKey, () => (inward: 0, outward: 0));
    final keys = grouped.keys.toList()..sort();
    return [
      for (final k in keys)
        DailyActivityPoint(
          date: k,
          label: _formatMonthLabel(k),
          inwardCount: grouped[k]!.inward,
          outwardCount: grouped[k]!.outward,
        ),
    ];
  }

  String _shortDayLabel(DailyActivityPoint p) {
    if (p.label.isNotEmpty) return p.label;
    return _formatMonthLabel(p.date);
  }

  @override
  Widget build(BuildContext context) {
    final points = _aggregateMonthly(widget.points);
    final allowMotion = AppMotion.enabled(context);
    final currentIdx = points.indexWhere((p) => p.date == _currentMonthKey());
    final defaultIdx = currentIdx != -1 ? currentIdx : points.length - 1;
    final selectedIdx = _selectedIdx != null && _selectedIdx! < points.length
        ? _selectedIdx!
        : defaultIdx;
    final selectedPoint = points[selectedIdx];
    final maxVal = points
        .map((p) =>
            p.inwardCount > p.outwardCount ? p.inwardCount : p.outwardCount)
        .fold<int>(1, (a, b) => b > a ? b : a);
    const barCurve = Cubic(0.2, 0.8, 0.2, 1.0);
    final displayDate = _shortDayLabel(selectedPoint);

    final highestTotal = points
        .map((p) => p.inwardCount + p.outwardCount)
        .fold<int>(0, (a, b) => b > a ? b : a);
    final avgTotal = points.isEmpty
        ? 0.0
        : points.fold<int>(0, (s, p) => s + p.inwardCount + p.outwardCount) /
            points.length;

    return WarehouseCard(
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_canScroll)
                _ChartScrollArrowButton(
                  key: const ValueKey('daily-chart-left-arrow'),
                  glyph: LucideGlyph.chevronLeft,
                  enabled: !_atStart,
                  tooltip: 'Older days',
                  onPressed: () => _scrollBy(-140),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: _canScroll
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Inward vs Outward Activity',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeInk,
                      ),
                    ),
                    Text(
                      'Monthly voucher counts (${points.length} ${points.length == 1 ? 'month' : 'months'})',
                      style: AppTypography.meta.copyWith(
                        fontSize: 11,
                        color: AppColors.homeMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (_canScroll)
                _ChartScrollArrowButton(
                  key: const ValueKey('daily-chart-right-arrow'),
                  glyph: LucideGlyph.chevronRight,
                  enabled: !_atEnd,
                  tooltip: 'Newer days',
                  onPressed: () => _scrollBy(140),
                )
              else
                Wrap(
                  spacing: 10,
                  children: const [
                    _LegendDot(color: Color(0xFFEA580C), label: 'In'),
                    _LegendDot(color: Color(0xFF0284C7), label: 'Out'),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final rawT = allowMotion ? _ctrl.value : 1.0;
              return NotificationListener<ScrollMetricsNotification>(
                onNotification: (notification) {
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => _initScrollPosition());
                  return false;
                },
                child: Stack(
                  children: [
                    Positioned.fill(
                      top: 24,
                      bottom: 24,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(
                          4,
                          (_) => Container(
                            height: 1,
                            color: const Color(0xFFF3F4F6),
                          ),
                        ),
                      ),
                    ),
                    SingleChildScrollView(
                      controller: _scrollCtrl,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(points.length, (i) {
                          final p = points[i];
                          final start = (i * 0.04).clamp(0.0, 0.35);
                          final local = ((rawT - start) / (1.0 - start))
                              .clamp(0.0, 1.0);
                          final t =
                              allowMotion ? barCurve.transform(local) : 1.0;
                          final labelOpacity =
                              ((local - 0.35) / 0.65).clamp(0.0, 1.0);
                          final inH = ((p.inwardCount / maxVal) * 88 * t)
                              .clamp(6.0, 88.0);
                          final outH = ((p.outwardCount / maxVal) * 88 * t)
                              .clamp(6.0, 88.0);
                          final isSelected = i == selectedIdx;

                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _selectedIdx = i),
                            child: Container(
                              margin: EdgeInsets.only(
                                left: 2,
                                right: i < points.length - 1 ? 12 : 2,
                              ),
                              padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFFFF4EC)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    height: 112,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Opacity(
                                              opacity: labelOpacity,
                                              child: Text(
                                                '${p.inwardCount}',
                                                style: AppTypography.badge
                                                    .copyWith(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      const Color(0xFFEA580C),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Stack(
                                              alignment: Alignment.bottomCenter,
                                              children: [
                                                Container(
                                                  width: 10,
                                                  height: 88,
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFF3F4F6),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                ),
                                                Container(
                                                  width: 10,
                                                  height: inH,
                                                  decoration: BoxDecoration(
                                                    gradient:
                                                        const LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                                        Color(0xFFFF8C3A),
                                                        Color(0xFFEA580C),
                                                      ],
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 5),
                                        Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Opacity(
                                              opacity: labelOpacity,
                                              child: Text(
                                                '${p.outwardCount}',
                                                style: AppTypography.badge
                                                    .copyWith(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      const Color(0xFF0284C7),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Stack(
                                              alignment: Alignment.bottomCenter,
                                              children: [
                                                Container(
                                                  width: 10,
                                                  height: 88,
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFF3F4F6),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                ),
                                                Container(
                                                  width: 10,
                                                  height: outH,
                                                  decoration: BoxDecoration(
                                                    gradient:
                                                        const LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                                        Color(0xFF38BDF8),
                                                        Color(0xFF0284C7),
                                                      ],
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _shortDayLabel(p),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.badge.copyWith(
                                      fontSize: 10,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? AppColors.homeInk
                                          : AppColors.homeMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: const [
              _LegendDot(color: Color(0xFFEA580C), label: 'Inward'),
              SizedBox(width: 14),
              _LegendDot(color: Color(0xFF0284C7), label: 'Outward'),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F6)),
          const SizedBox(height: 10),
          _ChartSummaryRow(
            label: displayDate,
            value:
                '${selectedPoint.inwardCount} in · ${selectedPoint.outwardCount} out',
            highlight: true,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F6)),
          ),
          _ChartSummaryRow(
            label: 'Highest',
            value: '$highestTotal entries',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F6)),
          ),
          _ChartSummaryRow(
            label: 'Average',
            value: '${avgTotal.toStringAsFixed(1)} / month',
          ),
        ],
      ),
    );
  }
}

class _ChartSummaryRow extends StatelessWidget {
  const _ChartSummaryRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.meta.copyWith(
              fontSize: 12,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.w400,
              color: highlight ? AppColors.homeOrange : AppColors.homeMuted,
            ),
          ),
        ),
        Text(
          value,
          style: AppTypography.cardTitle.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.homeInk,
          ),
        ),
      ],
    );
  }
}

class _ChartScrollArrowButton extends StatelessWidget {
  const _ChartScrollArrowButton({
    super.key,
    required this.glyph,
    required this.enabled,
    required this.tooltip,
    required this.onPressed,
  });

  final LucideGlyph glyph;
  final bool enabled;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        onPressed: enabled ? onPressed : null,
        icon: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: enabled ? AppColors.homeSoftSurface : Colors.transparent,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: AppLucideIcon(
            glyph,
            size: 16,
            color: enabled
                ? AppColors.homeInk
                : AppColors.homeMuted.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}

class _InwardStatusCard extends StatelessWidget {
  const _InwardStatusCard({required this.kpis});

  final DashboardKpis kpis;

  @override
  Widget build(BuildContext context) {
    final total =
        kpis.pendingInwards + kpis.partialInwards + kpis.completedInwards;
    final allowMotion = AppMotion.enabled(context);

    return WarehouseCard(
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Inward Status',
            style: AppTypography.sectionTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.homeInk,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$total inward voucher${total == 1 ? '' : 's'} tracked',
            style: AppTypography.meta.copyWith(
              fontSize: 11,
              color: AppColors.homeMuted,
            ),
          ),
          const SizedBox(height: 16),
          if (total <= 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'No inward entries yet.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.homeMuted),
                ),
              ),
            )
          else
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: allowMotion ? 0.0 : 1.0, end: 1.0),
                duration: allowMotion
                    ? const Duration(milliseconds: 900)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) {
                  return SizedBox(
                    width: 132,
                    height: 132,
                    child: CustomPaint(
                      painter: _InwardStatusDonutPainter(
                        pending: kpis.pendingInwards,
                        partial: kpis.partialInwards,
                        completed: kpis.completedInwards,
                        progress: progress,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$total',
                              style: AppTypography.statValue.copyWith(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.homeInk,
                              ),
                            ),
                            Text(
                              'Vouchers',
                              style: AppTypography.meta.copyWith(
                                fontSize: 10.5,
                                color: AppColors.homeMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 6,
            children: [
              _LegendDot(
                color: Color(0xFFFDE047),
                label: 'Pending: ${kpis.pendingInwards}',
              ),
              _LegendDot(
                color: Color(0xFF93C5FD),
                label: 'Partial: ${kpis.partialInwards}',
              ),
              _LegendDot(
                color: Color(0xFF86EFAC),
                label: 'Completed: ${kpis.completedInwards}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InwardStatusDonutPainter extends CustomPainter {
  const _InwardStatusDonutPainter({
    required this.pending,
    required this.partial,
    required this.completed,
    required this.progress,
  });

  final int pending;
  final int partial;
  final int completed;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final total = pending + partial + completed;
    const strokeWidth = 14.0;
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = const Color(0xFFF1F3F6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (total <= 0 || progress <= 0) return;

    final segments = <(int count, Color color)>[
      (pending, const Color(0xFFFDE047)),
      (partial, const Color(0xFF93C5FD)),
      (completed, const Color(0xFF86EFAC)),
    ];

    var startAngle = -math.pi / 2;
    final totalSweep = math.pi * 2 * progress.clamp(0.0, 1.0);
    for (final (count, color) in segments) {
      if (count <= 0) continue;
      final sweep = (count / total) * totalSweep;
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _InwardStatusDonutPainter oldDelegate) =>
      oldDelegate.pending != pending ||
      oldDelegate.partial != partial ||
      oldDelegate.completed != completed ||
      oldDelegate.progress != progress;
}

class _InventoryAlertsCard extends StatelessWidget {
  const _InventoryAlertsCard({
    required this.alerts,
    this.onTapOpen,
  });

  final List<InventoryAlertItem> alerts;
  final VoidCallback? onTapOpen;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.criticalTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const AppLucideIcon(
                  LucideGlyph.warehouse,
                  size: 16,
                  color: AppColors.critical,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Inventory Alerts',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeInk,
                      ),
                    ),
                    Text(
                      'PI items at 0 or low stock (≤ 5)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.meta.copyWith(
                        fontSize: 11,
                        color: AppColors.homeMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTapOpen != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTapOpen,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Text(
                      'Open',
                      style: AppTypography.badge.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeOrangeStrong,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (alerts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'All PI items are sufficiently stocked.',
                style: TextStyle(fontSize: 12.5, color: AppColors.homeMuted),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: alerts.length,
                separatorBuilder: (_, _) => const Divider(
                  height: 12,
                  thickness: 1,
                  color: Color(0xFFF1F2F4),
                ),
                itemBuilder: (_, i) {
                  final item = alerts[i];
                  final qtyText = item.stockQty == item.stockQty.roundToDouble()
                      ? item.stockQty.toInt().toString()
                      : item.stockQty.toStringAsFixed(3);
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: onTapOpen,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.cardTitle.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.homeInk,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.criticalTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$qtyText ${item.unitFormat}',
                              style: AppTypography.badge.copyWith(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.critical,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _PiMonthlyChartCard extends StatefulWidget {
  const _PiMonthlyChartCard({
    required this.points,
    this.onTapOpenPi,
  });

  final List<PiMonthlyPoint> points;
  final VoidCallback? onTapOpenPi;

  @override
  State<_PiMonthlyChartCard> createState() => _PiMonthlyChartCardState();
}

class _PiMonthlyChartCardState extends State<_PiMonthlyChartCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _started = false;
  int? _selectedIdx;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowMotion = AppMotion.enabled(context);
    if (allowMotion && !_started) {
      _started = true;
      _ctrl.forward(from: 0);
    } else if (!allowMotion) {
      _ctrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final allowMotion = AppMotion.enabled(context);
    final selectedIdx = _selectedIdx != null && _selectedIdx! < points.length
        ? _selectedIdx!
        : points.length - 1;
    final sel = points[selectedIdx];
    final maxTotal = points
        .map((p) => p.grandTotal)
        .fold<double>(1.0, (a, b) => b > a ? b : a);
    final sumGrand = points.fold<double>(0.0, (acc, p) => acc + p.grandTotal);
    const barCurve = Cubic(0.2, 0.8, 0.2, 1.0);

    return WarehouseCard(
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Purchase (PI) Value',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeInk,
                      ),
                    ),
                    Text(
                      'Last ${points.length} months (With GST vs No GST)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.meta.copyWith(
                        fontSize: 11,
                        color: AppColors.homeMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (widget.onTapOpenPi != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onTapOpenPi,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Text(
                      'Open',
                      style: AppTypography.badge.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeOrangeStrong,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.homeOrangeTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '₹${sumGrand.toStringAsFixed(0)}',
                    style: AppTypography.badge.copyWith(
                      color: AppColors.homeOrangeStrong,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.homeSoftSurface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  sel.label,
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeOrangeStrong,
                  ),
                ),
                Text(
                  'Total: ₹${sel.grandTotal.toStringAsFixed(0)}',
                  style: AppTypography.badge.copyWith(
                    fontSize: 11,
                    color: AppColors.homeInk,
                  ),
                ),
                Text(
                  'GST: ₹${sel.gstAmount.toStringAsFixed(0)}',
                  style: AppTypography.badge.copyWith(
                    fontSize: 11,
                    color: AppColors.homeMuted,
                  ),
                ),
                Text(
                  '${sel.count} PI',
                  style: AppTypography.badge.copyWith(
                    fontSize: 11,
                    color: AppColors.homeMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final rawT = allowMotion ? _ctrl.value : 1.0;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(points.length, (i) {
                  final p = points[i];
                  final start = (i * 0.06).clamp(0.0, 0.35);
                  final local =
                      ((rawT - start) / (1.0 - start)).clamp(0.0, 1.0);
                  final t = allowMotion ? barCurve.transform(local) : 1.0;
                  final totalH =
                      ((p.grandTotal / maxTotal) * 80 * t).clamp(6.0, 80.0);
                  final gstRatio = p.grandTotal > 0
                      ? (p.gstAmount / p.grandTotal).clamp(0.0, 1.0)
                      : 0.0;
                  final gstH = (totalH * gstRatio).clamp(0.0, totalH);
                  final subH = (totalH - gstH).clamp(0.0, totalH);
                  final isSel = i == selectedIdx;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selectedIdx = i),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
                        decoration: BoxDecoration(
                          color: isSel
                              ? AppColors.homeOrangeTint
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            SizedBox(
                              height: 88,
                              child: Stack(
                                alignment: Alignment.bottomCenter,
                                children: [
                                  Container(
                                    width: 14,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF2F3F6),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (gstH > 0)
                                          Container(
                                            width: 14,
                                            height: gstH,
                                            color: isSel
                                                ? AppColors.homeOrange
                                                : const Color(0xFFF8CBAE),
                                          ),
                                        Container(
                                          width: 14,
                                          height: subH > 0 ? subH : 4,
                                          color: isSel
                                              ? const Color(0xFF2563EB)
                                              : const Color(0xFFBFDBFE),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              p.label.length > 6
                                  ? p.label.substring(p.label.length - 6)
                                  : p.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.badge.copyWith(
                                fontSize: 10,
                                fontWeight:
                                    isSel ? FontWeight.w700 : FontWeight.w500,
                                color: isSel
                                    ? AppColors.homeInk
                                    : AppColors.homeMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: const [
              _LegendDot(color: Color(0xFF2563EB), label: 'Base / Non-GST'),
              SizedBox(width: 14),
              _LegendDot(color: Color(0xFFEA580C), label: 'GST'),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _showCustomerOpenDetailsSheet(
  BuildContext context,
  int customerId,
  String customerName,
) async {
  final future = sl<GetDashboardCustomerOpenDetails>()(customerId);
  var activeTab = 0; // 0 = Inward, 1 = Outward

  await showWarehouseBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WarehouseSheetHeader(
                title: customerName,
                subtitle: 'Open inward & linked outward entries',
                onClose: () => Navigator.of(sheetContext).maybePop(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _SheetTabPill(
                      label: 'Inward',
                      selected: activeTab == 0,
                      onTap: () => setModalState(() => activeTab = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SheetTabPill(
                      label: 'Outward',
                      selected: activeTab == 1,
                      onTap: () => setModalState(() => activeTab = 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: FutureBuilder(
                  future: future,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const SizedBox(
                        height: 150,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.homeOrangeStrong,
                          ),
                        ),
                      );
                    }
                    return snapshot.data!.fold(
                      onFailure: (f) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(f.message, style: AppTypography.meta),
                      ),
                      onSuccess: (details) {
                        final rows = activeTab == 0
                            ? details.inwards
                            : details.outwards;
                        if (rows.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: Text(
                                activeTab == 0
                                    ? 'No open inward rows.'
                                    : 'No linked outward rows.',
                                style: AppTypography.meta,
                              ),
                            ),
                          );
                        }
                        return SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < rows.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 14,
                                    color: Color(0xFFF1F3F6),
                                  ),
                                Builder(
                                  builder: (_) {
                                    final r = rows[i];
                                    final ref = (r['inwardNo'] ??
                                            r['outwardNo'] ??
                                            '')
                                        .toString();
                                    final date = formatDisplayDate(
                                      (r['entryDate'] ?? '').toString(),
                                    );
                                    final item =
                                        (r['itemName'] ?? '').toString();
                                    final pcs = r['pcsQty'] ?? 0;
                                    final netKg = r['netWeight'] ?? 0;
                                    final remPcs = r['remainingPcs'];
                                    final remKg = r['remainingNetKg'];
                                    final linkedIn =
                                        (r['inwardNos'] ?? '').toString();
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.isNotEmpty ? item : ref,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.cardTitle,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                [
                                                  if (ref.isNotEmpty) ref,
                                                  if (date.isNotEmpty) date,
                                                ].join(' · '),
                                                style: AppTypography.recordId,
                                              ),
                                              if (activeTab == 1 &&
                                                  linkedIn.isNotEmpty)
                                                Text(
                                                  'Inward: $linkedIn',
                                                  style: AppTypography.meta
                                                      .copyWith(fontSize: 10.5),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '$pcs pcs · $netKg kg',
                                              style: AppTypography.meta
                                                  .copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.homeInk,
                                              ),
                                            ),
                                            if (activeTab == 0 &&
                                                remPcs != null)
                                              Text(
                                                'Rem: $remPcs p · ${remKg ?? 0} kg',
                                                style: AppTypography.meta
                                                    .copyWith(
                                                  fontSize: 10.5,
                                                  color: AppColors
                                                      .homeOrangeStrong,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

class _SheetTabPill extends StatelessWidget {
  const _SheetTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.homeInk : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: AppTypography.button.copyWith(
            fontSize: 12.5,
            color: selected ? Colors.white : AppColors.homeMuted,
          ),
        ),
      ),
    );
  }
}

class _TodayPlatingUsedCard extends StatefulWidget {
  const _TodayPlatingUsedCard({required this.items});

  final List<TodayPlatingUsedItem> items;

  @override
  State<_TodayPlatingUsedCard> createState() => _TodayPlatingUsedCardState();
}

class _TodayPlatingUsedCardState extends State<_TodayPlatingUsedCard> {
  bool _expanded = false;

  static String _fmtGm(double gm) {
    if (gm == gm.roundToDouble()) return '${gm.toInt()} gm';
    return '${gm.toStringAsFixed(gm < 1 ? 3 : 2)} gm';
  }

  @override
  Widget build(BuildContext context) {
    final hasMore = widget.items.length > 2;
    final visible =
        _expanded ? widget.items : widget.items.take(2).toList();

    return WarehouseCard(
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: const AppLucideIcon(
                  LucideGlyph.zap,
                  size: 16,
                  color: Color(0xFF0F766E),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Plating Used",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeInk,
                      ),
                    ),
                    Text(
                      'Raw plating metal consumed today (in grams)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.meta.copyWith(
                        fontSize: 11,
                        color: AppColors.homeMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasMore)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Text(
                      _expanded ? 'Show less' : 'More (${widget.items.length - 2})',
                      style: AppTypography.badge.copyWith(
                        fontSize: 11.5,
                        color: AppColors.homeOrangeStrong,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'No plating metal consumed today.',
                style: TextStyle(fontSize: 12.5, color: AppColors.homeMuted),
              ),
            )
          else
            for (var i = 0; i < visible.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF1F2F4),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visible[i].metalItemName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle.copyWith(
                          fontSize: 13,
                          color: AppColors.homeInk,
                        ),
                      ),
                      if (visible[i].process.isNotEmpty)
                        Text(
                          visible[i].process,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.meta.copyWith(
                            fontSize: 11,
                            color: AppColors.homeMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCCFBF1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _fmtGm(visible[i].totalGm),
                    style: AppTypography.badge.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F766E),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OpenInwardCustomersCard extends StatefulWidget {
  const _OpenInwardCustomersCard({
    required this.customers,
    required this.onTapCustomer,
    this.onTapAllInwards,
  });

  final List<OpenInwardCustomerItem> customers;
  final ValueChanged<OpenInwardCustomerItem> onTapCustomer;
  final VoidCallback? onTapAllInwards;

  @override
  State<_OpenInwardCustomersCard> createState() =>
      _OpenInwardCustomersCardState();
}

class _OpenInwardCustomersCardState extends State<_OpenInwardCustomersCard> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _statusFilter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.customers.where((c) {
      if (_statusFilter != 'all' &&
          c.status.toLowerCase() != _statusFilter) {
        return false;
      }
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return c.customerName.toLowerCase().contains(q) ||
          c.inwardNos.any((n) => n.toLowerCase().contains(q));
    }).toList();

    return SizedBox(
      width: double.infinity,
      child: WarehouseCard(
        color: AppColors.homeCard,
        boxShadow: _kHomeCardShadow,
        radius: 22,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    'Pending & Partial Inwards (${widget.customers.length})',
                    style: AppTypography.sectionTitle.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.homeInk,
                    ),
                  ),
                ),
                if (widget.onTapAllInwards != null) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onTapAllInwards,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Text(
                        'All Inwards',
                        style: AppTypography.badge.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homeOrangeStrong,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.homeSoftSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const AppLucideIcon(
                    LucideGlyph.search,
                    size: 16,
                    color: AppColors.homeMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v.trim()),
                      textAlignVertical: TextAlignVertical.center,
                      style: AppTypography.searchInput.copyWith(fontSize: 13),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                        hintText: 'Find customer / inward...',
                        hintStyle: AppTypography.meta.copyWith(
                          fontSize: 12.5,
                          color: AppColors.homeMuted,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                  if (_query.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                      child: const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Icon(
                          Icons.close_rounded,
                          size: 17,
                          color: AppColors.homeMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final item in const [
                  ('all', 'All'),
                  ('pending', 'Pending'),
                  ('partial', 'Partial'),
                ]) ...[
                  _StatusChipPill(
                    label: item.$2,
                    selected: _statusFilter == item.$1,
                    onTap: () => setState(() => _statusFilter = item.$1),
                  ),
                  if (item.$1 != 'partial') const SizedBox(width: 6),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Center(
                  child: Text(
                    'No pending or partial inwards.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.homeMuted),
                  ),
                ),
              )
            else
              for (var i = 0; i < filtered.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFFF1F2F4),
                    ),
                  ),
                Builder(
                  builder: (_) {
                    final cust = filtered[i];
                    final isPartial = cust.status.toLowerCase() == 'partial';
                    final breakdownParts = <String>[
                      if (cust.pendingCount > 0) '${cust.pendingCount} pending',
                      if (cust.partialCount > 0) '${cust.partialCount} partial',
                    ];
                    final entriesLabel = breakdownParts.isNotEmpty
                        ? '${cust.voucherCount} (${breakdownParts.join(' · ')})'
                        : '${cust.voucherCount} open';

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => widget.onTapCustomer(cust),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    cust.customerName,
                                    softWrap: true,
                                    style: AppTypography.cardTitle.copyWith(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.homeInk,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _MiniMetricPill(
                                  label: isPartial ? 'Partial' : 'Pending',
                                  bg: isPartial
                                      ? AppColors.warningTint
                                      : AppColors.criticalTint,
                                  fg: isPartial
                                      ? AppColors.warning
                                      : AppColors.critical,
                                ),
                              ],
                            ),
                            if (cust.inwardNos.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                cust.inwardNos.join(', '),
                                softWrap: true,
                                style: AppTypography.meta.copyWith(
                                  fontSize: 11,
                                  color: AppColors.homeMuted,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    entriesLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.meta.copyWith(
                                      fontSize: 11,
                                      color: AppColors.homeMuted,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${cust.remainingPcs} pcs',
                                  style: AppTypography.cardTitle.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.homeInk,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '${cust.remainingNetKg.toStringAsFixed(3)} kg',
                                  style: AppTypography.cardTitle.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.homeInk,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _StatusChipPill extends StatelessWidget {
  const _StatusChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.homeInk : AppColors.homeSoftSurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: AppTypography.badge.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.homeMuted,
          ),
        ),
      ),
    );
  }
}

class _MiniMetricPill extends StatelessWidget {
  const _MiniMetricPill({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.badge.copyWith(
          fontSize: 10,
          color: fg,
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.meta.copyWith(
            fontSize: 11,
            color: AppColors.homeMuted,
          ),
        ),
      ],
    );
  }
}

class _HomeAnimatedBody extends StatefulWidget {
  const _HomeAnimatedBody({required this.children});

  final List<Widget> children;

  @override
  State<_HomeAnimatedBody> createState() => _HomeAnimatedBodyState();
}

class _HomeAnimatedBodyState extends State<_HomeAnimatedBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowMotion = AppMotion.enabled(context);
    if (allowMotion && !_started) {
      _started = true;
      _ctrl.forward(from: 0);
    } else if (!allowMotion) {
      _ctrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allowMotion = AppMotion.enabled(context);
    if (!allowMotion) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: widget.children,
      );
    }

    var sectionIndex = 0;
    final animatedChildren = widget.children.map((child) {
      if (child is SizedBox) return child;
      final idx = sectionIndex++;
      final start = (idx * 0.06).clamp(0.0, 0.45);
      final end = (start + 0.55).clamp(0.0, 1.0);
      final curve = Interval(start, end, curve: Curves.easeOutCubic);

      return AnimatedBuilder(
        animation: _ctrl,
        builder: (context, inner) {
          final t = curve.transform(_ctrl.value);
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, 16 * (1.0 - t)),
              child: inner,
            ),
          );
        },
        child: child,
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: animatedChildren,
    );
  }
}
