import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'db.dart';
import 'util.dart';

void main() => runApp(MaterialApp(
      title: 'Garden Manager',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(colorSchemeSeed: Colors.green),
      darkTheme: ThemeData(colorSchemeSeed: Colors.green, brightness: Brightness.dark),
      home: const Home(),
    ));

const labels = {'name': 'الاسم العربي', 'english': 'الاسم الإنجليزي', 'germination': 'مدة الإنبات', 'sun': 'الشمس والضوء', 'water': 'السقاية', 'soil': 'التربة', 'notes': 'ملاحظات', 'title': 'عنوان المهمة', 'count': 'عدد الأكياس', 'size': 'حجم الكيس'};

Future<Map<String, String>?> form(BuildContext context, String title, Map<String, String> data) {
  final values = Map.of(data);
  return showDialog<Map<String, String>>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final k in data.keys)
            TextFormField(initialValue: data[k], decoration: InputDecoration(labelText: labels[k]), onChanged: (v) => values[k] = v.trim()),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(c, values), child: const Text('حفظ')),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context) async =>
    await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: const Text('تأكيد الحذف؟'), actions: [
      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('لا')),
      TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('نعم')),
    ])) ?? false;

Future<DateTime?> pickDate(BuildContext context) => showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2040));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  List<Map<String, Object?>> plants = [], bags = [], tasks = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final d = await db();
    final p = await d.query('plants', orderBy: 'name');
    final b = await d.rawQuery('SELECT b.*, p.name, (SELECT MAX(at) FROM watering w WHERE w.bag_id=b.id) AS last FROM bags b JOIN plants p ON p.id=b.plant_id ORDER BY p.name, b.id');
    final t = await d.query('tasks', orderBy: 'done, due');
    if (mounted) setState(() { plants = p; bags = b; tasks = t; });
  }

  Future<void> editPlant([Map<String, Object?>? p]) async {
    const keys = ['name', 'english', 'germination', 'sun', 'water', 'soil', 'notes'];
    final v = await form(context, p == null ? 'نبات جديد' : 'تعديل النبات', {for (final k in keys) k: '${p?[k] ?? ''}'});
    if (v == null || v['name']!.isEmpty) return;
    final d = await db();
    p == null ? await d.insert('plants', v) : await d.update('plants', v, where: 'id=?', whereArgs: [p['id']]);
    await load();
  }

  Future<void> addBags(Map<String, Object?> p) async {
    final v = await form(context, 'أكياس ${p['name']}', {'count': '1', 'size': ''});
    if (v == null || !mounted) return;
    final n = int.tryParse(v['count']!) ?? 0;
    if (n < 1 || n > 500) return;
    final date = await pickDate(context);
    final batch = (await db()).batch();
    for (var i = 0; i < n; i++) {
      batch.insert('bags', {'plant_id': p['id'], 'planted': date == null ? null : day(date), 'size': v['size'], 'status': statuses[date == null ? 0 : 1]});
    }
    await batch.commit(noResult: true);
    await load();
  }

  Future<void> addTask() async {
    final v = await form(context, 'مهمة جديدة', {'title': ''});
    if (v == null || v['title']!.isEmpty || !mounted) return;
    final date = await pickDate(context);
    if (date == null) return;
    await (await db()).insert('tasks', {'title': v['title'], 'due': day(date)});
    await load();
  }

  Future<void> change(String table, Object? id, [Map<String, Object?>? values]) async {
    if (values == null && !await confirm(context)) return;
    final d = await db();
    values == null ? await d.delete(table, where: 'id=?', whereArgs: [id]) : await d.update(table, values, where: 'id=?', whereArgs: [id]);
    await load();
  }

  Widget stat(String label, int n, IconData icon) => Card(child: ListTile(leading: Icon(icon), title: Text(label), trailing: Text('$n', style: const TextStyle(fontSize: 22))));

  @override
  Widget build(BuildContext context) {
    final today = day(DateTime.now());
    final open = tasks.where((t) => t['done'] == 0);
    final pages = <List<Widget>>[
      [
        stat('أنواع النباتات', plants.length, Icons.local_florist),
        stat('الأكياس الزراعية', bags.length, Icons.shopping_bag),
        stat('أكياس أنبتت', bags.where((b) => statuses.sublist(3, 8).contains(b['status'])).length, Icons.eco),
        stat('بانتظار الإنبات', bags.where((b) => statuses.sublist(1, 3).contains(b['status'])).length, Icons.hourglass_empty),
        stat('مهام اليوم', open.where((t) => t['due'] == today).length, Icons.today),
        stat('مهام متأخرة', open.where((t) => '${t['due']}'.compareTo(today) < 0).length, Icons.warning),
      ],
      [
        for (final p in plants)
          ListTile(
            title: Text('${p['name']}'),
            subtitle: Text('${p['english']}'),
            onTap: () => editPlant(p),
            onLongPress: () => change('plants', p['id']),
            trailing: IconButton(tooltip: 'إضافة أكياس', icon: const Icon(Icons.add_shopping_cart), onPressed: () => addBags(p)),
          ),
      ],
      [
        for (final b in bags)
          ListTile(
            title: Text('${bagNo(b['id'] as int)} - ${b['name']}'),
            subtitle: Text('${b['status']} | زراعة: ${b['planted'] ?? '-'} | آخر سقاية: ${b['last'] ?? '-'}'),
            onLongPress: () => change('bags', b['id']),
            leading: PopupMenuButton<String>(
              icon: const Icon(Icons.eco),
              onSelected: (s) => change('bags', b['id'], {'status': s}),
              itemBuilder: (_) => [for (final s in statuses) PopupMenuItem(value: s, child: Text(s))],
            ),
            trailing: IconButton(tooltip: 'تسجيل سقاية', icon: const Icon(Icons.water_drop), onPressed: () async {
              await (await db()).insert('watering', {'bag_id': b['id'], 'at': today});
              await load();
            }),
          ),
      ],
      [
        for (final t in tasks)
          CheckboxListTile(
            value: t['done'] == 1,
            title: Text('${t['title']}'),
            subtitle: Text('${t['due']}'),
            onChanged: (v) => change('tasks', t['id'], {'done': v! ? 1 : 0}),
            secondary: PopupMenuButton<int>(
              onSelected: (x) => x == 0 ? change('tasks', t['id']) : change('tasks', t['id'], {'due': day(DateTime.now().add(const Duration(days: 1)))}),
              itemBuilder: (_) => const [PopupMenuItem(value: 1, child: Text('تأجيل إلى الغد')), PopupMenuItem(value: 0, child: Text('حذف'))],
            ),
          ),
      ],
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Garden Manager')),
      body: ListView(padding: const EdgeInsets.only(bottom: 88), children: pages[tab]),
      floatingActionButton: tab == 1 || tab == 3 ? FloatingActionButton(onPressed: () => tab == 1 ? editPlant() : addTask(), child: const Icon(Icons.add)) : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.local_florist), label: 'النباتات'),
          NavigationDestination(icon: Icon(Icons.shopping_bag), label: 'الأكياس'),
          NavigationDestination(icon: Icon(Icons.task), label: 'المهام'),
        ],
      ),
    );
  }
}
