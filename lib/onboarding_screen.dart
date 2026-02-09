import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main_hub_screen.dart';
import 'models.dart';

class OnboardingScreen extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback toggleTheme;

  const OnboardingScreen({super.key, required this.isDarkMode, required this.toggleTheme});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  Profession? selectedProfession;

  Future<void> _saveProfessionAndStart(Profession prof) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userProfession', prof.toString());
    await prefs.setBool('isFirstLaunch', false);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (c) => MainHubScreen(
          isDarkMode: widget.isDarkMode,
          toggleTheme: widget.toggleTheme,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Color mainColor = widget.isDarkMode ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: widget.isDarkMode ? Colors.black : Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 50),
              Text("Sizi Tanıyalım",
                  style: TextStyle(color: mainColor, fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text("Size en uygun deneyimi hazırlayabilmemiz için mesleğinizi seçin.",
                  style: TextStyle(color: mainColor.withOpacity(0.6), fontSize: 16)),
              const SizedBox(height: 40),
              Expanded(
                child: ListView(
                  children: [
                    _buildProfessionCard("Öğrenci", Icons.school, Profession.student, mainColor),
                    _buildProfessionCard("Mühendis / Yazılımcı", Icons.code, Profession.engineer, mainColor),
                    _buildProfessionCard("Sağlık Çalışanı", Icons.medical_services, Profession.doctor, mainColor),
                    _buildProfessionCard("Freelancer", Icons.laptop_mac, Profession.freelancer, mainColor),
                    _buildProfessionCard("Tasarımcı / Sanatçı", Icons.palette, Profession.artist, mainColor),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfessionCard(String title, IconData icon, Profession prof, Color main) {
    return GestureDetector(
      onTap: () => _saveProfessionAndStart(prof),
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: main.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: main.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Icon(icon, color: main, size: 30),
            const SizedBox(width: 20),
            Text(title, style: TextStyle(color: main, fontSize: 18, fontWeight: FontWeight.w600)),
            const Spacer(),
            Icon(Icons.arrow_forward_ios, color: main.withOpacity(0.3), size: 18),
          ],
        ),
      ),
    );
  }
}