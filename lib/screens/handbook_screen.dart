import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/handbook_entry.dart';
import '../providers/app_providers.dart';
import '../services/pdf_export_service.dart';
import '../widgets/math_text.dart';

class HandbookScreen extends ConsumerStatefulWidget {
  const HandbookScreen({super.key});

  @override
  ConsumerState<HandbookScreen> createState() => _HandbookScreenState();
}

class _HandbookScreenState extends ConsumerState<HandbookScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _searchCtrl = TextEditingController();
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportPdf(HandbookData data) async {
    setState(() => _exporting = true);
    try {
      final path = await PdfExportService.exportHandbookToPdf(data);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 6),
            content: Text('PDF-шпаргалка сохранена: $path'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка экспорта PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hbAsync = ref.watch(handbookProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return hbAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Ошибка загрузки справочника: $err')),
      data: (data) {
        final q = _searchCtrl.text.trim().toLowerCase();
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              color: scheme.surface,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search),
                            hintText: 'Поиск формул, функций Arduino, датчиков...',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: _exporting ? null : () => _exportPdf(data),
                        icon: _exporting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('Экспорт PDF'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TabBar(
                    controller: _tabs,
                    isScrollable: true,
                    tabs: const [
                      Tab(text: 'Формулы (TeX)'),
                      Tab(text: 'Распиновки (Uno / L298N / DIR)'),
                      Tab(text: 'Arduino API и датчики'),
                      Tab(text: 'СИ и логические вентили'),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  // 1. Formulas
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: data.formulaGroups.map((grp) {
                            final matched = q.isEmpty
                                ? grp.items
                                : grp.items
                                    .where((it) =>
                                        it.name.toLowerCase().contains(q) ||
                                        it.example.toLowerCase().contains(q) ||
                                        it.latex.toLowerCase().contains(q))
                                    .toList();
                            if (matched.isEmpty) return const SizedBox.shrink();
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      grp.title,
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    ...matched.map(
                                      (f) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              f.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            LatexFormulaBox(
                                              latex: f.latex,
                                              caption: f.example,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),

                  // 2. Pinouts
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: data.hardwarePinouts.map((pin) {
                            return Card(
                              margin: const EdgeInsets.only(bottom: 14),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pin.title,
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      height: 185,
                                      width: double.infinity,
                                      child: CustomPaint(
                                        painter: _PinoutDiagramPainter(
                                          pinoutId: pin.id,
                                          scheme: scheme,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    ...pin.specs.map(
                                      (s) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 4),
                                        child: Text('• $s'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),

                  // 3. Arduino API & Sensors
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 980),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Основные функции Arduino C++',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ...data.arduinoApi
                                        .where((a) =>
                                            q.isEmpty ||
                                            a.fn.toLowerCase().contains(q) ||
                                            a.desc.toLowerCase().contains(q))
                                        .map(
                                          (a) => ListTile(
                                            dense: true,
                                            title: Text(
                                              a.fn,
                                              style: const TextStyle(
                                                fontFamily: 'DejaVuSansMono',
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            subtitle: Text(a.desc),
                                          ),
                                        ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Сравнительная таблица датчиков ВсОШ',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: DataTable(
                                        columns: const [
                                          DataColumn(label: Text('Датчик')),
                                          DataColumn(label: Text('Принцип')),
                                          DataColumn(label: Text('Интерфейс')),
                                          DataColumn(label: Text('Диапазон / факт')),
                                        ],
                                        rows: data.sensorsTable
                                            .where((s) =>
                                                q.isEmpty ||
                                                s.sensor
                                                    .toLowerCase()
                                                    .contains(q) ||
                                                s.principle
                                                    .toLowerCase()
                                                    .contains(q))
                                            .map(
                                              (s) => DataRow(
                                                cells: [
                                                  DataCell(Text(s.sensor,
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700))),
                                                  DataCell(Text(s.principle)),
                                                  DataCell(Text(s.iface)),
                                                  DataCell(Text(s.range)),
                                                ],
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 4. Unit Conversions & Logic Gates
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Перевод единиц измерения (ловушки задач)',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: DataTable(
                                        columns: const [
                                          DataColumn(label: Text('Величина')),
                                          DataColumn(label: Text('Единица')),
                                          DataColumn(label: Text('Соотношение')),
                                        ],
                                        rows: data.unitConversions
                                            .map(
                                              (u) => DataRow(
                                                cells: [
                                                  DataCell(Text(u.quantity)),
                                                  DataCell(Text(u.from)),
                                                  DataCell(Text(u.to,
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700))),
                                                ],
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Логические вентили (булева логика)',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: DataTable(
                                        columns: const [
                                          DataColumn(label: Text('Вентиль')),
                                          DataColumn(label: Text('Формула (C++)')),
                                          DataColumn(label: Text('Правило')),
                                        ],
                                        rows: data.logicGates
                                            .map(
                                              (g) => DataRow(
                                                cells: [
                                                  DataCell(Text(g.gate,
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700))),
                                                  DataCell(Text(g.expr,
                                                      style: const TextStyle(
                                                          fontFamily:
                                                              'DejaVuSansMono'))),
                                                  DataCell(Text(g.table)),
                                                ],
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PinoutDiagramPainter extends CustomPainter {
  final String pinoutId;
  final ColorScheme scheme;

  _PinoutDiagramPainter({required this.pinoutId, required this.scheme});

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = scheme.primaryContainer.withValues(alpha: 0.45);
    final stroke = Paint()
      ..color = scheme.primary
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final board = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: (size.width * 0.68).clamp(240.0, 440.0),
      height: 120,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(10)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(10)),
      stroke,
    );

    void label(Offset pos, String text, {Color? color, double fontSize = 10.5}) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color ?? scheme.onSurface,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            fontFamily: 'DejaVuSansMono',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos);
    }

    if (pinoutId == 'arduino_uno') {
      label(Offset(board.left + 14, board.top + 8), 'TOP: D13(SCK) D12(MISO) D11~ D10~ D9~ | D6~ D5~ D3~(INT1) D2(INT0) D1(TX) D0(RX)',
          fontSize: 9.5);
      label(Offset(board.left + 14, board.center.dy - 10), 'ATmega328P • 5V • 16 МГц • АЦП 10 бит',
          color: scheme.primary, fontSize: 12);
      label(Offset(board.left + 14, board.bottom - 24), 'BOT: Vin  GND  5V  3.3V | A0  A1  A2  A3  A4(SDA)  A5(SCL)',
          fontSize: 9.5);
    } else if (pinoutId == 'l298n') {
      label(Offset(board.left + 14, board.top + 10), 'OUT1 / OUT2 (Мотор A)      5V_EN       OUT3 / OUT4 (Мотор B)',
          fontSize: 10);
      label(Offset(board.left + 14, board.center.dy - 10), 'L298N Dual H-Bridge (ΔU ≈ 1.4–2.0 В)',
          color: scheme.primary, fontSize: 12);
      label(Offset(board.left + 14, board.bottom - 24), 'VMS(+)  GND(общ!)  +5V  |  ENA~  IN1  IN2  IN3  IN4  ENB~',
          fontSize: 9.8);
    } else {
      label(Offset(board.left + 14, board.top + 10), 'Клеммы M1 (+ / -)                   Клеммы M2 (+ / -)',
          fontSize: 10.5);
      label(Offset(board.left + 14, board.center.dy - 10), 'DIR/PWM Shield (2 пина на мотор)',
          color: scheme.primary, fontSize: 12);
      label(Offset(board.left + 14, board.bottom - 24), 'M1: DIR=D4, PWM=D5~     |     M2: DIR=D7, PWM=D6~',
          fontSize: 10);
    }
  }

  @override
  bool shouldRepaint(covariant _PinoutDiagramPainter oldDelegate) =>
      oldDelegate.pinoutId != pinoutId;
}
