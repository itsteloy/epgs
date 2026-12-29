import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/front_page.dart';
import 'services/epgs_repository.dart';
import 'services/firestore_services.dart';
import 'services/in_memory_epgs_repository.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  EpgsRepository repository;
  String? firebaseError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    repository = FirestoreEpgsRepository();
  } catch (e) {
    // e.g. FlutterFire not configured for this platform yet.
    firebaseError = e.toString();
    repository = InMemoryEpgsRepository();
  }

  runApp(MyApp(repository: repository, firebaseError: firebaseError));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.repository, this.firebaseError});

  /// Production passes the Firestore repository; tests pass an in-memory
  /// one. Null + [firebaseError] shows the setup-error screen.
  final EpgsRepository? repository;
  final String? firebaseError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Employee Performance Grading System',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: firebaseError != null
          ? _FirebaseSetupErrorScreen(message: firebaseError!)
          : FrontPage(repository: repository ?? InMemoryEpgsRepository()),
    );
  }
}

class _FirebaseSetupErrorScreen extends StatelessWidget {
  const _FirebaseSetupErrorScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 56,
                color: AppColors.blue,
              ),
              const SizedBox(height: 16),
              const Text(
                'Firebase is not configured yet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Run `flutterfire configure` for this platform, then restart the app.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.mutedText,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              SelectableText(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.faintText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
