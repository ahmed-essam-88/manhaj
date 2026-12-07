import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui.dart';

const _accent = Color(0xFF60A5FA);

void main() => runApp(const ManhajApp());

class ManhajApp extends StatelessWidget {
  const ManhajApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(_accent), home: const Home());
}

class Task {
  Task(this.date, this.topic, this.hours, {this.done = false});
  String date;
  String topic;
  double hours;
  bool done;
  Map<String, dynamic> toJson() => {'d': date, 't': topic, 'h': hours, 'x': done};
  static Task from(Map<String, dynamic> j) =>
      Task(j['d'] as String, j['t'] as String, (j['h'] as num).toDouble(), done: j['x'] as bool);
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool ar = false;
  DateTime exam = DateTime.now().add(const Duration(days: 14));
  final topics = TextEditingController();
  final hours = TextEditingController(text: '2');
  List<Task> plan = [];
  S get s => S(ar);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('manhaj.plan');
    final ex = p.getString('manhaj.exam');
    final tp = p.getString('manhaj.topics');
    setState(() {
      ar = p.getBool('manhaj.ar') ?? false;
      plan = raw == null
          ? <Task>[]
          : (jsonDecode(raw) as List).map((e) => Task.from(e as Map<String, dynamic>)).toList();
      if (ex != null) exam = DateTime.tryParse(ex) ?? exam;
      if (tp != null) topics.text = tp;
      hours.text = '${p.getDouble('manhaj.hours') ?? 2}';
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('manhaj.plan', jsonEncode(plan.map((t) => t.toJson()).toList()));
    await p.setString('manhaj.exam', iso(exam));
    await p.setString('manhaj.topics', topics.text);
    await p.setDouble('manhaj.hours', double.tryParse(hours.text.trim()) ?? 2);
  }

  void _build() {
    final list = topics.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final perDay = double.tryParse(hours.text.trim()) ?? 2;
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = DateTime(exam.year, exam.month, exam.day);
    final total = end.difference(start).inDays;
    if (list.isEmpty || total <= 0 || perDay <= 0) return;
    final revisionDays = total > 4 ? (total * 0.2).round() : 0;
    final studyDays = total - revisionDays;
    final out = <Task>[];
    for (var i = 0; i < studyDays; i++) {
      final chunk = <String>[];
      final perTopic = (list.length / studyDays).ceil();
      for (var j = 0; j < perTopic; j++) {
        final idx = (i * perTopic + j) % list.length;
        if (!chunk.contains(list[idx])) chunk.add(list[idx]);
      }
      out.add(Task(iso(start.add(Duration(days: i))), chunk.join(' + '), perDay));
    }
    for (var i = studyDays; i < total; i++) {
      out.add(Task(iso(start.add(Duration(days: i))), s.t('Revision of the weak topics', 'مراجعة المواضيع الصعبة'), perDay));
    }
    setState(() => plan = out);
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final done = plan.where((t) => t.done).length;
    final total = plan.fold<double>(0, (p, t) => p + t.hours);
    return Screen(
      title: 'MANHAJ',
      accent: _accent,
      ar: ar,
      onLang: () {
        setState(() => ar = !ar);
        SharedPreferences.getInstance().then((p) => p.setBool('manhaj.ar', ar));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(s.t('A plan you can actually follow.', 'خطة تقدر تمشي عليها فعلًا.'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 6),
          Text(
              s.t('Give the exam date, the topics and the hours you really have. The hard topics come first and the last days are revision.',
                  'حدد يوم الامتحان والمواضيع والساعات اللي عندك فعلًا. الأصعب الأول والأيام الأخيرة مراجعة.'),
              style: const TextStyle(color: Color(0xFF9AA3B8), height: 1.5)),
          const SizedBox(height: 16),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(s.t('Exam date', 'يوم الامتحان'))),
                TextButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: exam,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 400)),
                    );
                    if (d != null) setState(() => exam = d);
                  },
                  child: Text(iso(exam), style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ]),
              const SizedBox(height: 10),
              TextField(
                controller: topics,
                maxLines: 4,
                decoration: InputDecoration(
                    labelText: s.t('Topics, one per line', 'المواضيع، كل واحد في سطر'),
                    hintText: s.t('Chapter 3\nIntegration\nPast papers', 'الفصل ٣\nالتكامل\nامتحانات سابقة')),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: hours,
                  keyboardType: TextInputType.number,
                  decoration:
                      InputDecoration(labelText: s.t('Hours a day', 'ساعات في اليوم'), suffixText: 'h')),
              const SizedBox(height: 14),
              Solid(label: s.t('Build the plan', 'اعمل الخطة'), accent: _accent, icon: Icons.auto_awesome, onTap: _build),
            ]),
          ),
          const SizedBox(height: 18),
          if (plan.isNotEmpty) ...[
            Panel(
              accent: _accent,
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Label(s.t('Progress', 'التقدم'), accent: _accent),
                    const SizedBox(height: 8),
                    Big(text: '$done / ${plan.length}', size: 26),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${total.toStringAsFixed(0)} h', style: const TextStyle(color: Color(0xFF9AA3B8))),
                  const SizedBox(height: 6),
                  Text(s.t('planned', 'مخطط'), style: const TextStyle(fontSize: 11, color: Color(0xFF6E778C))),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            SizedBox(
              child: Bar(value: plan.isEmpty ? 0 : done / plan.length, accent: _accent),
            ),
            const SizedBox(height: 16),
            Label(s.t('Day by day', 'يوم بيوم')),
            const SizedBox(height: 10),
            ...plan.map((t) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  pad: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(children: [
                    Checkbox(
                      value: t.done,
                      activeColor: _accent,
                      onChanged: (v) {
                        setState(() => t.done = v ?? false);
                        _save();
                      },
                    ),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t.topic,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                decoration: t.done ? TextDecoration.lineThrough : null,
                                color: t.done ? const Color(0xFF6E778C) : Colors.white)),
                        const SizedBox(height: 3),
                        Text('${t.date} · ${t.hours.toStringAsFixed(1)} h',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF6E778C))),
                      ]),
                    ),
                  ]),
                ),
              );
            }),
          ] else
            Panel(
                child: Text(
                    s.t('No plan yet. Fill the three fields and build one.',
                        'مفيش خطة لسه. املأ التلات خانات واعمل خطة.'),
                    style: const TextStyle(color: Color(0xFF9AA3B8)))),
        ],
      ),
    );
  }
}
