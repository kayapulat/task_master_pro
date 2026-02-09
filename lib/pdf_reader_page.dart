import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'models.dart';
class PDFReaderPage extends StatefulWidget {
  final String path;
  final String title;
  final bool isDarkMode;

  const PDFReaderPage({
    super.key,
    required this.path,
    required this.title,
    required this.isDarkMode,
  });

  @override
  State<PDFReaderPage> createState() => _PDFReaderPageState();
}

class _PDFReaderPageState extends State<PDFReaderPage> {
  final PdfViewerController _pdfViewerController = PdfViewerController();
  List<DrawingPath> _paths = [];

  Color _curColor = Colors.red;
  double _curWidth = 3.0;
  bool _isEraser = false;
  bool _isRectMode = false;
  bool _isDrawingMode = false;

  @override
  void initState() {
    super.initState();
    _loadDrawings();
  }
  // Araç çubuğunu (renk ve kalınlık seçimi) oluşturan metod
  Widget _buildToolBar(Color iconColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      color: widget.isDarkMode ? Colors.grey[900] : Colors.grey[200],
      height: 60,
      child: Row(
        children: [
          ...[Colors.red, Colors.blue, Colors.green, Colors.yellow, Colors.black, Colors.white].map((c) =>
              GestureDetector(
                onTap: () => setState(() => _curColor = c),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                      color: c, shape: BoxShape.circle,
                      border: Border.all(color: _curColor == c ? Colors.orange : iconColor.withOpacity(0.2), width: 2)
                  ),
                ),
              )
          ),
          const Spacer(),
          Icon(Icons.line_weight, color: iconColor, size: 20),
          Expanded(child: Slider(value: _curWidth, min: 1, max: 15, activeColor: Colors.red, onChanged: (v) => setState(() => _curWidth = v))),
        ],
      ),
    );
  }
  // Kayıtları yükleme fonksiyonu (Bunu buraya taşımalısın)
  Future<void> _loadDrawings() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('drawings_${widget.title}');
    if (data != null) {
      Iterable l = json.decode(data);
      setState(() {
        _paths = l.map((item) => DrawingPath(
          points: (item['points'] as List).map((p) => p != null ? Offset(p['x'], p['y']) : null).toList(),
          color: Color(item['color']),
          width: item['width'],
          isRectangle: item['isRectangle'] ?? false,
        )).toList();
      });
    }
  }
  // 3. Silgi Çarpışma Kontrolü
  bool _checkCollision(DrawingPath path, Offset touch) {
    for (var p in path.points) {
      if (p != null && (p - touch).distance < 20) return true;
    }
    return false;
  }
// Kaydetme fonksiyonu (onPanEnd'de hata almamak için bu da burada olmalı)
  Future<void> _saveDrawings() async {
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, dynamic>> jsonData = _paths.map((path) => {
      'points': path.points.map((p) => p != null ? {'x': p.dx, 'y': p.dy} : null).toList(),
      'color': path.color.value,
      'width': path.width,
      'isRectangle': path.isRectangle,
    }).toList();
    await prefs.setString('drawings_${widget.title}', json.encode(jsonData));
  }
  @override
  Widget build(BuildContext context) {
    Color iconColor = widget.isDarkMode ? Colors.white : Colors.black;
    Color activeColor = Colors.red;

    return Scaffold(
      backgroundColor: widget.isDarkMode ? Colors.black : Colors.white,
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontSize: 14)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: iconColor),
        actions: [
          IconButton(
            icon: Icon(
                Icons.edit,
                color: (_isDrawingMode && !_isEraser && !_isRectMode) ? activeColor : iconColor
            ),
            onPressed: () => setState(() {
              // Eğer zaten çizim modundaysak ve tekrar kaleme basıldıysa modu kapat
              if (_isDrawingMode && !_isEraser && !_isRectMode) {
                _isDrawingMode = false;
              } else {
                // Değilsek çizim modunu aç ve diğer modları (silgi, dikdörtgen) kapat
                _isDrawingMode = true;
                _isEraser = false;
                _isRectMode = false;
              }
            }),
          ),
          IconButton(
            icon: Icon(Icons.pan_tool, color: !_isDrawingMode ? Colors.blue : iconColor),
            onPressed: () => setState(() {
              _isDrawingMode = false;
              _isEraser = false;
              _isRectMode = false;
            }),
          ),
          IconButton(
            icon: Icon(Icons.rectangle_outlined, color: _isRectMode ? activeColor : iconColor),
            onPressed: () => setState(() { _isDrawingMode = true; _isEraser = false; _isRectMode = true; }),
          ),
          IconButton(
            icon: Icon(Icons.auto_fix_normal, color: _isEraser ? activeColor : iconColor),
            onPressed: () => setState(() { _isEraser = true; _isDrawingMode = true; _isRectMode = false; }),
          ),
          IconButton(
            icon: Icon(Icons.delete_forever, color: iconColor),
            onPressed: () => setState(() {
              _paths.clear();
              _saveDrawings();
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isDrawingMode) _buildToolBar(iconColor),
          Expanded(
            child: Stack(
              children: [
                SfPdfViewer.file(
                  File(widget.path),
                  controller: _pdfViewerController,
                  // PDF kaydırıldığında CustomPaint'i güncellemek için:
                  onPageChanged: (details) => setState(() {}),
                  interactionMode: _isDrawingMode ? PdfInteractionMode.pan : PdfInteractionMode.selection,
                ),
                _isDrawingMode ? GestureDetector(
                  onPanStart: (details) {
                    setState(() {
                      // Koordinatları PDF'in o anki kaydırma miktarıyla (scrollOffset) topluyoruz
                      double sx = _pdfViewerController.scrollOffset.dx;
                      double sy = _pdfViewerController.scrollOffset.dy;

                      if (_isEraser) {
                        _paths.removeWhere((path) => _checkCollision(path, details.localPosition + Offset(sx, sy)));
                      } else {
                        _paths.add(DrawingPath(
                            points: [details.localPosition + Offset(sx, sy)],
                            color: _curColor,
                            width: _curWidth,
                            isRectangle: _isRectMode
                        ));
                      }
                    });
                  },
                  onPanUpdate: (details) {
                    if (_isEraser) return;
                    setState(() {
                      double sx = _pdfViewerController.scrollOffset.dx;
                      double sy = _pdfViewerController.scrollOffset.dy;
                      Offset realPos = details.localPosition + Offset(sx, sy);

                      if (_isRectMode) {
                        if (_paths.last.points.length > 1) _paths.last.points.removeLast();
                        _paths.last.points.add(realPos);
                      } else {
                        _paths.last.points.add(realPos);
                      }
                    });
                  },
                  onPanEnd: (_) => _saveDrawings(),
                  child: CustomPaint(
                    painter: AdvancedPainter(paths: _paths, controller: _pdfViewerController),
                    size: Size.infinite,
                  ),
                ) : IgnorePointer(
                  child: CustomPaint(
                    painter: AdvancedPainter(paths: _paths, controller: _pdfViewerController),
                    size: Size.infinite,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

// --- Yardımcı Metodlar ve Kayıt Fonksiyonları ---
// ... (Geri kalan Toolbar ve Kayıt fonksiyonlarını aynen buraya yapıştırabilirsin)
}

// PAINTER: Bu kısım çizimlerin sayfada çakılı kalmasını sağlar
class AdvancedPainter extends CustomPainter {
  final List<DrawingPath> paths;
  final PdfViewerController controller;

  AdvancedPainter({required this.paths, required this.controller});

  @override
  void paint(Canvas canvas, Size size) {
    double sx = controller.scrollOffset.dx;
    double sy = controller.scrollOffset.dy;

    for (var path in paths) {
      final paint = Paint()
        ..color = path.color
        ..strokeWidth = path.width
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      if (path.isRectangle && path.points.length > 1) {
        canvas.drawRect(
            Rect.fromPoints(path.points.first! - Offset(sx, sy), path.points.last! - Offset(sx, sy)),
            paint
        );
      } else {
        for (int i = 0; i < path.points.length - 1; i++) {
          if (path.points[i] != null && path.points[i + 1] != null) {
            canvas.drawLine(
                path.points[i]! - Offset(sx, sy),
                path.points[i + 1]! - Offset(sx, sy),
                paint
            );
          }
        }
      }
    }
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}