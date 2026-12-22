import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const KazeFireApp());
}

class KazeFireApp extends StatelessWidget {
  const KazeFireApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KAZE FIRE — Wandel Inc',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF070910),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF3B5C),
          secondary: Color(0xFFFFD166),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
