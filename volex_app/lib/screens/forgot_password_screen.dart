import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/validators.dart';
import '../providers/auth_provider.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/message_banner.dart';

/// Reached from "Forgot password?" on the login screen.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  String? _error;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _sent = false;
    });

    final error =
        await context.read<AuthProvider>().sendPasswordReset(_email.text);
    if (!mounted) return;
    setState(() {
      _error = error;
      _sent = error == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Forgot your password?',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: VolexColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  "Enter your email and we'll send you a link to reset it.",
                  style: TextStyle(
                    fontSize: 14,
                    color: VolexColors.mute,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                if (_error != null) ...[
                  MessageBanner(message: _error!, kind: BannerKind.error),
                  const SizedBox(height: 16),
                ],
                if (_sent) ...[
                  const MessageBanner(
                    kind: BannerKind.success,
                    message:
                        'If an account exists for that email, a reset link is on its way.',
                  ),
                  const SizedBox(height: 16),
                ],
                AppTextField(
                  label: 'Email',
                  hint: 'you@example.com',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.email],
                  onSubmitted: _submit,
                  validator: Validators.email,
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: _sent ? 'Send again' : 'Send reset link',
                  loading: auth.busy,
                  onPressed: _submit,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Back to log in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
