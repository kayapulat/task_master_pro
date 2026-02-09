import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:todolist/project_list_screen.dart';
import 'onboarding_screen.dart';
import 'todo_calendar_screen.dart';
import 'lessons_screen.dart';
import 'models.dart';

class MainHubScreen extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback toggleTheme;

  const MainHubScreen({super.key, required this.isDarkMode, required this.toggleTheme});

  @override
  State<MainHubScreen> createState() => _MainHubScreenState();
}

class _MainHubScreenState extends State<MainHubScreen> {
  Profession _userProfession = Profession.general;

  @override
  void initState() {
    super.initState();
    _loadUserProfession();
  }
  // Bu fonksiyonu _MainHubScreenState içine ekle
  Future<void> _resetProfile() async {
    final prefs = await SharedPreferences.getInstance();
    // İlk açılış kilidini ve mesleği siliyoruz
    await prefs.remove('isFirstLaunch');
    await prefs.remove('userProfession');

    if (!mounted) return;
    // Uygulamayı en başa (Onboarding) gönderiyoruz
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (c) => OnboardingScreen(
          isDarkMode: widget.isDarkMode,
          toggleTheme: widget.toggleTheme
      )),
          (route) => false, // Geri dönmeyi engellemek için tüm sayfaları temizle
    );
  }
  // Hafızadan mesleği oku
  Future<void> _loadUserProfession() async {
    final prefs = await SharedPreferences.getInstance();
    String? profStr = prefs.getString('userProfession');
    if (profStr != null) {
      setState(() {
        _userProfession = Profession.values.firstWhere((e) => e.toString() == profStr);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Color mainColor = widget.isDarkMode ? Colors.white : Colors.black;
    Color bgColor = widget.isDarkMode ? Colors.black : Colors.white;

    // Mesleğe göre içerik listesini al
    final hubItems = _getHubContent(_userProfession);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 40),
            Text(hubItems['welcome_text']!,
                style: TextStyle(color: mainColor, fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 3)),
            const SizedBox(height: 5),
            Text(hubItems['sub_text']!,
                style: TextStyle(color: mainColor.withOpacity(0.5), fontSize: 14)),

            const Spacer(),

            // Dinamik Butonlar
            ...List.generate(hubItems['buttons'].length, (index) {
              var btn = hubItems['buttons'][index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: _buildHubButton(
                    context,
                    btn['title'],
                    btn['icon'],
                    btn['onTap'],
                    mainColor,
                    bgColor
                ),
              );
            }),
            IconButton(
                onPressed: _resetProfile,
                tooltip:"Mesleği Değiştir",
                icon: Icon(Icons.person_search_rounded,color: mainColor,size: 28,),
            ),
            const Spacer(),
            const SizedBox(width:30 ,),
            IconButton(
              icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode, color: mainColor),
              onPressed: () {
                widget.toggleTheme();
                setState(() {});
              },
            ),
            const SizedBox(height: 20),
          ],

        ),

      ),
    );
  }

  // --- MESLEK ODAKLI İÇERİK MOTORU ---
  Map<String, dynamic> _getHubContent(Profession prof) {
    switch (prof) {
      case Profession.student:
        return {
          'welcome_text': 'İYİ DERSLER',
          'sub_text': 'Bugün ne öğrenmek istersin?',
          'buttons': [
            {'title': 'DERSLERİM', 'icon': Icons.menu_book_rounded, 'onTap': () => _nav(const LessonsScreen(isDarkMode: true))},
            {'title': 'GÖREVLERİM', 'icon': Icons.checklist_rtl, 'onTap': () => _nav(TodoCalendarScreen(isDarkMode: widget.isDarkMode, toggleTheme: widget.toggleTheme))},
          ]
        };
      case Profession.engineer:
        return {
          'welcome_text': 'SYSTEM READY',
          'sub_text': 'Checking for active deployments...',
          'buttons': [
            {
              'title': 'PROJECT REPOS',
              'icon': Icons.terminal,
              'onTap': () => _nav(ProjectListScreen(isDarkMode: widget.isDarkMode)), // Yeni yaptığımız sayfa!
            },
            {
              'title': 'SPRINT BACKLOG',
              'icon': Icons.data_exploration_outlined,
              'onTap': () =>
                  _nav(TodoCalendarScreen(
                    isDarkMode: widget.isDarkMode,
                    toggleTheme: widget.toggleTheme,
                    // userProfession: _userProfession // Eğer parametre alıyorsa bunu da ekle
                  )),
            },
          ]
        };
      case Profession.doctor:
        return {
          'welcome_text': 'KOLAY GELSİN',
          'sub_text': 'Hasta ve Makale Yönetimi',
          'buttons': [
            {'title': 'LİTERATÜR', 'icon': Icons.local_library, 'onTap': () => _nav(const LessonsScreen(isDarkMode: true))},
            {'title': 'RANDEVULAR', 'icon': Icons.event_note, 'onTap': () => _nav(TodoCalendarScreen(isDarkMode: widget.isDarkMode, toggleTheme: widget.toggleTheme))},
          ]
        };
      default:
        return {
          'welcome_text': 'HOŞ GELDİN',
          'sub_text': 'Günlük planın seni bekliyor',
          'buttons': [
            {'title': 'DOSYALARIM', 'icon': Icons.folder, 'onTap': () => _nav(const LessonsScreen(isDarkMode: true))},
            {'title': 'PLANLAYICI', 'icon': Icons.calendar_today, 'onTap': () => _nav(TodoCalendarScreen(isDarkMode: widget.isDarkMode, toggleTheme: widget.toggleTheme))},
          ]
        };
    }
  }

  // Eski _nav fonksiyonunu bununla değiştir:
  void _nav(Widget page) {
    Navigator.push(
        context,
        MaterialPageRoute(builder: (c) => page)
    ).then((_) => setState(() {})); // Geri dönüldüğünde sayfayı yeniler
  }

  Widget _buildHubButton(BuildContext context, String title, IconData icon, VoidCallback onTap, Color main, Color bg) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            color: main.withOpacity(0.9),
            borderRadius: BorderRadius.circular(25),
            boxShadow: [BoxShadow(color: main.withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 8))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: bg, size: 35),
              const SizedBox(width: 20),
              Text(title, style: TextStyle(color: bg, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 2)),
            ],
          ),
        ),
      ),
    );
  }
}