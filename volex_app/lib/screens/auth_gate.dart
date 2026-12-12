import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/page_loader.dart';
import '../widgets/volex_logo.dart';
import 'login_screen.dart';
import 'role_home_screen.dart';

/// Decides what to show: the logo while restoring a session, the role
/// dashboard when signed in, otherwise the login page.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthStatus? _shown; // what is on screen; lags behind while the loader fades in
  Timer? _swap;

  @override
  void dispose() {
    _swap?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthProvider, AuthStatus>((a) => a.status);

    if (_shown == null || _shown == AuthStatus.loading) {
      _shown = status;
    } else if (status != _shown && _swap == null) {
      // Logging in or out is a page change too: fade to the loader first,
      // swap the page underneath once it is white, then fade out.
      PageLoader.show();
      _swap = Timer(PageLoader.fadeIn, () {
        if (!mounted) return;
        setState(() {
          _swap = null;
          _shown = context.read<AuthProvider>().status;
        });
      });
    }

    switch (_shown!) {
      case AuthStatus.loading:
        return const Scaffold(
          backgroundColor: Colors.white,
          body: Center(child: VolexWordmark(height: 56)),
        );
      case AuthStatus.authenticated:
        return const RoleHomeScreen();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
    }
  }
}
