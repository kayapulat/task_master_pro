// --- VERİ MODELİ ---

import 'package:flutter/material.dart';
// models.dart içine ekle
enum Profession { student, engineer, doctor, freelancer, artist, general }
class Event {
  String title, description, category;
  Color categoryColor;
  TimeOfDay startTime;
  List<int> videoDurations;
  int questionCount, minutesPerQuestion, noteCount, minutesPerNote, pdfCount, minutesPerPdf, extraPratikMinutes;
  bool isCompleted;

  Event({
    required this.title, this.description = "", this.category = "Genel",
    this.categoryColor = Colors.blue, required this.startTime,
    this.videoDurations = const [], this.questionCount = 0, this.minutesPerQuestion = 0,
    this.noteCount = 0, this.minutesPerNote = 0, this.pdfCount = 0, this.minutesPerPdf = 0,
    this.extraPratikMinutes = 0, this.isCompleted = false,
  });

  Map<String, dynamic> toJson() => {
    'title': title, 'desc': description, 'cat': category, 'catColor': categoryColor.value,
    'startHour': startTime.hour, 'startMinute': startTime.minute, 'vDurs': videoDurations,
    'qCount': questionCount, 'qMin': minutesPerQuestion, 'nCount': noteCount, 'nMin': minutesPerNote,
    'pCount': pdfCount, 'pMin': minutesPerPdf, 'extra': extraPratikMinutes, 'isDone': isCompleted,
  };

  factory Event.fromJson(Map<String, dynamic> json) => Event(
    title: json['title'], description: json['desc'] ?? "", category: json['cat'] ?? "Genel",
    categoryColor: Color(json['catColor'] ?? Colors.blue.value),
    startTime: TimeOfDay(hour: json['startHour'], minute: json['startMinute']),
    videoDurations: List<int>.from(json['vDurs'] ?? []),
    questionCount: json['qCount'] ?? 0, minutesPerQuestion: json['qMin'] ?? 0,
    noteCount: json['nCount'] ?? 0, minutesPerNote: json['nMin'] ?? 0,
    pdfCount: json['pCount'] ?? 0, minutesPerPdf: json['pMin'] ?? 0,
    extraPratikMinutes: json['extra'] ?? 0, isCompleted: json['isDone'] ?? false,
  );

  int get totalMinutes {
    int vTotal = videoDurations.isEmpty ? 0 : videoDurations.reduce((a, b) => a + b);
    return vTotal + (questionCount * minutesPerQuestion) + (noteCount * minutesPerNote) + (pdfCount * minutesPerPdf) + extraPratikMinutes;
  }

  TimeOfDay get endTimeOfDay {
    final int startTotalMinutes = startTime.hour * 60 + startTime.minute;
    final int endTotalMinutes = startTotalMinutes + totalMinutes;
    return TimeOfDay(hour: (endTotalMinutes ~/ 60) % 24, minute: endTotalMinutes % 60);
  }
}


class Lesson {
  String name;
  List<String> pdfPaths; // PDF dosyalarının telefondaki adresleri

  Lesson({required this.name, required this.pdfPaths});

  // JSON dönüşümleri (Kaydetmek için)
  Map<String, dynamic> toJson() => {'name': name, 'pdfs': pdfPaths};
  factory Lesson.fromJson(Map<String, dynamic> json) =>
      Lesson(name: json['name'], pdfPaths: List<String>.from(json['pdfs'] ?? []));
}
// Çizim verilerini tutan model
class DrawingPath {
  List<Offset?> points;
  Color color;
  double width;
  bool isRectangle;

  DrawingPath({required this.points, required this.color, required this.width, this.isRectangle = false});
}
