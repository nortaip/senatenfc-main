import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:senatenfc/screens/HomeScreen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Status bar rengini beyaz yap ve ikonları koyu yap
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.white, // Beyaz arka plan
      statusBarIconBrightness: Brightness.dark, // Koyu ikonlar
      statusBarBrightness: Brightness.light, // iOS için
    ),
  );
  // 🔹 Yalnız portrait mode (dik) üçün
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // app start from here
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomeScreen(),
    );
  }
}
