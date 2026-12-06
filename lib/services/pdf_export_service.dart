import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/handbook_entry.dart';

class PdfExportService {
  static Future<String> exportHandbookToPdf(
    HandbookData data, {
    String? overrideOutputDir,
  }) async {
    final regularData = await _loadFont('assets/fonts/DejaVuSans.ttf');
    final boldData = await _loadFont('assets/fonts/DejaVuSans-Bold.ttf');
    final monoData = await _loadFont('assets/fonts/DejaVuSansMono.ttf');

    final ttfRegular = pw.Font.ttf(regularData);
    final ttfBold = pw.Font.ttf(boldData);
    final ttfMono = pw.Font.ttf(monoData);

    final pdf = pw.Document(
      title: 'RoboOlymp Theory — Шпаргалка по робототехнике (ВсОШ 11 кл.)',
      author: 'RoboOlymp Theory',
    );

    final baseStyle = pw.TextStyle(font: ttfRegular, fontSize: 10);
    final boldStyle = pw.TextStyle(font: ttfBold, fontSize: 10.5);
    final monoStyle = pw.TextStyle(font: ttfMono, fontSize: 9);
    final h1Style = pw.TextStyle(font: ttfBold, fontSize: 16, color: PdfColors.teal900);
    final h2Style = pw.TextStyle(font: ttfBold, fontSize: 12.5, color: PdfColors.blueGrey900);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(base: ttfRegular, bold: ttfBold),
        header: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('RoboOlymp Theory • Шпаргалка ВсОШ (Информатика: Робототехника, 11 кл.)',
                  style: pw.TextStyle(font: ttfRegular, fontSize: 8.5, color: PdfColors.grey700)),
              pw.Text('Стр. ${ctx.pageNumber}/${ctx.pagesCount}',
                  style: pw.TextStyle(font: ttfRegular, fontSize: 8.5, color: PdfColors.grey700)),
            ],
          ),
        ),
        build: (ctx) {
          final widgets = <pw.Widget>[
            pw.Text('Справочник формул и узлов робототехники', style: h1Style),
            pw.SizedBox(height: 4),
            pw.Text(
              'Офлайн-справочник для подготовки к теоретическому туру районного этапа ВсОШ (Санкт-Петербург, 2026/27).',
              style: pw.TextStyle(font: ttfRegular, fontSize: 9.5, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 14),
          ];

          for (final grp in data.formulaGroups) {
            widgets.add(pw.Text(grp.title, style: h2Style));
            widgets.add(pw.SizedBox(height: 6));
            widgets.add(
              pw.TableHelper.fromTextArray(
                headerStyle: boldStyle,
                cellStyle: baseStyle,
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey50),
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.1),
                  1: const pw.FlexColumnWidth(2.6),
                  2: const pw.FlexColumnWidth(3.0),
                },
                headers: const ['Понятие', 'Формула (TeX)', 'Пример применения'],
                data: grp.items
                    .map((it) => [it.name, _cleanLatex(it.latex), it.example])
                    .toList(),
              ),
            );
            widgets.add(pw.SizedBox(height: 12));
          }

          widgets.add(pw.Text('Таблица перевода единиц измерения', style: h2Style));
          widgets.add(pw.SizedBox(height: 6));
          widgets.add(
            pw.TableHelper.fromTextArray(
              headerStyle: boldStyle,
              cellStyle: baseStyle,
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey50),
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              headers: const ['Величина', 'Единица', 'Перевод'],
              data: data.unitConversions
                  .map((u) => [u.quantity, u.from, u.to])
                  .toList(),
            ),
          );
          widgets.add(pw.SizedBox(height: 12));

          widgets.add(pw.Text('Основные функции Arduino C++', style: h2Style));
          widgets.add(pw.SizedBox(height: 6));
          widgets.add(
            pw.TableHelper.fromTextArray(
              headerStyle: boldStyle,
              cellStyle: baseStyle,
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey50),
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.5),
                1: const pw.FlexColumnWidth(4.5),
              },
              headers: const ['Функция', 'Назначение'],
              data: data.arduinoApi
                  .map((a) => [pw.Text(a.fn, style: monoStyle), a.desc])
                  .toList(),
            ),
          );
          widgets.add(pw.SizedBox(height: 12));

          widgets.add(pw.Text('Логические элементы и датчики', style: h2Style));
          widgets.add(pw.SizedBox(height: 6));
          widgets.add(
            pw.TableHelper.fromTextArray(
              headerStyle: boldStyle,
              cellStyle: baseStyle,
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey50),
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              headers: const ['Элемент', 'Выражение', 'Таблица истинности'],
              data: data.logicGates
                  .map((g) => [g.gate, g.expr, g.table])
                  .toList(),
            ),
          );
          widgets.add(pw.SizedBox(height: 12));

          for (final hw in data.hardwarePinouts) {
            widgets.add(pw.Text(hw.title, style: boldStyle));
            widgets.add(pw.SizedBox(height: 4));
            for (final line in hw.specs) {
              widgets.add(pw.Bullet(text: line, style: baseStyle));
            }
            widgets.add(pw.SizedBox(height: 8));
          }

          return widgets;
        },
      ),
    );

    final Directory outDir;
    if (overrideOutputDir != null) {
      outDir = Directory(overrideOutputDir);
    } else if (Platform.isAndroid) {
      outDir = (await getExternalStorageDirectory()) ??
          await getApplicationDocumentsDirectory();
    } else {
      outDir = await getApplicationDocumentsDirectory();
    }
    await outDir.create(recursive: true);
    final outPath = p.join(outDir.path, 'RoboOlymp_Theory_Handbook.pdf');
    final bytes = await pdf.save();
    await File(outPath).writeAsBytes(bytes);
    return outPath;
  }

  static Future<ByteData> _loadFont(String assetPath) async {
    try {
      return await rootBundle.load(assetPath);
    } catch (_) {
      final f = File(assetPath);
      final bytes = await f.readAsBytes();
      return ByteData.sublistView(bytes);
    }
  }

  static String _cleanLatex(String tex) {
    return tex
        .replaceAll(r'\text{', '')
        .replaceAll(r'\operatorname{', '')
        .replaceAll(r'\frac{', '(')
        .replaceAll('}{', ')/(')
        .replaceAll(r'\cdot', '·')
        .replaceAll(r'\times', '×')
        .replaceAll(r'\implies', '=>')
        .replaceAll(r'\le', '<=')
        .replaceAll(r'\ge', '>=')
        .replaceAll(r'\approx', '≈')
        .replaceAll(r'\pi', 'π')
        .replaceAll(r'\omega', 'ω')
        .replaceAll(r'\alpha', 'α')
        .replaceAll(r'\varphi', 'φ')
        .replaceAll(r'\theta', 'θ')
        .replaceAll(r'\mu', 'μ')
        .replaceAll(r'\eta', 'η')
        .replaceAll(r'\Delta', 'Δ')
        .replaceAll(r'\sum', 'Σ')
        .replaceAll(r'\left', '')
        .replaceAll(r'\right', '')
        .replaceAll(r'\quad', '  ')
        .replaceAll(r'\;', ' ')
        .replaceAll(r'\,', ' ')
        .replaceAll('{', '')
        .replaceAll('}', '');
  }
}
