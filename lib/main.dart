import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'models/app_user.dart';
import 'providers/auth_provider.dart';
import 'providers/booking_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/classroom_provider.dart';
import 'providers/shell_nav_controller.dart';
import 'providers/study_provider.dart';
import 'routing/app_routes.dart';
import 'routing/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/cloudinary_service.dart';
import 'services/firestore_service.dart';
import 'services/seed_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
  } catch (e) {
    runApp(FirebaseErrorScreen(error: e.toString()));
    return;
  }

  if (const bool.fromEnvironment('ENABLE_TUTORTAP_SEED', defaultValue: false)) {
    await SeedService().seedAll();
  }

  final AuthProvider authProvider = AuthProvider(AuthService());
  authProvider.initialize();

  final FirestoreService firestoreService = FirestoreService();
  final CloudinaryService cloudinaryService = CloudinaryService();
  final CatalogProvider catalogProvider = CatalogProvider(firestoreService);
  final BookingProvider bookingProvider = BookingProvider(firestoreService);
  final ClassroomProvider classroomProvider = ClassroomProvider(
    firestoreService,
    cloudinaryService,
  );
  final StudyProvider studyProvider = StudyProvider(firestoreService);
  final ChatProvider chatProvider = ChatProvider(firestoreService);
  final ShellNavController shellNavController = ShellNavController();

  AppUser? previousUser = authProvider.currentUser;
  authProvider.addListener(() {
    final AppUser? currentUser = authProvider.currentUser;
    if (previousUser != null && currentUser == null) {
      bookingProvider.stopWatching();
      chatProvider.stopWatching();
      classroomProvider.stopWatching();
      studyProvider.stopWatching();
    }
    previousUser = currentUser;
  });

  runApp(
    TutorTapApp(
      authProvider: authProvider,
      firestoreService: firestoreService,
      catalogProvider: catalogProvider,
      bookingProvider: bookingProvider,
      classroomProvider: classroomProvider,
      studyProvider: studyProvider,
      chatProvider: chatProvider,
      shellNavController: shellNavController,
    ),
  );
}

class TutorTapApp extends StatelessWidget {
  const TutorTapApp({
    super.key,
    required this.authProvider,
    required this.firestoreService,
    required this.catalogProvider,
    required this.bookingProvider,
    required this.classroomProvider,
    required this.studyProvider,
    required this.chatProvider,
    required this.shellNavController,
  });

  final AuthProvider authProvider;
  final FirestoreService firestoreService;
  final CatalogProvider catalogProvider;
  final BookingProvider bookingProvider;
  final ClassroomProvider classroomProvider;
  final StudyProvider studyProvider;
  final ChatProvider chatProvider;
  final ShellNavController shellNavController;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        Provider<FirestoreService>.value(value: firestoreService),
        ChangeNotifierProvider<CatalogProvider>.value(value: catalogProvider),
        ChangeNotifierProvider<BookingProvider>.value(value: bookingProvider),
        ChangeNotifierProvider<ClassroomProvider>.value(
          value: classroomProvider,
        ),
        ChangeNotifierProvider<StudyProvider>.value(value: studyProvider),
        ChangeNotifierProvider<ChatProvider>.value(value: chatProvider),
        ChangeNotifierProvider<ShellNavController>.value(
          value: shellNavController,
        ),
      ],
      child: MaterialApp(
        title: 'TutorTap',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routes: AppRoutes.routes,
        home: const AuthGate(),
      ),
    );
  }
}

class FirebaseErrorScreen extends StatelessWidget {
  const FirebaseErrorScreen({super.key, required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: AppColors.page,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppColors.danger,
                  size: 64,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Firebase Initialization Failed',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Error: $error',
                  style: const TextStyle(fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Please check your google-services.json configuration and try again.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
