import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(tasksProvider);
    final progressAsync = ref.watch(progressProvider);
    final settings = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final totalBankTasks = tasksAsync.asData?.value.length ?? 320;

    return progressAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Ошибка загрузки прогресса: $err')),
      data: (progress) {
        final dueCount = progress.dueReviews.length;
        final weak = progress.weakestTopics.take(4).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!settings.diagnosticCompleted &&
                      !settings.diagnosticPromptDismissed)
                    _DiagnosticBanner(
                      onStart: () =>
                          ref.read(activeNavIndexProvider.notifier).setIndex(1),
                      onDismiss: () => ref
                          .read(settingsProvider.notifier)
                          .dismissDiagnosticPrompt(),
                    ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '11 класс • СПб, Центральный р-н • ВсОШ 2026/27',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Chip(
                                avatar: const Icon(Icons.verified_outlined, size: 16),
                                label: Text(progress.readinessLevelLabel),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'RoboOlymp Theory',
                            style: textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Офлайн-подготовка к теоретическому туру районного этапа по информатике (профиль «Робототехника», Arduino C++). База составлена по реальным комплектам СПб и Москвы 2021–2026 и рекомендациям ЦПМК 2026/27.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _StatMetric(
                                label: 'Решено уникальных',
                                value: '${progress.uniqueSolvedCount} / $totalBankTasks',
                                icon: Icons.task_alt_outlined,
                                color: scheme.primary,
                              ),
                              _StatMetric(
                                label: 'Точность ответов',
                                value:
                                    '${progress.overallAccuracyPct.toStringAsFixed(1)}%',
                                icon: Icons.analytics_outlined,
                                color: const Color(0xFF10B981),
                              ),
                              _StatMetric(
                                label: 'К повторению (SM-2)',
                                value: '$dueCount',
                                icon: Icons.replay_circle_filled_outlined,
                                color: dueCount > 0
                                    ? const Color(0xFFF59E0B)
                                    : scheme.secondary,
                              ),
                              _StatMetric(
                                label: 'Пробных туров',
                                value: '${progress.mockExams.length}',
                                icon: Icons.timer_outlined,
                                color: scheme.tertiary,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Быстрый старт и разделы',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 820
                          ? 3
                          : (constraints.maxWidth >= 520 ? 2 : 1);
                      final actions = [
                        _QuickNavItem(
                          index: 1,
                          title: 'Диагностика знаний',
                          subtitle:
                              '24 задачи по 8 темам, выявление пробелов и личный план',
                          icon: Icons.fact_check_outlined,
                          accent: scheme.primary,
                        ),
                        _QuickNavItem(
                          index: 2,
                          title: 'Изучение теории',
                          subtitle:
                              'От нуля к олимпиаде, формулы TeX, схемы и мини-тесты',
                          icon: Icons.menu_book_outlined,
                          accent: const Color(0xFF0EA5E9),
                        ),
                        _QuickNavItem(
                          index: 3,
                          title: 'Банк задач и генератор',
                          subtitle:
                              '$totalBankTasks задач (СПб, Москва, РЭ) + бесконечный генератор',
                          icon: Icons.inventory_2_outlined,
                          accent: const Color(0xFF10B981),
                        ),
                        _QuickNavItem(
                          index: 4,
                          title: '10 интерактивных симуляторов',
                          subtitle:
                              'Цепи МНА, АЦП, PWM, редукторы, дифф. робот, ПИД, АКБ',
                          icon: Icons.science_outlined,
                          accent: const Color(0xFF8B5CF6),
                        ),
                        _QuickNavItem(
                          index: 5,
                          title: 'Пробная олимпиада (120 мин)',
                          subtitle:
                              'Форматы СПб и Москвы 2025/26 с таймером и авторазбором',
                          icon: Icons.emoji_events_outlined,
                          accent: const Color(0xFFF59E0B),
                        ),
                        _QuickNavItem(
                          index: 6,
                          title: 'Работа над ошибками',
                          subtitle: dueCount > 0
                              ? '$dueCount задач ждут повторения + 6 режимов'
                              : '6 адаптивных тренировок на слабые темы',
                          icon: Icons.build_circle_outlined,
                          accent: scheme.error,
                        ),
                      ];

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: actions.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: 108,
                        ),
                        itemBuilder: (ctx, idx) {
                          final item = actions[idx];
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => ref
                                .read(activeNavIndexProvider.notifier)
                                .setIndex(item.index),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: item.accent.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(item.icon, color: item.accent),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            item.subtitle,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Приоритетные темы',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => ref
                                          .read(activeNavIndexProvider.notifier)
                                          .setIndex(8),
                                      child: const Text('Вся статистика'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ...weak.map((stat) {
                                  final pct = stat.totalAttempts == 0
                                      ? 0.0
                                      : stat.accuracy / 100.0;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              stat.topic.icon,
                                              size: 18,
                                              color: scheme.primary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                stat.topic.titleRu,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.bodyMedium
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                stat.totalAttempts == 0
                                                    ? 'ВсОШ: ${stat.topic.olympiadFrequencyPct}%'
                                                    : '${stat.accuracy.toStringAsFixed(0)}% (${stat.correctAttempts}/${stat.totalAttempts})',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.labelMedium
                                                    ?.copyWith(
                                                  color: scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        LinearProgressIndicator(
                                          value: pct.clamp(0.0, 1.0),
                                          minHeight: 7,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: () => ref
                                          .read(activeNavIndexProvider.notifier)
                                          .setIndex(6),
                                      icon: const Icon(Icons.play_arrow_outlined),
                                      label: Text(
                                        weak.isNotEmpty
                                            ? 'Рекомендация: ${weak.first.topic.shortTitleRu}'
                                            : 'Начать тренировку',
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => ref
                                          .read(activeNavIndexProvider.notifier)
                                          .setIndex(7),
                                      icon: const Icon(Icons.functions_outlined),
                                      label: const Text('Шпаргалка и распиновки'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _CrashPlanCard(
                    onOpenTheory: () =>
                        ref.read(activeNavIndexProvider.notifier).setIndex(2),
                    onOpenMock: () =>
                        ref.read(activeNavIndexProvider.notifier).setIndex(5),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DiagnosticBanner extends StatelessWidget {
  final VoidCallback onStart;
  final VoidCallback onDismiss;

  const _DiagnosticBanner({
    required this.onStart,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer.withValues(alpha: 0.7),
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.tips_and_updates_outlined, color: scheme.secondary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Рекомендуем начать с входной диагностики (15–20 мин)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Диагностика проверит все 8 разделов робототехники (от закона Ома до Arduino C++ и ПИД) и покажет ваши слабые темы. Она не является официальным прогнозом проходного балла.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                TextButton(onPressed: onDismiss, child: const Text('Скрыть')),
                FilledButton(
                  onPressed: onStart,
                  child: const Text('Пройти диагностику'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 165),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickNavItem {
  final int index;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;

  const _QuickNavItem({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });
}

class _CrashPlanCard extends StatelessWidget {
  final VoidCallback onOpenTheory;
  final VoidCallback onOpenMock;

  const _CrashPlanCard({
    required this.onOpenTheory,
    required this.onOpenMock,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.bolt_outlined),
        title: Text(
          'Ускоренная подготовка перед олимпиадой (за 24 часа и за 2 дня)',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: const Text(
          'Сфокусирована на ядре СПб (85–90% баллов): Arduino C++, механика, одометрия, цепи',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          const Divider(),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'План «За 24 часа»:\n'
              '• Блок 1 (2 ч): Arduino & C++ (100% наборов СПб) — битовые операции, millis/PWM, разбор циклов и массивов.\n'
              '• Блок 2 (2 ч): Механика + мобильные роботы (89% наборов) — RPM↔v, энкодеры, дуги окружности и радиус разворота.\n'
              '• Блок 3 (1.5 ч): Электротехника (78% наборов) — делитель напряжения, резистор для LED, L298N и законы Ома/Кирхгофа.\n'
              '• Блок 4 (2 ч): 1 полный пробник формата СПб (120 мин) + разбор всех ошибок.',
            ),
          ),
          const SizedBox(height: 10),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'План «За 2 дня»:\n'
              '• День 1: Входная диагностика -> Теория и базовые/районные задачи по 4 главным темам -> Симуляторы Цепей, Редукторов и Дифф. робота.\n'
              '• День 2: Датчики (HC-SR04, медиана, погрешности ЦПМК TA), ПИД-симулятор, 1–2 пробные олимпиады (СПб + Москва) и работа над ошибками SM-2.',
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onOpenTheory,
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('Перейти к теории по приоритету'),
              ),
              FilledButton.tonalIcon(
                onPressed: onOpenMock,
                icon: const Icon(Icons.timer_outlined),
                label: const Text('Запустить пробный тур 120 мин'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
