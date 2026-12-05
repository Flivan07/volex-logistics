import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/volex_logo.dart';
import 'role_home_screen.dart';
import 'welcome_screen.dart';

/// Decides what to show: splash while restoring a session, role home when
/// signed in, otherwise the welcome screen.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthProvider, AuthStatus>((a) => a.status);

    switch (status) {
      case AuthStatus.loading:
        return const Scaffold(
          backgroundColor: VolexColors.navy,
          body: Center(child: VolexLogo(size: 88, onDark: true)),
        );
      case AuthStatus.authenticated:
        return const RoleHomeScreen();
      case AuthStatus.unauthenticated:
        return const WelcomeScreen();
    }
  }
}
