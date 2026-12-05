import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/validators.dart';
import '../providers/auth_provider.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/message_banner.dart';
import '../widgets/volex_logo.dart';
import 'forgot_password_screen.dart';
import 'signup_screen.dart';

/// Wireframe 1.2 – log in.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    final error = await context.read<AuthProvider>().signIn(
          email: _email.text,
          password: _password.text,
        );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else {
      // AuthGate swaps to the role home; drop the pushed auth routes.
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Log in')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: VolexLogo(size: 44, showWordmark: false),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Welcome back',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: VolexColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Log in to continue.',
                  style: TextStyle(fontSize: 14, color: VolexColors.mute),
                ),
                const SizedBox(height: 20),
                if (_error != null) ...[
                  MessageBanner(message: _error!, kind: BannerKind.error),
                  const SizedBox(height: 16),
                ],
                AppTextField(
                  label: 'Email',
                  hint: 'you@example.com',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Password',
                  hint: '••••••••',
                  controller: _password,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: _submit,
                  validator: (v) => Validators.required(v, 'Password'),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ForgotPasswordScreen(),
                      ),
                    ),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 4),
                AppButton(
                  label: 'Log in',
                  loading: auth.busy,
                  onPressed: _submit,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'New here?',
                      style: TextStyle(fontSize: 13, color: VolexColors.mute),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => const SignupScreen(),
                        ),
                      ),
                      child: const Text('Create account'),
                    ),
                  ],
                ),
                if (auth.isDemo) ...[
                  const SizedBox(height: 8),
                  const MessageBanner(
                    kind: BannerKind.info,
                    message: 'Demo accounts\n'
                        'admin@volex.com · Admin@123\n'
                        'customer@volex.com · Customer@123\n'
                        'driver@volex.com · Driver@123',
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
