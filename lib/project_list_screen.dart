// project_list_screen.dart
import 'package:flutter/material.dart';
import 'dart:io';

import 'lesson_detail_screen.dart';
import 'models.dart';

class ProjectListScreen extends StatefulWidget {
  late final bool isDarkMode;

  ProjectListScreen({required this.isDarkMode});



  @override
  State<ProjectListScreen> createState() => _ProjectListScreenState();
}

class _ProjectListScreenState extends State<ProjectListScreen> {
  // Mühendisler için örnek veri yapısı
  final List<Map<String, dynamic>> _projects = [
    {
      "name": "SmartHome_IoT_Module",
      "type": "C++ / Arduino",
      "status": "In Progress",
      "repo": "github.com/user/smarthome",
      "files": 4,
    },
    {
      "name": "E-Commerce_Backend",
      "type": "Node.js / PostgreSQL",
      "status": "Completed",
      "repo": "gitlab.com/dev/backend-api",
      "files": 12,
    }
  ];

  @override
  Widget build(BuildContext context) {
    // Dinamik Renk Motorundan gelen rengi alıyoruz (Matrix Yeşili)
    final Color accentColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text("TERMINAL: PROJECTS", style: TextStyle(fontFamily: 'monospace', letterSpacing: 2)),
        actions: [
          IconButton(icon: const Icon(Icons.add_box_outlined), onPressed: () => _showAddProjectDialog()),
        ],
      ),
      body: Column(
        children: [
          // Proje İstatistik Paneli
          _buildSystemStats(accentColor),

          Expanded(
            child: ListView.builder(
              itemCount: _projects.length,
              itemBuilder: (context, index) {
                final proj = _projects[index];
                return _buildProjectTile(proj, accentColor);
              },
            ),
          ),
        ],
      ),
    );
  }
  void _showAddProjectDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("INITIALIZE NEW REPO", style: TextStyle(fontFamily: 'monospace')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(decoration: InputDecoration(labelText: "Project Name")),
            TextField(decoration: InputDecoration(labelText: "Repository URL (GitHub/GitLab)")),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
          ElevatedButton(onPressed: () {
            // Burada projeyi listeye ekleme mantığını yazabilirsin
            Navigator.pop(context);
          }, child: const Text("INIT")),
        ],
      ),
    );
  }

  Widget _buildSystemStats(Color accent) {
    return Container(
      margin: const EdgeInsets.all(15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem("TOTAL REPOS", _projects.length.toString(), accent),
          _statItem("ACTIVE SPRINTS", "3", accent),
          _statItem("SYSTEM HEALTH", "%98", accent),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, Color accent) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: accent.withOpacity(0.5), fontSize: 10)),
        Text(value, style: TextStyle(color: accent, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      ],
    );
  }

  Widget _buildProjectTile(Map<String, dynamic> proj, Color accent) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        border: Border(left: BorderSide(color: accent, width: 4)),
      ),
      child: ListTile(
        title: Text(proj['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace')),
        subtitle: Text("${proj['type']} • ${proj['repo']}", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_open, color: accent, size: 20),
            Text("${proj['files']} Docs", style: TextStyle(color: accent, fontSize: 10)),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (c) => LessonDetailScreen(
                lesson: Lesson(name: proj['name'], pdfPaths: []),
                isDarkMode: widget.isDarkMode,
                // EKSİK OLAN PARAMETRE:
                onUpdate: () {
                  setState(() {}); // Sayfa geri geldiğinde listeyi yeniler
                },
              ),
            ),
          );
        },
      ),
    );
  }


}