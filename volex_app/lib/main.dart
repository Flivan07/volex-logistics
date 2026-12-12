import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// After running `flutterfire configure`, uncomment the next line and the
// `options:` argument below.
// import 'firebase_options.dart';

import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'screens/intro_screen.dart';
import 'services/auth_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/fleet_repository.dart';
import 'services/firestore_fleet_repository.dart';
import 'services/firestore_shipment_repository.dart';
import 'services/mock_auth_service.dart';
import 'services/mock_fleet_repository.dart';
import 'services/mock_shipment_repository.dart';
import 'services/shipment_repository.dart';
import 'widgets/page_loader.dart';

/// Set to true after running `flutterfire configure` (see README).
/// While false the app always runs in demo mode with in-memory data, which
/// is what you want for showing the app to someone.
const bool kFirebaseConfigured = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthService authService;
  ShipmentRepository shipmentRepository;
  FleetRepository fleetRepository;
  try {
    // Without a config, Firebase on the web never finishes loading (blank
    // white page), so only try it once it has been configured.
    if (!kFirebaseConfigured) {
      throw StateError('Firebase not configured');
    }
    await Firebase.initializeApp(
      // options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 8));
    authService = FirebaseAuthService();
    shipmentRepository = FirestoreShipmentRepository();
    fleetRepository = FirestoreFleetRepository();
  } catch (e) {
    // Firebase isn't configured yet -> fall back to offline demo accounts.
    debugPrint('Firebase unavailable, using demo auth: $e');
    final fleet = MockFleetRepository();
    fleetRepository = fleet;
    authService = MockAuthService(onDriverSignup: fleet.registerDriver);
    shipmentRepository = MockShipmentRepository();
  }

  runApp(VolexApp(
    authService: authService,
    shipmentRepository: shipmentRepository,
    fleetRepository: fleetRepository,
  ));
}

class VolexApp extends StatelessWidget {
  const VolexApp({
    super.key,
    required this.authService,
    required this.shipmentRepository,
    required this.fleetRepository,
  });

  final AuthService authService;
  final ShipmentRepository shipmentRepository;
  final FleetRepository fleetRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService)..init(),
        ),
        Provider<ShipmentRepository>.value(value: shipmentRepository),
        Provider<FleetRepository>.value(value: fleetRepository),
      ],
      child: MaterialApp(
        title: 'Volex',
        debugShowCheckedModeBanner: false,
        theme: buildVolexTheme(),
        // In a wide browser window, show the app inside a phone frame.
        // Every page change shows a half-second loader (white, small truck).
        navigatorObservers: [PageLoaderObserver()],
        builder: (context, child) {
          final app = PageLoaderOverlay(child: child!);
          return kIsWeb ? _PhoneFrame(child: app) : app;
        },
        home: const IntroGate(),
      ),
    );
  }
}

/// Web only: on screens wider than a phone, draws the app in a phone-sized
/// frame in the middle, so the demo looks the way it does on a phone.
class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width < 600) return child;
    final h = (mq.size.height - 32).clamp(480.0, 860.0);
    const w = 400.0;
    return ColoredBox(
      color: const Color(0xFF0B0C0F),
      child: Center(
        child: Container(
          width: w + 16,
          height: h + 16,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF26282E),
            borderRadius: BorderRadius.circular(40),
            boxShadow: const [
              BoxShadow(color: Color(0x66E11D2A), blurRadius: 60),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: MediaQuery(
              data: mq.copyWith(
                size: Size(w, h),
                padding: EdgeInsets.zero,
                viewPadding: EdgeInsets.zero,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
