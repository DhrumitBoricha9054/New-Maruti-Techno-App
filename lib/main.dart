import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/login_page.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/splash_page.dart';
import 'package:flutter_application_1/features/shell/presentation/pages/warehouse_shell_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();
  runApp(const WarehouseApp());
}

class WarehouseApp extends StatelessWidget {
  const WarehouseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sl<AuthBloc>()..add(const AuthSplashStarted()),
      child: MaterialApp(
        title: 'Oakland Hub Warehouse',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        scrollBehavior: const BouncingScrollBehavior(),
        home: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final Widget screen = switch (state.status) {
              AuthStatus.initial || AuthStatus.checking => const SplashPage(
                  key: ValueKey('splash'),
                ),
              AuthStatus.authenticated when state.session != null =>
                WarehouseShellPage(
                  key: ValueKey('shell-${state.session!.id}'),
                  session: state.session!,
                ),
              _ => const LoginPage(key: ValueKey('login')),
            };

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
