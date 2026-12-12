import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/app_user.dart';

/// "I am a  [Customer] [Driver]" selector from the sign-up wireframe.
/// Admin accounts are never self-registered.
class RoleSelector extends StatelessWidget {
  const RoleSelector({super.key, required this.value, required this.onChanged});

  final UserRole value;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'I am a',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: VolexColors.mute,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _Option(
                icon: Icons.inventory_2_outlined,
                label: 'Customer',
                selected: value == UserRole.customer,
                onTap: () => onChanged(UserRole.customer),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Option(
                icon: Icons.local_shipping_outlined,
                label: 'Driver',
                selected: value == UserRole.driver,
                onTap: () => onChanged(UserRole.driver),
              ),
            ),
          ],
        ),
        if (value == UserRole.driver) ...[
          const SizedBox(height: 8),
          const Text(
            'Driver accounts must be approved by an admin before going online.',
            style: TextStyle(fontSize: 11, color: VolexColors.hint),
          ),
        ],
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? VolexColors.brand : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? VolexColors.brand : VolexColors.line,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? VolexColors.accent : VolexColors.mute,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : VolexColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
