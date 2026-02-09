import 'package:flutter/material.dart';
import 'package:todolist/pdf_reader_page.dart';
import 'package:file_picker/file_picker.dart';
import 'models.dart';

class LessonDetailScreen extends StatefulWidget {
  final Lesson lesson;
  final bool isDarkMode;
  final VoidCallback onUpdate;
  const LessonDetailScreen({super.key, required this.lesson, required this.isDarkMode, required this.onUpdate});

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  @override
  Widget build(BuildContext context) {
    Color mainColor = widget.isDarkMode ? Colors.white60 : Colors.black;
    return Scaffold(
      backgroundColor: widget.isDarkMode ? Colors.black : Colors.white,
      appBar: AppBar(title: Text(widget.lesson.name, style: TextStyle(color: mainColor)), backgroundColor: Colors.transparent, iconTheme: IconThemeData(color: mainColor)),
      body: widget.lesson.pdfPaths.isEmpty
          ? Center(child: Text("Henüz PDF eklenmemiş.", style: TextStyle(color: mainColor.withOpacity(0.5))))
          : ListView.builder(
        itemCount: widget.lesson.pdfPaths.length,
        itemBuilder: (context, index) {
          String path = widget.lesson.pdfPaths[index];
          String fileName = path.split('/').last; // Dosya adını yoldan ayıkla
          return ListTile(
            leading: Icon(Icons.picture_as_pdf, color: Colors.redAccent),
            title: Text(fileName, style: TextStyle(color: mainColor)),
            onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (c) => PDFReaderPage(path: path, title: fileName,isDarkMode: widget.isDarkMode,))),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.grey),
              onPressed: () { setState(() => widget.lesson.pdfPaths.removeAt(index)); widget.onUpdate(); },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: mainColor,
        child: Icon(Icons.add, color: widget.isDarkMode ? Colors.black : Colors.white),
        onPressed: _pickPDF,
      ),
    );
  }

  Future<void> _pickPDF() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (result != null && result.files.single.path != null) {
      setState(() {
        widget.lesson.pdfPaths.add(result.files.single.path!);
      });
      widget.onUpdate(); // Ana ekrandaki hafızaya kaydet
    }
  }
}