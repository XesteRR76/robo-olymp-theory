import 'package:material_ui/material_ui.dart';

class ArduinoCppHighlightController extends TextEditingController {
  ArduinoCppHighlightController({super.text});

  static final _tokenRegex = RegExp(
    r'(\/\/[^\n]*|\/\*[\s\S]*?\*\/|"[^"\n]*"|'
    r'\b(?:void|int|long|unsigned|float|double|bool|boolean|byte|char|const|return|if|else|for|while|do|switch|case|break|continue|volatile|inline|class|struct|namespace|uint8_t|int16_t|uint16_t|int32_t|uint32_t)\b|'
    r'\b(?:setup|loop|pinMode|digitalWrite|digitalRead|analogRead|analogWrite|millis|micros|delay|delayMicroseconds|map|constrain|Serial|Servo|attach|write|read|HIGH|LOW|INPUT|OUTPUT|INPUT_PULLUP|A0|A1|A2|A3|A4|A5|PI)\b|'
    r'\b(?:0b[01]+|0x[0-9a-fA-F]+|\d+(?:\.\d+)?(?:UL|L)?)\b)',
  );

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = style ??
        TextStyle(
          fontFamily: 'DejaVuSansMono',
          fontSize: 13.5,
          height: 1.45,
          color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A),
        );

    final commentColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final keywordColor = isDark ? const Color(0xFFC084FC) : const Color(0xFF7C3AED);
    final apiColor = isDark ? const Color(0xFF34D399) : const Color(0xFF0F766E);
    final numColor = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    final strColor = isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);

    final spans = <TextSpan>[];
    var last = 0;
    for (final m in _tokenRegex.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start), style: base));
      }
      final tok = m.group(0)!;
      TextStyle tokStyle = base;
      if (tok.startsWith('//') || tok.startsWith('/*')) {
        tokStyle = base.copyWith(color: commentColor, fontStyle: FontStyle.italic);
      } else if (tok.startsWith('"')) {
        tokStyle = base.copyWith(color: strColor);
      } else if (RegExp(r'^(0b|0x|\d)').hasMatch(tok)) {
        tokStyle = base.copyWith(color: numColor);
      } else if (const {
        'setup', 'loop', 'pinMode', 'digitalWrite', 'digitalRead',
        'analogRead', 'analogWrite', 'millis', 'micros', 'delay',
        'delayMicroseconds', 'map', 'constrain', 'Serial', 'Servo',
        'attach', 'write', 'read', 'HIGH', 'LOW', 'INPUT', 'OUTPUT',
        'INPUT_PULLUP', 'A0', 'A1', 'A2', 'A3', 'A4', 'A5', 'PI'
      }.contains(tok)) {
        tokStyle = base.copyWith(color: apiColor, fontWeight: FontWeight.w600);
      } else {
        tokStyle = base.copyWith(color: keywordColor, fontWeight: FontWeight.w600);
      }
      spans.add(TextSpan(text: tok, style: tokStyle));
      last = m.end;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last), style: base));
    }
    return TextSpan(style: base, children: spans);
  }
}

class CppCodeView extends StatelessWidget {
  final String code;
  final bool editable;
  final ArduinoCppHighlightController? controller;

  const CppCodeView({
    super.key,
    required this.code,
    this.editable = false,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B1220) : const Color(0xFFF8FAFC);

    if (editable && controller != null) {
      return Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outlineVariant),
        ),
        padding: const EdgeInsets.all(10),
        child: TextField(
          controller: controller,
          maxLines: null,
          minLines: 7,
          style: TextStyle(
            fontFamily: 'DejaVuSansMono',
            fontSize: 13.5,
            height: 1.45,
            color: scheme.onSurface,
          ),
          decoration: const InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      );
    }

    final tmpCtrl = ArduinoCppHighlightController(text: code);
    final lines = code.split('\n');

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 1; i <= lines.length; i++)
                  Text(
                    '$i',
                    style: TextStyle(
                      fontFamily: 'DejaVuSansMono',
                      fontSize: 13,
                      height: 1.45,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            SelectableText.rich(
              tmpCtrl.buildTextSpan(context: context, withComposing: false),
            ),
          ],
        ),
      ),
    );
  }
}
