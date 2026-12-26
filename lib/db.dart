import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

const _seed = 'ورد جوري:Damask rose,ورد بلدي:Rose,ورد متسلق:Climbing rose,ورد قزمي:Miniature rose,'
  'جيرانيوم:Geranium,بتونيا:Petunia,قطيفة:Marigold,دوار الشمس:Sunflower,زينيا:Zinnia,أقحوان:Chrysanthemum,'
  'فم السمكة:Snapdragon,عباد الشمس القزم:Dwarf sunflower,شب الليل:Four o\'clock,عرف الديك:Celosia,كوزموس:Cosmos,'
  'ليمون:Lemon,رمان:Pomegranate,تين:Fig,زيتون:Olive,عنب:Grape,فراولة:Strawberry,توت:Mulberry,جوافة:Guava,'
  'بندورة:Tomato,خيار:Cucumber,فلفل:Pepper,باذنجان:Eggplant,كوسا:Zucchini,خس:Lettuce,جرجير:Arugula,فجل:Radish,'
  'جزر:Carrot,بصل:Onion,فاصولياء:Bean,بامية:Okra,سبانخ:Spinach,نعنع:Mint,ريحان:Basil,بقدونس:Parsley,'
  'كزبرة:Coriander,زعتر:Thyme,إكليل الجبل:Rosemary,ميرمية:Sage,لافندر:Lavender';

Database? _db;
Future<Database> db() async => _db ??= await openDatabase(
      join(await getDatabasesPath(), 'garden.db'),
      version: 1,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, v) async {
        await d.execute("CREATE TABLE plants(id INTEGER PRIMARY KEY, name TEXT NOT NULL, english TEXT DEFAULT '', germination TEXT DEFAULT '', sun TEXT DEFAULT '', water TEXT DEFAULT '', soil TEXT DEFAULT '', notes TEXT DEFAULT '')");
        await d.execute('CREATE TABLE bags(id INTEGER PRIMARY KEY AUTOINCREMENT, plant_id INTEGER NOT NULL REFERENCES plants(id) ON DELETE CASCADE, planted TEXT, size TEXT, status TEXT, notes TEXT)');
        await d.execute('CREATE TABLE watering(id INTEGER PRIMARY KEY, bag_id INTEGER NOT NULL REFERENCES bags(id) ON DELETE CASCADE, at TEXT)');
        await d.execute('CREATE TABLE tasks(id INTEGER PRIMARY KEY, title TEXT, due TEXT, done INTEGER DEFAULT 0)');
        for (final s in _seed.split(',')) {
          final p = s.split(':');
          await d.insert('plants', {'name': p[0], 'english': p[1]});
        }
      },
    );
