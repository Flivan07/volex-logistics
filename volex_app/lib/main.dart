import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// After running `flutterfire configure`, uncomment the next line and the
// `options:` argument below.
// import 'firebase_options.dart';

import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'screens/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/firestore_shipment_repository.dart';
import 'services/mock_auth_service.dart';
import 'services/mock_shipment_repository.dart';
import 'services/shipment_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthService authService;
  ShipmentRepository shipmentRepository;
  try {
    await Firebase.initializeApp(
      // options: DefaultFirebaseOptions.currentPlatform,
    );
    authService = FirebaseAuthService();
    shipmentRepository = FirestoreShipmentRepository();
  } catch (e) {
    // Firebase isn't configured yet -> fall back to offline demo accounts.
    debugPrint('Firebase unavailable, using demo auth: $e');
    authService = MockAuthService();
    shipmentRepository = MockShipmentRepository();
  }

  runApp(VolexApp(
    authService: authService,
    shipmentRepository: shipmentRepository,
  ));
}

class VolexApp extends StatelessWidget {
  const VolexApp({
    super.key,
    required this.authService,
    required this.shipmentRepository,
  });

  final AuthService authService;
  final ShipmentRepository shipmentRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService)..init(),
        ),
        Provider<ShipmentRepository>.value(value: shipmentRepository),
      ],
      child: MaterialApp(
        title: 'Volex',
        debugShowCheckedModeBanner: false,
        theme: buildVolexTheme(),
        home: const AuthGate(),
      ),
    );
  }
}
