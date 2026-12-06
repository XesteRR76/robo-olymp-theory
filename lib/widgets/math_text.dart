import 'package:material_ui/material_ui.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// Renders mixed Russian prose, `inline code`, **bold**, inline `$...$` LaTeX,
/// and block `$$...$$` LaTeX cleanly without overflowing small screens.
class MathText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;

  const MathText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ??
        Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45) ??
        const TextStyle(fontSize: 15, height: 1.45);
    final scheme = Theme.of(context).colorScheme;

    // Split into paragraphs separated by newlines, preserving block $$...$$
    final blocks = _splitDisplayBlocks(text);
    if (blocks.length == 1 && !blocks.first.isDisplay) {
      return _buildInlineParagraph(blocks.first.content, baseStyle, scheme);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: blocks.map((b) {
        if (b.isDisplay) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: _safeMath(
                  b.content,
                  baseStyle.copyWith(fontSize: (baseStyle.fontSize ?? 15) + 1.5),
                  MathStyle.display,
                ),
              ),
            ),
          );
        }
        if (b.content.trim().isEmpty) return const SizedBox(height: 4);
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _buildInlineParagraph(b.content, baseStyle, scheme),
        );
      }).toList(),
    );
  }

  Widget _buildInlineParagraph(
    String input,
    TextStyle baseStyle,
    ColorScheme scheme,
  ) {
    final spans = <InlineSpan>[];
    final tokenRegex = RegExp(r'\$([^\$]+)\$|`([^`]+)`|\*\*([^\*]+)\*\*');
    var last = 0;
    for (final m in tokenRegex.allMatches(input)) {
      if (m.start > last) {
        spans.add(TextSpan(text: input.substring(last, m.start), style: baseStyle));
      }
      if (m.group(1) != null) {
        final tex = m.group(1)!;
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _safeMath(tex, baseStyle, MathStyle.text),
            ),
          ),
        );
      } else if (m.group(2) != null) {
        spans.add(
          TextSpan(
            text: ' ${m.group(2)!} ',
            style: baseStyle.copyWith(
              fontFamily: 'DejaVuSansMono',
              fontSize: (baseStyle.fontSize ?? 15) - 1,
              backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
              color: scheme.primary,
            ),
          ),
        );
      } else if (m.group(3) != null) {
        spans.add(
          TextSpan(
            text: m.group(3)!,
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      }
      last = m.end;
    }
    if (last < input.length) {
      spans.add(TextSpan(text: input.substring(last), style: baseStyle));
    }

    return Text.rich(
      TextSpan(children: spans),
      textAlign: textAlign,
      softWrap: true,
    );
  }

  Widget _safeMath(String tex, TextStyle style, MathStyle mathStyle) {
    // Normalize Cyrillic inside \text{...} or simple subscripts safely
    final cleanTex = tex.trim();
    return Math.tex(
      cleanTex,
      mathStyle: mathStyle,
      textStyle: style,
      onErrorFallback: (err) => Text(
        cleanTex,
        style: style.copyWith(
          fontFamily: 'DejaVuSansMono',
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  List<_Block> _splitDisplayBlocks(String s) {
    final res = <_Block>[];
    final re = RegExp(r'\$\$([\s\S]*?)\$\$');
    var last = 0;
    for (final m in re.allMatches(s)) {
      if (m.start > last) {
        res.add(_Block(s.substring(last, m.start), false));
      }
      res.add(_Block(m.group(1) ?? '', true));
      last = m.end;
    }
    if (last < s.length) {
      res.add(_Block(s.substring(last), false));
    }
    return res;
  }
}

class _Block {
  final String content;
  final bool isDisplay;
  const _Block(this.content, this.isDisplay);
}

/// Standalone formula block card used in theory and handbook screens.
class LatexFormulaBox extends StatelessWidget {
  final String latex;
  final String? caption;

  const LatexFormulaBox({super.key, required this.latex, this.caption});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Math.tex(
              latex,
              mathStyle: MathStyle.display,
              textStyle: TextStyle(fontSize: 16, color: scheme.onSurface),
              onErrorFallback: (_) => SelectableText(
                latex,
                style: const TextStyle(fontFamily: 'DejaVuSansMono', fontSize: 14),
              ),
            ),
          ),
          if (caption != null && caption!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              caption!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
