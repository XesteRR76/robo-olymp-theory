import 'package:material_ui/material_ui.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('sqflite_common_ffi in-memory works', () async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await db.execute('CREATE TABLE t (id INTEGER PRIMARY KEY, name TEXT)');
    await db.insert('t', {'id': 1, 'name': 'RoboOlymp'});
    final rows = await db.query('t');
    expect(rows.length, 1);
    expect(rows.first['name'], 'RoboOlymp');
    await db.close();
  });

  testWidgets('flutter_math_fork renders LaTeX', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Math.tex(r'U_{out} = U_{in} \cdot \frac{R_2}{R_1 + R_2}'),
        ),
      ),
    );
    expect(find.byType(Math), findsOneWidget);
  });
}
