import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../widgets/volex_logo.dart';
import 'book_shipment_screen.dart';
import 'driver_jobs_screen.dart';
import 'shipment_list_screen.dart';

/// Landing screen after login. Shows a different workspace per role; the
/// tiles are placeholders for the features built in the next steps.
class RoleHomeScreen extends StatelessWidget {
  const RoleHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final tiles = _tilesFor(context, user);

    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar: AppBar(
        title: const Row(
          children: [
            VolexLogo(size: 28, showWordmark: false),
            SizedBox(width: 10),
            Text('Volex'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => context.read<AuthProvider>().signOut(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [VolexColors.navy, VolexColors.navyDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: VolexColors.orange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    user.role.label.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Hello, ${user.firstName}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Your workspace',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: VolexColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          for (final t in tiles)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _FeatureTile(tile: t),
            ),
        ],
      ),
    );
  }

  List<_Tile> _tilesFor(BuildContext context, AppUser user) {
    void open(Widget screen) => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => screen),
        );

    return switch (user.role) {
      UserRole.customer => [
          _Tile(Icons.add_location_alt_outlined, 'Book a shipment',
              'Pickup, drop-off, cargo, vehicle and fare',
              () => open(const BookShipmentScreen())),
          _Tile(Icons.my_location_rounded, 'Track shipments',
              'Follow your active deliveries',
              () => open(ShipmentListScreen(
                    title: 'Track shipments',
                    customerId: user.id,
                    initialFilter: ShipmentFilter.active,
                  ))),
          _Tile(Icons.history_rounded, 'Shipment history',
              'Past and current deliveries with filters',
              () => open(ShipmentListScreen(
                    title: 'Shipment history',
                    customerId: user.id,
                  ))),
          const _Tile(Icons.payments_outlined, 'Payments',
              'Pay and download receipts'),
        ],
      UserRole.driver => [
          _Tile(Icons.assignment_outlined, 'Job board',
              'Accept new shipments', () => open(const DriverJobsScreen())),
          _Tile(Icons.flag_outlined, 'Update job status',
              'Picked up, in transit, delivered',
              () => open(const DriverJobsScreen(initialTab: 1))),
          const _Tile(Icons.badge_outlined, 'Profile & vehicle',
              'License and assigned vehicle'),
        ],
      UserRole.admin => [
          _Tile(Icons.inventory_2_outlined, 'All shipments',
              'Monitor every booking and driver',
              () => open(const ShipmentListScreen(
                    title: 'All shipments',
                    showCustomer: true,
                  ))),
          const _Tile(Icons.local_shipping_outlined, 'Vehicles',
              'Register and manage the fleet'),
          const _Tile(Icons.groups_outlined, 'Drivers',
              'Approve drivers, map vehicles'),
        ],
    };
  }
}

class _Tile {
  const _Tile(this.icon, this.title, this.subtitle, [this.onTap]);
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.tile});

  final _Tile tile;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: tile.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: VolexColors.orangeSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(tile.icon, color: VolexColors.orange),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tile.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: VolexColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tile.subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: VolexColors.mute,
                  ),
                ),
              ],
            ),
          ),
          if (tile.onTap == null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: VolexColors.soft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Soon',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: VolexColors.mute,
                ),
              ),
            )
          else
            const Icon(Icons.chevron_right_rounded, color: VolexColors.hint),
        ],
      ),
    ),
      ),
    );
  }
}
