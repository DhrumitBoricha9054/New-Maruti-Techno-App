import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/login_page.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/splash_page.dart';
import 'package:flutter_application_1/features/shell/presentation/pages/warehouse_shell_page.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    registerFallbackValue(WarehouseSound.dispatchOrder);
    await sl.reset();
    await initDependencies();
    sl.unregister<SoundEffectService>();
    final mockSound = MockSoundEffectService();
    when(() => mockSound.isMuted).thenReturn(false);
    when(() => mockSound.play(any())).thenAnswer((_) async {});
    sl.registerLazySingleton<SoundEffectService>(() => mockSound);
  });

  testWidgets('SplashPage renders Warehouse branding centered on screen',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const SplashPage(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Warehouse'), findsOneWidget);
    expect(find.text('Inventory & Dispatch'), findsOneWidget);
    expect(find.text('Loading Oakland Hub'), findsOneWidget);

    final screenSize = tester.view.physicalSize / tester.view.devicePixelRatio;
    final logoCenter = tester.getCenter(find.byType(UseAnimationIcon));
    expect(logoCenter.dx, closeTo(screenSize.width / 2, 1.0));
    expect(logoCenter.dy, lessThan(screenSize.height * 0.55));
    expect(logoCenter.dy, greaterThan(screenSize.height * 0.35));
  });

  test('arrowDown Lottie animation stays visible with 100% opacity', () {
    final jsonMap = jsonDecode(
      File('assets/animations/arrowDown.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final layers = jsonMap['layers'] as List<dynamic>;
    final layer0 = layers.first as Map<String, dynamic>;
    final ks = layer0['ks'] as Map<String, dynamic>;
    final opacity = ks['o'] as Map<String, dynamic>;

    expect(opacity['a'], 0);
    expect(opacity['k'], 100);
  });

  testWidgets('Top notification and alert banners render at top of screen',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: () => showWarehouseSuccessBanner(
                      context,
                      title: 'OUT-8834 marked ready',
                      subtitle: 'Dispatch sound & status synced',
                    ),
                    child: const Text('Show Success'),
                  ),
                  ElevatedButton(
                    onPressed: () => showWarehouseAlertBanner(
                      context,
                      title: 'Inward Alert',
                      subtitle: 'Supplier name is required',
                    ),
                    child: const Text('Show Alert'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final screenHeight =
        (tester.view.physicalSize / tester.view.devicePixelRatio).height;

    await tester.tap(find.text('Show Success'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('OUT-8834 marked ready'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('OUT-8834 marked ready')).dy,
      lessThan(screenHeight * 0.25),
    );

    await tester.tap(find.text('Show Alert'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Inward Alert'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Inward Alert')).dy,
      lessThan(screenHeight * 0.25),
    );

    // Wait past auto-dismiss timer so no pending timers remain.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('LoginPage renders Welcome back form', (tester) async {
    final authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(
      const AuthState(status: AuthStatus.unauthenticated),
    );
    when(() => authBloc.stream).thenAnswer(
      (_) => const Stream<AuthState>.empty(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: const LoginPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in to Oakland Hub'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('WarehouseShellPage navigates across Home, Inward, Outward, Items',
      (tester) async {
    const session = UserSession(
      id: 'op-001',
      fullName: 'Elena Vance',
      firstName: 'Elena',
      initials: 'EV',
      email: 'elena.vance@oaklandhub.io',
      hubName: 'Oakland Hub',
      role: 'Shift Lead',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const WarehouseShellPage(session: session),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Hi, Elena'), findsOneWidget);
    expect(find.text('Total stock value'), findsOneWidget);

    // Notification bell opens notifications & alerts panel anchored at top.
    await tester.tap(find.byType(UseAnimationIcon).first);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Hub Notifications & Alerts'), findsOneWidget);
    final screenHeight =
        (tester.view.physicalSize / tester.view.devicePixelRatio).height;
    expect(
      tester.getTopLeft(find.text('Hub Notifications & Alerts')).dy,
      lessThan(screenHeight * 0.25),
    );
    await tester.tap(find.text('Dismiss'));
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.text('Inward'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Inward receipts'), findsOneWidget);
    expect(find.text('Osram Opto Supply'), findsOneWidget);

    await tester.tap(find.text('Outward'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Outward dispatch'), findsOneWidget);
    expect(find.text('Meridian Studio'), findsOneWidget);

    await tester.tap(find.text('Items'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Item catalog'), findsOneWidget);
    expect(find.text('24V Constant Driver 150W'), findsOneWidget);
  });
}
