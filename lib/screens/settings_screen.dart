import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../providers/app_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Сбросить весь прогресс?'),
        content: const Text(
          'Будут удалены история попыток, очередь интервального повторения SM-2, избранное и сохранённые результаты пробных олимпиад.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(progressProvider.notifier).resetAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Локальный прогресс очищен.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final compilerAsync = ref.watch(compilerProbeProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    String compilerLabel;
    if (Platform.isAndroid || Platform.isIOS) {
      compilerLabel =
          'Android: нативный запуск g++ недоступен (ограничение ОС). Доступен разбор кода и проверка ответов.';
    } else {
      compilerLabel = compilerAsync.when(
        loading: () => 'Проверка PATH...',
        error: (_, _) => 'Не удалось проверить компилятор.',
        data: (bin) => bin != null
            ? 'Найден локальный компилятор: $bin (выполняет реальный Arduino C++ код в изолированной временной папке).'
            : 'Компилятор g++/clang++ не найден в PATH. Установите gcc/g++ для запуска C++-примеров.',
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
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
                        'Внешний вид и доступность',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Тема оформления:'),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'system',
                            icon: Icon(Icons.brightness_auto_outlined),
                            label: Text('Системная'),
                          ),
                          ButtonSegment(
                            value: 'light',
                            icon: Icon(Icons.light_mode_outlined),
                            label: Text('Светлая'),
                          ),
                          ButtonSegment(
                            value: 'dark',
                            icon: Icon(Icons.dark_mode_outlined),
                            label: Text('Тёмная'),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (s) {
                          if (s.isNotEmpty) notifier.setThemeMode(s.first);
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Масштаб текста интерфейса'),
                          Text(
                            '${(settings.textScale * 100).round()}%',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      Slider(
                        value: settings.textScale,
                        min: 0.85,
                        max: 1.30,
                        divisions: 9,
                        onChanged: notifier.setTextScale,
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
                        'Параметры пробной олимпиады и C++ среды',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text('Длительность пробного тура по умолчанию:'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [60, 90, 120, 150]
                            .map(
                              (m) => ChoiceChip(
                                label: Text('$m мин'),
                                selected: settings.defaultExamMinutes == m,
                                onSelected: (_) =>
                                    notifier.setDefaultExamMinutes(m),
                              ),
                            )
                            .toList(),
                      ),
                      const Divider(height: 24),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.terminal_outlined,
                            color: scheme.primary),
                        title: const Text('Локальный компилятор Arduino C++'),
                        subtitle: Text(compilerLabel),
                        trailing: IconButton(
                          tooltip: 'Перепроверить',
                          onPressed: () => ref.invalidate(compilerProbeProvider),
                          icon: const Icon(Icons.refresh),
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
                        'Офлайн-работа, источники и данные',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '• Приложение полностью автономно после установки: не использует интернет, аккаунты, аналитику или внешние серверы.\n'
                        '• База знаний и 320 задач опираются на открытые архивы ВсОШ Санкт-Петербурга (Академия талантов, 2021–2026), Москвы (МФТИ / ЦПМ / Мосробототехника) и Методические рекомендации ЦПМК 2026/27.\n'
                        '• Авторские и тренировочные задачи помечены явно и не выдаются за официальные комплекты.',
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: scheme.error,
                        ),
                        onPressed: () => _confirmReset(context, ref),
                        icon: const Icon(Icons.delete_forever_outlined),
                        label: const Text('Сбросить статистику и историю (SQLite)'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
