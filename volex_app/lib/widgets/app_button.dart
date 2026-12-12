import 'package:flutter/material.dart';

import '../core/theme.dart';

enum AppButtonStyle { primary, accent, outline, outlineLight }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.style = AppButtonStyle.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final AppButtonStyle style;

  @override
  Widget build(BuildContext context) {
    // Keep the button enabled-looking while loading, but ignore taps.
    final VoidCallback? handler = loading ? () {} : onPressed;

    switch (style) {
      case AppButtonStyle.outline:
        return OutlinedButton(
          onPressed: handler,
          child: _content(VolexColors.brand),
        );
      case AppButtonStyle.outlineLight:
        return OutlinedButton(
          onPressed: handler,
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Colors.white, width: 1.5),
          ),
          child: _content(Colors.white),
        );
      case AppButtonStyle.accent:
        return FilledButton(
          onPressed: handler,
          style: FilledButton.styleFrom(backgroundColor: VolexColors.accent),
          child: _content(Colors.white),
        );
      case AppButtonStyle.primary:
        return FilledButton(
          onPressed: handler,
          child: _content(Colors.white),
        );
    }
  }

  Widget _content(Color color) {
    if (!loading) return Text(label);
    return SizedBox(
      width: 22,
      height: 22,
      child: CircularProgressIndicator(strokeWidth: 2.4, color: color),
    );
  }
}
