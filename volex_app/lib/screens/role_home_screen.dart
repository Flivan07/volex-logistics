import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/format.dart';
import '../models/app_user.dart';
import '../models/shipment.dart';
import '../providers/auth_provider.dart';
import '../services/shipment_repository.dart';
import '../widgets/volex_logo.dart';
import 'admin_drivers_screen.dart';
import 'admin_reviews_screen.dart';
import 'admin_vehicles_screen.dart';
import 'book_shipment_screen.dart';
import 'driver_jobs_screen.dart';
import 'driver_profile_screen.dart';
import 'payments_screen.dart';
import 'shipment_list_screen.dart';

/// Landing screen after login. Shows a different workspace per role.
class RoleHomeScreen extends StatelessWidget {
  const RoleHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final tiles = _tilesFor(context, user);

    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar: AppBar(
        toolbarHeight: 64,
        // The VOLEX wordmark on every role's dashboard.
        title: const VolexWordmark(height: 30),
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
                colors: [VolexColors.brand, Color(0xFF2A0D10)],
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
                    color: VolexColors.accent,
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
          if (user.role != UserRole.driver) ...[
            const SizedBox(height: 12),
            _StatsRow(user: user),
          ],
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
          _Tile(Icons.payments_outlined, 'Payments',
              'Pay and download receipts',
              () => open(PaymentsScreen(customerId: user.id))),
        ],
      UserRole.driver => [
          _Tile(Icons.assignment_outlined, 'Job board',
              'Accept new shipments', () => open(const DriverJobsScreen())),
          _Tile(Icons.flag_outlined, 'Update job status',
              'Picked up, in transit, delivered',
              () => open(const DriverJobsScreen(initialTab: 1))),
          _Tile(Icons.badge_outlined, 'Profile & vehicle',
              'Go online, assigned vehicle, ratings',
              () => open(const DriverProfileScreen())),
        ],
      UserRole.admin => [
          _Tile(Icons.inventory_2_outlined, 'All shipments',
              'Monitor every booking and driver',
              () => open(const ShipmentListScreen(
                    title: 'All shipments',
                    showCustomer: true,
                  ))),
          _Tile(Icons.local_shipping_outlined, 'Vehicles',
              'Register and manage the fleet',
              () => open(const AdminVehiclesScreen())),
          _Tile(Icons.groups_outlined, 'Drivers',
              'Approve drivers, map vehicles',
              () => open(const AdminDriversScreen())),
          _Tile(Icons.reviews_outlined, 'Reviews & feedback',
              'Ratings and comments from customers',
              () => open(const AdminReviewsScreen())),
        ],
    };
  }
}

/// Quick numbers: the customer's own shipments, or the whole business for
/// the admin dashboard.
class _StatsRow extends StatefulWidget {
  const _StatsRow({required this.user});
  final AppUser user;

  @override
  State<_StatsRow> createState() => _StatsRowState();
}

class _StatsRowState extends State<_StatsRow> {
  late final Stream<List<Shipment>> _stream;

  @override
  void initState() {
    super.initState();
    final repo = context.read<ShipmentRepository>();
    _stream = widget.user.role == UserRole.admin
        ? repo.watch()
        : repo.watch(customerId: widget.user.id);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Shipment>>(
      stream: _stream,
      builder: (context, snap) {
        final list = snap.data ?? const <Shipment>[];
        final active = list.where((s) => s.status.isActive).length;
        final pending =
            list.where((s) => s.status == ShipmentStatus.pending).length;
        final delivered =
            list.where((s) => s.status == ShipmentStatus.delivered).length;
        final revenue =
            list.fold<double>(0, (sum, s) => sum + (s.amountPaid ?? 0));
        final isAdmin = widget.user.role == UserRole.admin;

        final cells = isAdmin
            ? [
                ('${list.length}', 'Shipments'),
                ('$active', 'Active'),
                ('$pending', 'Unassigned'),
                (formatOmr(revenue).replaceFirst('OMR ', ''), 'Revenue OMR'),
              ]
            : [
                ('$active', 'Active'),
                ('$pending', 'Pending'),
                ('$delivered', 'Delivered'),
              ];

        return Row(
          children: [
            for (var i = 0; i < cells.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        cells[i].$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: VolexColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        cells[i].$2,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: VolexColors.mute,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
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
              color: VolexColors.accentSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(tile.icon, color: VolexColors.accent),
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
