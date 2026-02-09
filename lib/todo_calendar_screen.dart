// --- ANA EKRAN ---
import 'dart:async';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart' ;
import 'package:shared_preferences/shared_preferences.dart';
import 'library_screen.dart';
import 'models.dart';

class TodoCalendarScreen extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback toggleTheme;
  const TodoCalendarScreen({super.key, required this.isDarkMode, required this.toggleTheme});
  @override
  _TodoCalendarScreenState createState() => _TodoCalendarScreenState();
}

class _TodoCalendarScreenState extends State<TodoCalendarScreen> {
  Profession _userProfession = Profession.general;
  Map<DateTime, List<Event>> _selectedEvents = {};
  DateTime _selectedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initSequence();
  }
  _initSequence() async {
    await _loadProfession(); // Meslek netleşsin
    await _loadEvents();     // Sonra o mesleğin görevleri gelsin
  }
  _loadProfession() async {
    final prefs = await SharedPreferences.getInstance();
    String? profStr = prefs.getString('userProfession');
    if (profStr != null) {
      setState(() {
        _userProfession = Profession.values.firstWhere((e) => e.toString() == profStr, orElse: () => Profession.general);
      });
    }
  }

  void _recalculateSchedule(DateTime date) {
    DateTime dateOnly = DateTime(date.year, date.month, date.day);
    if (!_selectedEvents.containsKey(dateOnly) || _selectedEvents[dateOnly]!.isEmpty) return;

    List<Event> events = _selectedEvents[dateOnly]!;

    // 1. Görevleri başlangıç saatine göre sırala (Zincirin doğru kurulması için şart)
    events.sort((a, b) => (a.startTime.hour * 60 + a.startTime.minute)
        .compareTo(b.startTime.hour * 60 + b.startTime.minute));

    // 2. İkinci görevden itibaren başla ve saatleri kaydır
    for (int i = 1; i < events.length; i++) {
      // Bir önceki görevin bitişini al (Süre + Ekstra Pratik dahil)
      TimeOfDay prevEnd = events[i - 1].endTimeOfDay;

      // Bitiş saati + 5 Dakika Mola hesabı
      int totalMinutes = prevEnd.hour * 60 + prevEnd.minute + 5;

      int nextHour = (totalMinutes ~/ 60) % 24;
      int nextMin = totalMinutes % 60;

      // Bir sonraki görevin başlangıcını güncelle
      events[i].startTime = TimeOfDay(hour: nextHour, minute: nextMin);
    }

    setState(() {});
    _saveEvents();
  }

  void _transferToNextDay(Event event, DateTime currentDate) {
    setState(() {
      DateTime nextDay = currentDate.add(const Duration(days: 1));
      _selectedEvents[currentDate]?.remove(event);
      _selectedEvents.putIfAbsent(nextDay, () => []).add(event);
    });
    _recalculateSchedule(currentDate);
    _recalculateSchedule(currentDate.add(const Duration(days: 1)));
    _saveEvents();
  }

  // 1. KAYDETME: Mesleğe özel anahtarla kaydet
  Future<void> _saveEvents() async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, String> encodedMap = {};

    _selectedEvents.forEach((date, events) {
      encodedMap[DateTime(date.year, date.month, date.day).toString()] =
          json.encode(events.map((e) => e.toJson()).toList());
    });

    // Mesleğe özel dosya adı: Örn. 'tasks_Profession.engineer'
    String storageKey = 'tasks_${_userProfession.toString()}';
    await prefs.setString(storageKey, json.encode(encodedMap));
  }

  // 2. YÜKLEME: Sadece mevcut mesleğin verilerini getir
  Future<void> _loadEvents() async {
    final prefs = await SharedPreferences.getInstance();

    // Önce güncel mesleği öğrenelim
    String? profStr = prefs.getString('userProfession');
    String storageKey = 'tasks_${profStr ?? "Profession.general"}';

    final String? data = prefs.getString(storageKey);

    if (data != null) {
      Map<String, dynamic> decoded = json.decode(data);
      Map<DateTime, List<Event>> newEvents = {};
      DateTime today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

      decoded.forEach((k, v) {
        DateTime eventDate = DateTime.parse(k);
        List<Event> events = (json.decode(v) as List).map((e) => Event.fromJson(e)).toList();

        if (eventDate.isBefore(today)) {
          List<Event> uncompleted = events.where((e) => !e.isCompleted).toList();
          if (uncompleted.isNotEmpty) newEvents.putIfAbsent(today, () => []).addAll(uncompleted);
          List<Event> completed = events.where((e) => e.isCompleted).toList();
          if (completed.isNotEmpty) newEvents[eventDate] = completed;
        } else {
          newEvents[eventDate] = events;
        }
      });

      setState(() => _selectedEvents = newEvents);
      _recalculateSchedule(today);
    } else {
      // Eğer bu meslek için hiç kayıt yoksa ekranı temizle (Öğrenci verisi gelmesin)
      setState(() => _selectedEvents = {});
    }
  }

  @override
  Widget build(BuildContext context) {
    Color mainColor = widget.isDarkMode ? Colors.white.withOpacity(0.9) : Colors.black;
    Color bgColor = widget.isDarkMode ? Colors.black : Colors.white;
    DateTime dateOnly = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day);
    List<Event> currentDayEvents = _selectedEvents[dateOnly] ?? [];

    return Scaffold(
      backgroundColor: bgColor,
      drawer: _buildSideMenu(context,mainColor,bgColor),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color:mainColor),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(mainColor),
            if (_userProfession == Profession.engineer)
              _buildDailyStandup(Theme.of(context).primaryColor, currentDayEvents),

            if (_userProfession == Profession.engineer)
              _buildEngineerLogPanel(mainColor, bgColor),
            Expanded(
              child: ListView.builder(
                itemCount: currentDayEvents.length,
                itemBuilder: (context, index) => _buildTaskCard(currentDayEvents[index], dateOnly, mainColor, bgColor),

              ),
            ),
          ],
        ),

      ),
      floatingActionButton: FloatingActionButton(backgroundColor: mainColor, onPressed: _showAddDialog, child: Icon(Icons.add, color: bgColor)),
    );
  }
  Widget _buildSideMenu(BuildContext context, Color main, Color bg) {
    bool isEng = _userProfession == Profession.engineer;

    return Drawer(
      child: Container(
        color: bg,
        child: Column(
          children: [
            // Yan Menü Başlığı (Header)
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(color: isEng ? Colors.blueGrey.shade900 : main),
              currentAccountPicture: CircleAvatar(
                backgroundColor: bg,
                child: Icon(isEng ? Icons.terminal : Icons.school, color: main, size: 40),
              ),
              accountName: Text(isEng ? "ENGINEER CONSOLE" : "ÖĞRENCİ PANELİ",
                  style: TextStyle(fontWeight: FontWeight.bold, fontFamily: isEng ? 'monospace' : null)),
              accountEmail: Text(isEng ? "system_v2.1@root" : "Başarıya giden yol...",
                  style: TextStyle(fontFamily: isEng ? 'monospace' : null, fontSize: 12)),
            ),

            // Kütüphane Sekmesi
            ListTile(
              leading: Icon(Icons.library_books, color: main),
              title: Text("DİJİTAL KÜTÜPHANE", style: TextStyle(color: main, fontWeight: FontWeight.bold)),
              subtitle: Text("Ücretsiz Klasikler ve Makaleler", style: TextStyle(color: main.withOpacity(0.5), fontSize: 11)),
              // _buildSideMenu içindeki onTap kısmı:
              onTap: () {
                Navigator.pop(context); // Önce menüyü kapat
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => LibraryScreen(
                      profession: _userProfession,
                      isDarkMode: widget.isDarkMode,
                    ),
                  ),
                );
              },
            ),

            const Divider(),

            // İleride eklenecek yeni kategoriler için yer tutucu
            ListTile(
              leading: Icon(Icons.star, color: main.withOpacity(0.3)),
              title: Text("YAKINDA...", style: TextStyle(color: main.withOpacity(0.3))),
            ),
          ],
        ),
      ),
    );
  }
  void _showLibraryDialog(BuildContext context, Color main, Color bg) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: bg,
        title: Text("📚 DİJİTAL KÜTÜPHANE", style: TextStyle(color: main)),
        content: Container(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _libraryCategory("KLASİKLER (Kamu Malı)", [
                "Suç ve Ceza - Dostoyevski",
                "Savaş ve Barış - Tolstoy",
                "Nutuk - M. Kemal Atatürk"
              ], main),
              const SizedBox(height: 15),
              _libraryCategory("TEKNİK / AKADEMİK", [
                "Algoritma Mantığı 101",
                "Temel Fizik Makaleleri",
                "Flutter Yol Haritası"
              ], main),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text("KAPAT", style: TextStyle(color: main)))
        ],
      ),
    );
  }

  Widget _libraryCategory(String title, List<String> items, Color main) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(color: main, fontWeight: FontWeight.bold, fontSize: 12, decoration: TextDecoration.underline)),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text("• $item", style: TextStyle(color: main.withOpacity(0.8), fontSize: 13)),
        )).toList(),
      ],
    );
  }
  Widget _buildEngineerLogPanel(Color main, Color bg) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: main.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: main.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.terminal, color: main.withOpacity(0.5), size: 16),
              const SizedBox(width: 8),
              Text("SESSION_LOGS.EXE", style: TextStyle(color: main.withOpacity(0.5), fontSize: 10, fontFamily: 'monospace', fontWeight: FontWeight.bold)),
            ],
          ),
          const Divider(height: 15),
          Text("> Initializing Sprint Backlog...", style: TextStyle(color: main, fontSize: 11, fontFamily: 'monospace')),
          Text("> ${_selectedEvents[DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day)]?.length ?? 0} tasks found in local repository.", style: TextStyle(color: main, fontSize: 11, fontFamily: 'monospace')),
        ],
      ),
    );
  }
  Widget _buildDailyStandup(Color accent, List<Event> events) {
    int completed = events.where((e) => e.isCompleted).length;
    int pending = events.where((e) => !e.isCompleted).length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: accent.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.assignment_turned_in_outlined, color: accent, size: 18),
              const SizedBox(width: 10),
              Text("DAILY STANDUP REPORT",
                  style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'monospace')),
            ],
          ),
          const Divider(height: 20, color: Colors.white10),
          _standupRow("DONE", "$completed Tasks Merged", Colors.green, accent),
          const SizedBox(height: 8),
          _standupRow("NEXT", "$pending Tasks in Backlog", Colors.blue, accent),
          const SizedBox(height: 8),
          _standupRow("BLOCK", pending > 3 ? "High Load Detected" : "Clear Path",
              pending > 3 ? Colors.red : Colors.orange, accent),
        ],
      ),
    );
  }

  Widget _standupRow(String label, String value, Color statusColor, Color accent) {
    return Row(
      children: [
        Container(
          width: 50,
          child: Text(label, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
        ),
        Text(" -> ", style: TextStyle(color: accent.withOpacity(0.5))),
        Expanded(child: Text(value, style: TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'))),
      ],
    );
  }
  Widget _buildHeader(Color mainColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(
            icon: Icon(
              widget.isDarkMode ? Icons.light_mode : Icons.dark_mode,
              color: mainColor,
            ),
            onPressed: widget.toggleTheme, // Sadece merkezi fonksiyonu çağırıyoruz
          ),
          // _buildHeader içindeki Text kısmını şununla değiştir:
          Text(
              _userProfession == Profession.engineer ? "SPRINT BACKLOG" : "TASK MASTER",
              style: TextStyle(
                color: mainColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
                fontFamily: _userProfession == Profession.engineer ? 'monospace' : null,
              )
          ),
          Row(children: [

            IconButton(icon: const Icon(Icons.timer, color: Colors.redAccent), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => PomodoroPage(isDarkMode: widget.isDarkMode)))),
            IconButton(icon: Icon(Icons.bar_chart, color: mainColor), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => StatsPage(allEvents: _selectedEvents, isDarkMode: widget.isDarkMode)))),
          ]),
        ]),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(icon: Icon(Icons.chevron_left, color: mainColor), onPressed: () => setState(() => _selectedDay = _selectedDay.subtract(const Duration(days: 1)))),
          Column(children: [
            Text(DateFormat('EEEE', 'tr_TR').format(_selectedDay).toUpperCase(), style: TextStyle(color: mainColor.withOpacity(0.6), letterSpacing: 4, fontWeight: FontWeight.bold, fontSize: 12)),
            Text(DateFormat('d MMMM y', 'tr_TR').format(_selectedDay), style: TextStyle(color: mainColor, fontSize: 20, fontWeight: FontWeight.w300)),
          ]),
          IconButton(icon: Icon(Icons.chevron_right, color: mainColor), onPressed: () => setState(() => _selectedDay = _selectedDay.add(const Duration(days: 1)))),
        ]),
      ]),
    );
  }

  Widget _buildTaskCard(Event event, DateTime date, Color mainColor, Color bgColor) {
    return Dismissible(
      key: UniqueKey(),
      background: Container(color: Colors.orange, alignment: Alignment.centerLeft, padding: const EdgeInsets.only(left: 20), child: const Icon(Icons.forward_to_inbox, color: Colors.white)),
      secondaryBackground: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete, color: Colors.white)),
      onDismissed: (direction) {
        if (direction == DismissDirection.startToEnd) { _transferToNextDay(event, date); }
        else { setState(() => _selectedEvents[date]?.remove(event)); _saveEvents(); }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: mainColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: bgColor.withOpacity(0.15), width: 1.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: IntrinsicHeight(
            child: Row(children: [
              Container(width: 8, color: event.categoryColor),
              Expanded(child: ListTile(
                leading: Checkbox(value: event.isCompleted, activeColor: bgColor, checkColor: mainColor, onChanged: (val) { setState(() => event.isCompleted = val!); _saveEvents(); }),
                title: Text(event.title,
                    style: TextStyle(color: bgColor, fontWeight: FontWeight.bold, fontSize: 17, decoration: event.isCompleted ? TextDecoration.lineThrough : null)),
                // ALT SATIR: Saat ve Not İkonu yan yana
                // _buildTaskCard içindeki subtitle kısmını bu blokla değiştir:
                subtitle: Row(
                  children: [
                    Text("${event.category} • ${event.startTime.format(context)}",
                        style: TextStyle(color: bgColor.withOpacity(0.8), fontWeight: FontWeight.w600)),
                    const SizedBox(width: 10),

                    // Not İkonu
                    if (event.description.trim().isNotEmpty)
                      GestureDetector(
                        onTap: () => _showQuickNote(event),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: mainColor,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: event.categoryColor.withOpacity(0.3), blurRadius: 8)],
                          ),
                          child: Icon(Icons.description, color: event.categoryColor, size: 14),
                        ),
                      ),

                    // MÜHENDİS ETİKETİ (Artık Row'un içinde)
                    if (_userProfession == Profession.engineer) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: event.isCompleted ? Colors.green.withOpacity(0.1) : Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: event.isCompleted ? Colors.green : Colors.blue, width: 0.5),
                        ),
                        child: Text(
                          event.isCompleted ? "MERGED" : "OPEN",
                          style: TextStyle(
                              color: event.isCompleted ? Colors.green : Colors.blue,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace'
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => _TaskDetailFullScreen(event: event, onUpdate: () => _recalculateSchedule(date), isDarkMode: widget.isDarkMode))),
              )),
            ]),
          ),
        ),
      ),
    );
  }

  // --- HIZLI NOT PENCERESİ FONKSİYONU ---
  void _showQuickNote(Event event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: widget.isDarkMode ? Colors.black : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: event.categoryColor,width: 2)),
        title: Text(event.title, style: TextStyle(color: widget.isDarkMode ? Colors.white : Colors.black)),
        content: SingleChildScrollView(
          child: Text(event.description, style: TextStyle(color: widget.isDarkMode ? Colors.white70 : Colors.black87, fontSize: 16)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Kapat", style: TextStyle(color: event.categoryColor)),
          ),
        ],
      ),
    );
  }

  void _showAddDialog() {
    final titleCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: "Genel");
    final descCtrl = TextEditingController();
    final qCount = TextEditingController(text: "0");
    final qMin = TextEditingController(text: "0");
    final nCount = TextEditingController(text: "0");
    final nMin = TextEditingController(text: "0");
    final pCount = TextEditingController(text: "0");
    final pMin = TextEditingController(text: "0");

    List<int> tempVideoDurations = [];
    Color selectedColor = Colors.blue;

    DateTime dateOnly = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day);

    // GÖREVLERİ ÇEK VE SIRALA (Otomatik Saat İçin Kritik Adım)
    List<Event> todayEvents = List.from(_selectedEvents[dateOnly] ?? []);
    if (todayEvents.isNotEmpty) {
      // Önce saate göre sıralıyoruz ki 'last' gerçekten günün son görevi olsun
      todayEvents.sort((a, b) => (a.startTime.hour * 60 + a.startTime.minute)
          .compareTo(b.startTime.hour * 60 + b.startTime.minute));
    }

    // Akıllı Saat: Eğer görev varsa en sonuncunun bitişini al, yoksa şu anı al.
    TimeOfDay initialTime = todayEvents.isNotEmpty
        ? todayEvents.last.endTimeOfDay
        : TimeOfDay.now();

    TimeOfDay selectedTime = initialTime;

    showDialog(context: context, builder: (context) => StatefulBuilder(builder: (context, setDS) => AlertDialog(
      backgroundColor: widget.isDarkMode ? Colors.white : Colors.black,
      title: Text("Yeni Görev", style: TextStyle(color: widget.isDarkMode ? Colors.black : Colors.white)),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: titleCtrl, style: TextStyle(color: widget.isDarkMode ? Colors.black : Colors.white), decoration: const InputDecoration(labelText: "Başlık (Zorunlu)"),),
        TextField(controller: descCtrl, style: TextStyle(color: widget.isDarkMode ? Colors.black : Colors.white), decoration: const InputDecoration(labelText: "Açıklama"),),
        TextField(controller: catCtrl, style: TextStyle(color: widget.isDarkMode ? Colors.black : Colors.white), decoration: const InputDecoration(labelText: "Kategori"),),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [Colors.blue, Colors.red, Colors.green, Colors.orange, Colors.purple, Colors.black, Colors.white, Colors.brown].map((c) => GestureDetector(onTap: () => setDS(() => selectedColor = c), child: Container(width: 25, height: 25, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: selectedColor == c ? (widget.isDarkMode ? Colors.black : Colors.white) : Colors.transparent, width: 2))))).toList()),
        ListTile(
            title: Text("Başlangıç Saati: ${selectedTime.format(context)}", style: TextStyle(color: widget.isDarkMode ? Colors.black : Colors.white, fontWeight: FontWeight.bold)),
            onTap: () async {
              final picked = await showTimePicker(context: context, initialTime: selectedTime);
              if (picked != null) setDS(() => selectedTime = picked);
            }
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Videolar", style: TextStyle(color: widget.isDarkMode ? Colors.black : Colors.white)), IconButton(icon: Icon(Icons.add, color: widget.isDarkMode ? Colors.black : Colors.white), onPressed: () => setDS(() => tempVideoDurations.add(10)))]),
        ...List.generate(tempVideoDurations.length, (i) => Row(children: [Expanded(child: TextField(keyboardType: TextInputType.number, style: TextStyle(color: widget.isDarkMode ? Colors.black : Colors.white), decoration: InputDecoration(hintText: "${i + 1}. Video dk", hintStyle: TextStyle(color: widget.isDarkMode ? Colors.black54 : Colors.white54),), onChanged: (v) => tempVideoDurations[i] = int.tryParse(v) ?? 0)), IconButton(icon: Icon(Icons.remove, color: widget.isDarkMode ? Colors.black : Colors.white), onPressed: () => setDS(() => tempVideoDurations.removeAt(i)))])),
        _inputRow("Soru", qCount, qMin), _inputRow("Not", nCount, nMin), _inputRow("PDF", pCount, pMin),
      ])),
      actions: [
        ElevatedButton(
            onPressed: () {
              if (titleCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lütfen bir başlık girin!")));
                return;
              }

              setState(() {
                _selectedEvents.putIfAbsent(dateOnly, () => []).add(Event(
                    title: titleCtrl.text,
                    description: descCtrl.text,
                    category: catCtrl.text,
                    categoryColor: selectedColor,
                    startTime: selectedTime,
                    videoDurations: tempVideoDurations,
                    questionCount: int.tryParse(qCount.text) ?? 0,
                    minutesPerQuestion: int.tryParse(qMin.text) ?? 0,
                    noteCount: int.tryParse(nCount.text) ?? 0,
                    minutesPerNote: int.tryParse(nMin.text) ?? 0,
                    pdfCount: int.tryParse(pCount.text) ?? 0,
                    minutesPerPdf: int.tryParse(pMin.text) ?? 0
                ));
                // Kayıttan sonra listeyi sırala ve çakışmaları düzelt
                _recalculateSchedule(dateOnly);
              });
              _saveEvents();
              Navigator.pop(context);
            },
            child: const Text("KAYDET")
        )
      ],
    )));
  }
  Widget _inputRow(String l, TextEditingController c, TextEditingController m) {
    Color inputTextColor = widget.isDarkMode ? Colors.black : Colors.white;
    return Row(children: [Expanded(child: TextField(controller: c, keyboardType: TextInputType.number,style: TextStyle(color: inputTextColor),cursorColor: inputTextColor, decoration: InputDecoration(labelText: l,labelStyle: TextStyle(color: inputTextColor.withOpacity(0.7)),focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: inputTextColor,width: 2),),enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: inputTextColor.withOpacity(0.2)),),),),), const SizedBox(width: 10), Expanded(child: TextField(controller: m, keyboardType: TextInputType.number,style: TextStyle(color: inputTextColor),cursorColor: inputTextColor, decoration:  InputDecoration(labelText: "Dk",labelStyle: TextStyle(color: inputTextColor.withOpacity(0.7)),focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: inputTextColor,width: 2),),enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: inputTextColor.withOpacity(0.2)),))))]);
  }
}
// --- DETAY EKRANI ---
class _TaskDetailFullScreen extends StatefulWidget {
  final Event event; final VoidCallback onUpdate; final bool isDarkMode;
  const _TaskDetailFullScreen({required this.event, required this.onUpdate, required this.isDarkMode});
  @override State<_TaskDetailFullScreen> createState() => _TaskDetailFullScreenState();
}
class _TaskDetailFullScreenState extends State<_TaskDetailFullScreen> {
  Profession _userProfession = Profession.general;
  Timer? _timer, _clockTimer; int _seconds = 0; bool _isRunning = false; DateTime _currentTime = DateTime.now();
  @override
  void initState() { super.initState();
    _loadProfession();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (t) { if (mounted) setState(() => _currentTime = DateTime.now()); });
  }
  _loadProfession() async {
    final prefs = await SharedPreferences.getInstance();
    String? profStr = prefs.getString('userProfession');
    print("DEBUG: Hafızadan okunan meslek: $profStr"); // Debug için konsola yazdır

    if (profStr != null) {
      setState(() {
        // String'i enum tipine çeviriyoruz
        _userProfession = Profession.values.firstWhere(
                (e) => e.toString() == profStr,
            orElse: () => Profession.general
        );
      });
    }
  }
  @override void dispose() { _timer?.cancel(); _clockTimer?.cancel(); super.dispose(); }
  void _handleStart() {
    if (!_isRunning) {
      setState(() => _isRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (t) => setState(() => _seconds++));
    } else {
      _timer?.cancel();
      setState(() {
        // Geçen süreyi (saniyeyi dakikaya yuvarlayarak) ekliyoruz
        int minutesToAdd = (_seconds ~/ 60) + (_seconds % 60 > 0 ? 1 : 0);
        widget.event.extraPratikMinutes += minutesToAdd;
        _isRunning = false;
        _seconds = 0;
      });
      // BURASI KRİTİK: Ana ekrandaki saatleri yeniden hesapla ve zinciri kaydır
      widget.onUpdate();
    }
  }
  @override
  Widget build(BuildContext context) {
    Color accent = Theme.of(context).primaryColor;
    Color mainColor = widget.isDarkMode ? Colors.white : Colors.black;
    Color bgColor = widget.isDarkMode ? Colors.black : Colors.white;
    return Scaffold(backgroundColor: mainColor, appBar: AppBar(backgroundColor: mainColor, leading: IconButton(icon: Icon(Icons.arrow_back, color: bgColor), onPressed: () => Navigator.pop(context))),
        body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(children: [
      Container(width: double.infinity, padding: const EdgeInsets.all(25), decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(25)), child: Column(children: [Text("DİJİTAL SAAT", style: TextStyle(color: mainColor.withOpacity(0.4), fontSize: 12)), Text(DateFormat('HH:mm:ss').format(_currentTime), style: TextStyle(color: mainColor, fontSize: 45, fontWeight: FontWeight.bold, fontFamily: 'monospace'))])),
      const SizedBox(height: 25),
      _buildTaskInfo(bgColor, mainColor,accent),
      const SizedBox(height: 30),
      Text("EK PRATİK SÜRESİ", style: TextStyle(color: bgColor.withOpacity(0.3), fontSize: 12, fontWeight: FontWeight.bold)),
      Text("${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}", style: TextStyle(fontSize: 65, color: bgColor, fontWeight: FontWeight.w100)),
      const SizedBox(height: 30),
      Row(children: [Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: _isRunning ? Colors.red : bgColor, minimumSize: const Size(0, 65)), onPressed: _handleStart, child: Text(_isRunning ? "DURDUR" : "BAŞLAT", style: TextStyle(color: mainColor))))]),
    ])));
  }

  Widget _buildTaskInfo(Color bg, Color main,Color accent) {
    return Container(width: double.infinity, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: bg.withOpacity(0.08), borderRadius: BorderRadius.circular(20), border: Border.all(color: bg.withOpacity(0.2))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(widget.event.title,style: TextStyle(fontSize: 28,fontWeight: FontWeight.bold,color:bg),)),
          IconButton(
            icon: Icon(Icons.add_circle_outline,color: bg,size:30),
            onPressed: ()=>Navigator.push(context,MaterialPageRoute(builder: (c)=>TaskNotePage(event: widget.event, isDarkMode: widget.isDarkMode))).then((_)=> setState(() {

            })),)
        ],
      ),

      Text("Kategori: ${widget.event.category}", style: TextStyle(color: widget.event.categoryColor, fontWeight: FontWeight.bold, fontSize: 16)),
      const Divider(height: 30, thickness: 1.5),
      _detailRow(Icons.description, "NOTLARIN", Colors.grey),
      Text(widget.event.description.isEmpty ? "Açıklama yok." : widget.event.description, style: TextStyle(color: bg, fontSize: 16)),
      const SizedBox(height: 20),
      _detailRow(Icons.list_alt, "GÖREV DETAYLARI", Colors.grey),
          _buildProfessionalTools(_userProfession, widget.event, accent),
    ]));
  }

  Widget _detailRow(IconData i, String t, Color c) => Padding(padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
          children: [
            Icon(i, size: 22, color: c), const SizedBox(width: 10),
            Text(t, style: TextStyle(color: c, fontSize: 16, fontWeight: FontWeight.w600))
          ]
      )
  );
  // _TaskDetailFullScreenState içinde build metodunun ilgili kısmı:

  Widget _buildProfessionalTools(Profession prof, Event event, Color accent) {
    switch (prof) {
      case Profession.engineer:
        return _buildToolCategory(accent, "DEVELOPER TOOLS", [
          _detailRow(Icons.bug_report, "Hata (Bug) Takibi", accent),
          _detailRow(Icons.terminal, "Repo / Dal (Branch): Main", accent),
          _detailRow(Icons.code, "Kod İnceleme Süresi: ${event.totalMinutes} dk", accent),
        ]);

      case Profession.doctor:
        return _buildToolCategory(accent, "KLİNİK VERİLER", [
          _detailRow(Icons.person_search, "Hasta Protokol No: #1234", accent),
          _detailRow(Icons.menu_book, "İlgili Literatür Taraması", accent),
          _detailRow(Icons.security, "KVKK Korumalı Notlar", accent),
        ]);

      case Profession.artist:
        return _buildToolCategory(accent, "YARATICI SÜREÇ", [
          _detailRow(Icons.brush, "Kullanılan Materyaller", accent),
          _detailRow(Icons.auto_awesome, "İlham Kaynağı / Moodboard", accent),
          _detailRow(Icons.timer, "Yaratıcı Akış Süresi: ${event.totalMinutes} dk", accent),
        ]);

      case Profession.student:
      default:
        return Column(
          children: [
            if(event.videoDurations.isNotEmpty) _detailRow(Icons.play_circle_fill, "Videolar (${event.videoDurations.length} Adet)", accent),
            if(event.questionCount > 0) _detailRow(Icons.help_center, "${event.questionCount} Soru Çözümü", accent),
            if(event.pdfCount > 0) _detailRow(Icons.picture_as_pdf, "${event.pdfCount} PDF İnceleniyor", accent),
          ],
        );
    }
  }

  Widget _buildToolCategory(Color accent, String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(title, style: TextStyle(color: accent.withOpacity(0.5), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
        ),
        ...children,
      ],
    );
  }
}


class TaskNotePage extends StatefulWidget {
  final Event event;
  final bool isDarkMode;
  const TaskNotePage({super.key, required this.event, required this.isDarkMode});

  @override
  State<TaskNotePage> createState() => _TaskNotePageState();
}

class _TaskNotePageState extends State<TaskNotePage> {
  late TextEditingController _noteController;
  Profession _userProfession = Profession.general; // Varsayılan meslek

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.event.description);
    _loadProfession(); // Mesleği yükle
  }

  // Mesleği SharedPreferences'tan çekiyoruz
  _loadProfession() async {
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
    // Dinamik temadan gelen meslek rengini al (Örn: Mühendis için Yeşil)
    Color accentColor = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: Text(_userProfession == Profession.engineer ? "DOCUMENTATION" : "Görev Notları",
            style: TextStyle(color: mainColor, fontFamily: _userProfession == Profession.engineer ? 'monospace' : null)),
        iconTheme: IconThemeData(color: mainColor),
        actions: [
          TextButton(
            onPressed: () {
              widget.event.description = _noteController.text;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Not Kaydedildi")));
            },
            child: Text("KAYDET", style: TextStyle(color: accentColor, fontWeight: FontWeight.bold)),
          )
        ],
      ),
      body: Column(
        children: [
          // 1. MÜHENDİS ARAÇ ÇUBUĞU (Sadece mühendis seçildiyse görünür)
          if (_userProfession == Profession.engineer)
            _buildEngineerToolbar(_noteController, accentColor),

          // 2. NOT GİRİŞ ALANI
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: TextField(
                controller: _noteController,
                maxLines: null,
                expands: true,
                style: TextStyle(
                    color: mainColor,
                    fontSize: 18,
                    fontFamily: _userProfession == Profession.engineer ? 'monospace' : null
                ),
                cursorColor: accentColor,
                decoration: InputDecoration(
                  hintText: _userProfession == Profession.engineer ? "> type your code or notes here..." : "Buraya notlarını yazabilirsin...",
                  hintStyle: TextStyle(color: mainColor.withOpacity(0.3)),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Mühendisler için özel araç çubuğu
  Widget _buildEngineerToolbar(TextEditingController controller, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      color: accent.withOpacity(0.1),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: () {
              // Notun sonuna kod bloğu ekle
              controller.text += "\n```\n// Write your code here\n\n```";
            },
            icon: Icon(Icons.code, color: accent, size: 20),
            label: Text("CODE BLOCK", style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 10),
          TextButton.icon(
            onPressed: () => controller.text += " [TODO] ",
            icon: Icon(Icons.terminal, color: accent, size: 20),
            label: Text("ADD TASK", style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// --- İSTATİSTİK ---
class StatsPage extends StatefulWidget {
  final Map<DateTime, List<Event>> allEvents; final bool isDarkMode;
  const StatsPage({super.key, required this.allEvents, required this.isDarkMode});
  @override State<StatsPage> createState() => _StatsPageState();
}
class _StatsPageState extends State<StatsPage> {
  int targetMin = 600;
  @override void initState() { super.initState(); _load(); }
  _load() async { final prefs = await SharedPreferences.getInstance(); setState(() { targetMin = prefs.getInt('targetMin') ?? 600; }); }
  @override
  Widget build(BuildContext context) {
    Color mainColor = widget.isDarkMode ? Colors.white : Colors.black;
    Color bgColor = widget.isDarkMode ? Colors.black : Colors.white;
    int curMin = 0; widget.allEvents.forEach((d, evs) { for (var e in evs) { if (e.isCompleted) curMin += e.totalMinutes; } });
    return Scaffold(backgroundColor: bgColor, appBar: AppBar(backgroundColor: bgColor, iconTheme: IconThemeData(color: mainColor), title: Text("Haftalık Performans", style: TextStyle(color: mainColor))), body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: mainColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)), child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Süre Hedefi", style: TextStyle(color: mainColor)), Text("$curMin / $targetMin dk", style: TextStyle(color: mainColor, fontWeight: FontWeight.bold))]),
        const SizedBox(height: 10),
        LinearProgressIndicator(value: (curMin / targetMin).clamp(0, 1), minHeight: 12, color: Colors.blue, backgroundColor: mainColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10))
      ]))
    ])));
  }
}
// --- POMODORO ---
class PomodoroPage extends StatefulWidget {
  final bool isDarkMode;
  const PomodoroPage({super.key, required this.isDarkMode});
  @override State<PomodoroPage> createState() => _PomodoroPageState();
}
class _PomodoroPageState extends State<PomodoroPage> {
  Timer? _timer; int _timeLeft = 25 * 60; bool _isRunning = false;
  void _toggle() {
    if (_isRunning) { _timer?.cancel(); setState(() => _isRunning = false); }
    else { setState(() => _isRunning = true); _timer = Timer.periodic(const Duration(seconds: 1), (t) { setState(() { if (_timeLeft > 0) _timeLeft--; else { _timer?.cancel(); _isRunning = false; } }); }); }
  }
  @override void dispose() { _timer?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    Color mainColor = widget.isDarkMode ? Colors.white : Colors.black;
    return Scaffold(
      backgroundColor: widget.isDarkMode ? Colors.black : Colors.white,
      appBar: AppBar(backgroundColor: Colors.transparent, iconTheme: IconThemeData(color: mainColor), title: Text("Pomodoro", style: TextStyle(color: mainColor))),
      body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text("${(_timeLeft ~/ 60).toString().padLeft(2, '0')}:${(_timeLeft % 60).toString().padLeft(2, '0')}", style: TextStyle(fontSize: 100, fontWeight: FontWeight.w100, color: mainColor)),
        const SizedBox(height: 50),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: mainColor, minimumSize: const Size(200, 60)), onPressed: _toggle, child: Text(_isRunning ? "DURAKLAT" : "BAŞLAT", style: TextStyle(color: widget.isDarkMode ? Colors.black : Colors.white))),
        TextButton(onPressed: () => setState(() { _timer?.cancel(); _isRunning = false; _timeLeft = 25 * 60; }), child: Text("Sıfırla", style: TextStyle(color: mainColor.withOpacity(0.5))))
      ])),
    );
  }
}
