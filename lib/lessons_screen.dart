// --- DERSLER ANA LİSTE EKRANI ---
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'lesson_detail_screen.dart';
import 'models.dart';

class LessonsScreen extends StatefulWidget {
  final bool isDarkMode;
  const LessonsScreen({super.key, required this.isDarkMode});

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  List<Lesson> _lessons = [];

  @override
  void initState() {
    super.initState();
    _loadLessons();
  }

  // Hafızadan Dersleri Yükle
  Future<void> _loadLessons() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('saved_lessons');
    if (data != null) {
      setState(() {
        _lessons = (json.decode(data) as List).map((l) => Lesson.fromJson(l)).toList();
      });
    }
  }

  // Hafızaya Dersleri Kaydet
  Future<void> _saveLessons() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_lessons', json.encode(_lessons.map((l) => l.toJson()).toList()));
  }

  void _addNewLesson(String name) {
    if (name.isEmpty) return;
    setState(() {
      _lessons.add(Lesson(name: name, pdfPaths: []));
      _saveLessons();
    });
  }

  @override
  Widget build(BuildContext context) {
    Color mainColor = widget.isDarkMode ? Colors.white : Colors.black;
    return Scaffold(
      backgroundColor: widget.isDarkMode ? Colors.black : Colors.white,
      appBar: AppBar(title: Text("Derslerim", style: TextStyle(color: mainColor)), backgroundColor: Colors.transparent, elevation: 0, iconTheme: IconThemeData(color: mainColor)),
      body: GridView.builder(
        padding: const EdgeInsets.all(20),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 15, mainAxisSpacing: 15),
        itemCount: _lessons.length,
        itemBuilder: (context, index) => _buildLessonCard(_lessons[index], mainColor),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: mainColor,
        child: Icon(Icons.add, color: widget.isDarkMode ? Colors.black : Colors.white),
        onPressed: () => _showAddLessonDialog(),
      ),
    );
  }

  // Ders Ekleme Penceresi
  void _showAddLessonDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Yeni Ders Ekle"),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: "Ders Adı (Örn: Matematik)")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("İptal")),
          ElevatedButton(onPressed: () { _addNewLesson(ctrl.text); Navigator.pop(context); }, child: const Text("Ekle")),
        ],
      ),
    );
  }

  Widget _buildLessonCard(Lesson lesson, Color main) {
    return GestureDetector(
      onLongPress: () { /* Silme özelliği buraya eklenebilir */ },
      onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (c) => LessonDetailScreen(lesson: lesson, isDarkMode: widget.isDarkMode, onUpdate: _saveLessons))),
      child: Container(
        decoration: BoxDecoration(color: main.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: main.withOpacity(0.2))),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.folder, size: 50, color: main),
          const SizedBox(height: 10),
          Text(lesson.name, style: TextStyle(color: main, fontWeight: FontWeight.bold)),
          Text("${lesson.pdfPaths.length} PDF", style: TextStyle(color: main.withOpacity(0.5), fontSize: 12)),
        ]),
      ),
    );
  }
}
