import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:home_widget/home_widget.dart';

void main() => runApp(const SchoolDiaryApp());

class SchoolDiaryApp extends StatefulWidget {
  const SchoolDiaryApp({super.key});
  @override
  State<SchoolDiaryApp> createState() => _SchoolDiaryAppState();
}

class _SchoolDiaryAppState extends State<SchoolDiaryApp> {
  Color _accent = Colors.deepPurple;
  bool _dark = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _accent = Color(p.getInt('accent') ?? Colors.deepPurple.value);
      _dark = p.getBool('dark') ?? true;
    });
  }

  Future<void> _saveTheme(Color c, bool d) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('accent', c.value);
    await p.setBool('dark', d);
    setState(() {
      _accent = c;
      _dark = d;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Мой Дневник',
      theme: ThemeData(
        useMaterial3: true,
        brightness: _dark ? Brightness.dark : Brightness.light,
        colorSchemeSeed: _accent,
      ),
      home: DiaryHome(color: _accent, isDark: _dark, onTheme: _saveTheme),
    );
  }
}

class Lesson {
  String subject, time, room, hw;
  Lesson({required this.subject, required this.time, required this.room, required this.hw});
  Map<String, dynamic> toJson() => {'s': subject, 't': time, 'r': room, 'h': hw};
  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        subject: j['s'] ?? '',
        time: j['t'] ?? '',
        room: j['r'] ?? '',
        hw: j['h'] ?? '',
      );
}

class DiaryHome extends StatefulWidget {
  final Color color;
  final bool isDark;
  final Function(Color, bool) onTheme;
  const DiaryHome({super.key, required this.color, required this.isDark, required this.onTheme});
  @override
  State<DiaryHome> createState() => _DiaryHomeState();
}

class _DiaryHomeState extends State<DiaryHome> {
  final _days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб'];
  final _palette = [Colors.deepPurple, Colors.blue, Colors.teal, Colors.green, Colors.orange, Colors.pink];
  int _day = 0;
  Map<int, List<Lesson>> _data = {};

  @override
  void initState() {
    super.initState();
    final w = DateTime.now().weekday - 1;
    if (w >= 0 && w < 6) _day = w;
    _loadData();
  }

  Future<void> _loadData() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('lessons');
    if (raw != null) {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        _data = map.map((k, v) => MapEntry(int.parse(k), (v as List).map((e) => Lesson.fromJson(e)).toList()));
      });
    } else {
      _data = {
        0: [
          Lesson(subject: 'Алгебра', time: '08:30 - 09:15', room: 'Каб. 304', hw: '№ 145, 148'),
          Lesson(subject: 'Русский язык', time: '09:25 - 10:10', room: 'Каб. 210', hw: 'Упр. 89'),
          Lesson(subject: 'Физика', time: '10:30 - 11:15', room: 'Каб. 401', hw: '§ 12'),
        ],
      };
      _saveData();
    }
  }

  Future<void> _saveData() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('lessons', jsonEncode(_data.map((k, v) => MapEntry(k.toString(), v.map((e) => e.toJson()).toList()))));
    final list = _data[_day] ?? [];
    final txt = list.isEmpty ? 'Уроков нет' : list.map((l) => '${l.time.split(' ').first} ${l.subject} (${l.room})').join('\n');
    await HomeWidget.saveWidgetData<String>('today_lessons', txt);
  }

  void _editLesson({Lesson? item, int? idx}) {
    final sCtrl = TextEditingController(text: item?.subject ?? '');
    final tCtrl = TextEditingController(text: item?.time ?? '08:30 - 09:15');
    final rCtrl = TextEditingController(text: item?.room ?? 'Каб. ');
21:07
final hCtrl = TextEditingController(text: item?.hw ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom + 20, left: 20, right: 20, top: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(item == null ? 'Новый урок' : 'Изменить урок', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextField(controller: sCtrl, decoration: const InputDecoration(labelText: 'Предмет')),
            TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'Время')),
            TextField(controller: rCtrl, decoration: const InputDecoration(labelText: 'Кабинет')),
            TextField(controller: hCtrl, decoration: const InputDecoration(labelText: 'Домашнее задание')),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (sCtrl.text.trim().isEmpty) return;
                final l = Lesson(subject: sCtrl.text.trim(), time: tCtrl.text.trim(), room: rCtrl.text.trim(), hw: hCtrl.text.trim());
                setState(() {
                  final list = _data[_day] ?? [];
                  if (idx != null) list[idx] = l; else list.add(l);
                  _data[_day] = list;
                });
                _saveData();
                Navigator.pop(ctx);
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  void _themeDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Оформление'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: const Text('Темная тема'),
              value: widget.isDark,
              onChanged: (v) { widget.onTheme(widget.color, v); Navigator.pop(ctx); },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: _palette.map((c) => GestureDetector(
                onTap: () { widget.onTheme(c, widget.isDark); Navigator.pop(ctx); },
                child: CircleAvatar(backgroundColor: c, radius: 18, child: widget.color.value == c.value ? const Icon(Icons.check, color: Colors.white) : null),
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lessons = _data[_day] ?? [];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мой Дневник', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [IconButton(icon: const Icon(Icons.palette_outlined), onPressed: _themeDialog)],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 58,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _days.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(_days[i]), selected: i == _day, onSelected: (_) => setState(() => _day = i)),
              ),
            ),
          ),
          Expanded(
            child: lessons.isEmpty
                ? const Center(child: Text('Уроков нет. Нажмите + чтобы добавить.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: lessons.length,
                    itemBuilder: (_, i) {
                      final l = lessons[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(child: Text('${i + 1}')),
title: Text(l.subject, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('🕒   ${l.time} • 🚪   ${l.room}${l.hw.isNotEmpty ? '\n📚   ДЗ: ${l.hw}' : ''}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () { setState(() => lessons.removeAt(i)); _saveData(); },
                          ),
                          onTap: () => _editLesson(item: l, idx: i),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editLesson(),
        icon: const Icon(Icons.add),
        label: const Text('Урок'),
      ),
    );
  }
}
