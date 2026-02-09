import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'main_hub_screen.dart';
import 'onboarding_screen.dart';
import 'models.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR', null);
  runApp(const TodoApp());
}

class TodoApp extends StatefulWidget {
  const TodoApp({super.key});
  @override
  State<TodoApp> createState() => _TodoAppState();
}

class _TodoAppState extends State<TodoApp> {
  bool isDarkMode = true;
  Profession _userProfession = Profession.general;
  bool isFirstLaunch = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  // Hafızadan tema ve meslek verilerini toplu yükleme
  _loadInitialData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isDarkMode = prefs.getBool('isDarkMode') ?? true;
      isFirstLaunch = prefs.getBool('isFirstLaunch') ?? true;
      String? profStr = prefs.getString('userProfession');
      if (profStr != null) {
        _userProfession = Profession.values.firstWhere(
              (e) => e.toString() == profStr,
          orElse: () => Profession.general,
        );
      }
    });
  }

  // Temayı merkezi olarak değiştirme
  _toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isDarkMode = !isDarkMode;
      prefs.setBool('isDarkMode', isDarkMode);
    });
  }

  // MESLEK BAZLI RENK MOTORU
  Color _getAccentColor(Profession prof) {
    switch (prof) {
      case Profession.engineer:
        return const Color(0xFF00FF41); // Matrix Green
      case Profession.doctor:
        return const Color(0xFF00E5FF); // Medical Cyan
      case Profession.artist:
        return const Color(0xFFFFD700); // Gold / Purple Mix
      case Profession.student:
        return Colors.orangeAccent;
      case Profession.freelancer:
        return const Color(0xFFE040FB); // Deep Purple
      default:
        return Colors.blueAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color accentColor = _getAccentColor(_userProfession);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // ValueKey sayesinde meslek veya tema değiştiğinde her yer anında güncellenir
      key: ValueKey("${isDarkMode}_${_userProfession}"),

      theme: ThemeData(
        useMaterial3: true,
        brightness: isDarkMode ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: isDarkMode ? Colors.black : Colors.white,

        // Mesleğe özel ana renk
        primaryColor: accentColor,

        // Butonlar, FAB ve Switch'ler için renk şeması
        colorScheme: ColorScheme.fromSeed(
          seedColor: accentColor,
          brightness: isDarkMode ? Brightness.dark : Brightness.light,
          primary: accentColor,
        ),

        // Yazı ve Form Alanları
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: TextStyle(color: accentColor),
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: accentColor, width: 2),
          ),
          enabledBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: accentColor.withOpacity(0.3)),
          ),
        ),

        // Uygulama genelindeki ikonların rengi
        iconTheme: IconThemeData(color: accentColor),
      ),

      home: isFirstLaunch
          ? OnboardingScreen(isDarkMode: isDarkMode, toggleTheme: _toggleTheme)
          : MainHubScreen(isDarkMode: isDarkMode, toggleTheme: _toggleTheme),
    );
  }
}