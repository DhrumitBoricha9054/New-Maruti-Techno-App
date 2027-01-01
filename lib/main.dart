import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/security/pin_lock_service.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/auth_entry_stage.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/pin_lock_page.dart';
import 'package:flutter_application_1/features/shell/presentation/pages/warehouse_shell_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await initDependencies();
  runApp(const WarehouseApp());
}

class WarehouseApp extends StatefulWidget {
  const WarehouseApp({super.key});

  @override
  State<WarehouseApp> createState() => _WarehouseAppState();
}

class _WarehouseAppState extends State<WarehouseApp> {
  static const _minSplashDuration = Duration(milliseconds: 850);

  late final AuthBloc _authBloc;
  Timer? _splashTimer;
  bool _splashHoldDone = false;
  AuthStatus? _prevStatus;
  bool _freshLogin = false;

  @override
  void initState() {
    super.initState();
    _authBloc = sl<AuthBloc>()..add(const AuthSplashStarted());
    _splashTimer = Timer(_minSplashDuration, () {
      if (mounted && !_splashHoldDone) {
        setState(() => _splashHoldDone = true);
      }
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _authBloc,
      child: MaterialApp(
        title: 'New Maruti Techno',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        scrollBehavior: const BouncingScrollBehavior(),
        home: BlocConsumer<AuthBloc, AuthState>(
          listenWhen: (prev, curr) => prev.status != curr.status,
          listener: (context, state) {
            if (_prevStatus == AuthStatus.submitting &&
                state.status == AuthStatus.authenticated) {
              _freshLogin = true;
            } else if (state.status == AuthStatus.unauthenticated ||
                state.status == AuthStatus.initial) {
              _freshLogin = false;
            }
            _prevStatus = state.status;
          },
          builder: (context, state) {
            final isSplash =
                !_splashHoldDone ||
                state.status == AuthStatus.initial ||
                state.status == AuthStatus.checking;
            final Widget screen =
                (!isSplash &&
                    state.status == AuthStatus.authenticated &&
                    state.session != null)
                ? _PinLockGate(
                    key: ValueKey('gate-${state.session!.id}'),
                    session: state.session!,
                    promptSetupOnEnter: _freshLogin,
                  )
                : AuthEntryStage(
                    key: const ValueKey('auth-stage'),
                    isSplash: isSplash,
                  );

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeIn,
              child: screen,
            );
          },
        ),
      ),
    );
  }
}

enum _GateState { checking, unlock, setupPrompt, unlocked }

class _PinLockGate extends StatefulWidget {
  const _PinLockGate({
    super.key,
    required this.session,
    required this.promptSetupOnEnter,
  });

  final UserSession session;
  final bool promptSetupOnEnter;

  @override
  State<_PinLockGate> createState() => _PinLockGateState();
}

class _PinLockGateState extends State<_PinLockGate>
    with WidgetsBindingObserver {
  static const _backgroundLockTimeout = Duration(minutes: 2);

  _GateState _gate = _GateState.checking;
  bool _pinEnabled = false;
  bool _biometricEnabled = false;
  bool _pinLockedInitially = false;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resolveGate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      _pausedAt = null;
      if (pausedAt != null &&
          _pinEnabled &&
          _gate == _GateState.unlocked &&
          DateTime.now().difference(pausedAt) >= _backgroundLockTimeout) {
        setState(() => _gate = _GateState.unlock);
      }
    }
  }

  Future<void> _resolveGate() async {
    final pinService = sl<PinLockService>();
    MobileSecurityStatus status;
    try {
      status = await pinService.getSecurityStatus();
    } catch (_) {
      status = MobileSecurityStatus(
        pinEnabled: widget.session.pinEnabled,
        biometricEnabled: widget.session.biometricEnabled,
      );
    }
    if (!mounted) return;
    _pinEnabled = status.pinEnabled;
    _biometricEnabled = status.biometricEnabled;
    _pinLockedInitially = status.isPinLocked;

    if (status.pinEnabled) {
      setState(() => _gate = _GateState.unlock);
      return;
    }
    if (widget.promptSetupOnEnter) {
      setState(() => _gate = _GateState.setupPrompt);
      return;
    }
    setState(() => _gate = _GateState.unlocked);
  }

  void _forceLogout() {
    context.read<AuthBloc>().add(const AuthLogoutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final pinService = sl<PinLockService>();

    final Widget child = switch (_gate) {
      _GateState.checking => const Scaffold(
        key: ValueKey('pin-checking'),
        backgroundColor: Color(0xFFFAFBFD),
        body: SizedBox.shrink(),
      ),
      _GateState.unlock => PinLockPage(
        key: const ValueKey('pin-unlock'),
        mode: PinLockMode.unlock,
        pinService: pinService,
        biometricEnabled: _biometricEnabled,
        pinLockedInitially: _pinLockedInitially,
        onSuccess: () => setState(() {
          _pinLockedInitially = false;
          _gate = _GateState.unlocked;
        }),
        onForgotPin: _forceLogout,
        onSessionExpired: _forceLogout,
      ),
      _GateState.setupPrompt => PinLockPage(
        key: const ValueKey('pin-setup-prompt'),
        mode: PinLockMode.setup,
        pinService: pinService,
        showSkip: true,
        onSkip: () => setState(() => _gate = _GateState.unlocked),
        onSuccess: () => setState(() {
          _pinEnabled = true;
          _gate = _GateState.unlocked;
        }),
        onSessionExpired: _forceLogout,
      ),
      _GateState.unlocked => WarehouseShellPage(
        key: ValueKey('shell-${widget.session.id}'),
        session: widget.session,
      ),
    };
 
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (c, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(anim),
          child: c,
        ),
      ),
      child: child,
    );
  }
}
