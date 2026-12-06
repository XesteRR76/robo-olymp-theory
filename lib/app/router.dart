import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../screens/diagnostic_screen.dart';
import '../screens/handbook_screen.dart';
import '../screens/home_screen.dart';
import '../screens/mock_exam_screen.dart';
import '../screens/review_mistakes_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/simulators_screen.dart';
import '../screens/stats_screen.dart';
import '../screens/task_bank_screen.dart';
import '../screens/theory_screen.dart';
import '../widgets/engineering_tools_panel.dart';

class AppSection {
  final int index;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const AppSection({
    required this.index,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

const appSections = <AppSection>[
  AppSection(
    index: 0,
    label: 'Главная',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
  ),
  AppSection(
    index: 1,
    label: 'Диагностика',
    icon: Icons.fact_check_outlined,
    selectedIcon: Icons.fact_check,
  ),
  AppSection(
    index: 2,
    label: 'Теория',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book,
  ),
  AppSection(
    index: 3,
    label: 'Задачи',
    icon: Icons.inventory_2_outlined,
    selectedIcon: Icons.inventory_2,
  ),
  AppSection(
    index: 4,
    label: 'Симуляторы',
    icon: Icons.science_outlined,
    selectedIcon: Icons.science,
  ),
  AppSection(
    index: 5,
    label: 'Пробный тур',
    icon: Icons.emoji_events_outlined,
    selectedIcon: Icons.emoji_events,
  ),
  AppSection(
    index: 6,
    label: 'Ошибки',
    icon: Icons.build_circle_outlined,
    selectedIcon: Icons.build_circle,
  ),
  AppSection(
    index: 7,
    label: 'Шпаргалки',
    icon: Icons.functions_outlined,
    selectedIcon: Icons.functions,
  ),
  AppSection(
    index: 8,
    label: 'Статистика',
    icon: Icons.bar_chart_outlined,
    selectedIcon: Icons.bar_chart,
  ),
  AppSection(
    index: 9,
    label: 'Настройки',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
  ),
];

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _showToolsPane = false;

  Widget _buildBody(int index) => switch (index) {
    0 => const HomeScreen(),
    1 => const DiagnosticScreen(),
    2 => const TheoryScreen(),
    3 => const TaskBankScreen(),
    4 => const SimulatorsScreen(),
    5 => const MockExamScreen(),
    6 => const ReviewMistakesScreen(),
    7 => const HandbookScreen(),
    8 => const StatsScreen(),
    _ => const SettingsScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final activeIdx = ref.watch(activeNavIndexProvider);
    final scheme = Theme.of(context).colorScheme;
    final currentSection = appSections[activeIdx.clamp(0, appSections.length - 1)];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;
        final isExpandedRail = constraints.maxWidth >= 1320;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              isDesktop
                  ? 'RoboOlymp Theory — ${currentSection.label}'
                  : currentSection.label,
            ),
            actions: [
              IconButton(
                tooltip: 'Инженерный калькулятор и черновик',
                onPressed: () {
                  if (isDesktop) {
                    setState(() => _showToolsPane = !_showToolsPane);
                  } else {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const SizedBox(
                        height: 520,
                        child: EngineeringToolsPanel(),
                      ),
                    );
                  }
                },
                icon: Icon(
                  _showToolsPane && isDesktop
                      ? Icons.calculate
                      : Icons.calculate_outlined,
                ),
              ),
              if (!isDesktop)
                PopupMenuButton<int>(
                  tooltip: 'Все разделы',
                  icon: const Icon(Icons.apps_outlined),
                  onSelected: (i) =>
                      ref.read(activeNavIndexProvider.notifier).setIndex(i),
                  itemBuilder: (_) => appSections
                      .map(
                        (s) => PopupMenuItem<int>(
                          value: s.index,
                          child: Row(
                            children: [
                              Icon(
                                s.index == activeIdx ? s.selectedIcon : s.icon,
                                size: 18,
                                color: s.index == activeIdx
                                    ? scheme.primary
                                    : null,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                s.label,
                                style: TextStyle(
                                  fontWeight: s.index == activeIdx
                                      ? FontWeight.w700
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
          drawer: isDesktop
              ? null
              : Drawer(
                  child: SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'RoboOlymp Theory',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                'ВсОШ • Робототехника • 11 кл.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        const Divider(),
                        ...appSections.map(
                          (s) => ListTile(
                            selected: s.index == activeIdx,
                            leading: Icon(
                              s.index == activeIdx ? s.selectedIcon : s.icon,
                            ),
                            title: Text(s.label),
                            onTap: () {
                              Navigator.of(context).pop();
                              ref
                                  .read(activeNavIndexProvider.notifier)
                                  .setIndex(s.index);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          body: Row(
            children: [
              if (isDesktop)
                SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - kToolbarHeight,
                    ),
                    child: IntrinsicHeight(
                      child: NavigationRail(
                        extended: isExpandedRail,
                        selectedIndex: activeIdx,
                        onDestinationSelected: (i) => ref
                            .read(activeNavIndexProvider.notifier)
                            .setIndex(i),
                        labelType: isExpandedRail
                            ? NavigationRailLabelType.none
                            : NavigationRailLabelType.all,
                        destinations: appSections
                            .map(
                              (s) => NavigationRailDestination(
                                icon: Icon(s.icon),
                                selectedIcon: Icon(s.selectedIcon),
                                label: Text(s.label),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                ),
              if (isDesktop) const VerticalDivider(width: 1),
              Expanded(child: _buildBody(activeIdx)),
              if (isDesktop && _showToolsPane) ...[
                const VerticalDivider(width: 1),
                const SizedBox(
                  width: 360,
                  child: EngineeringToolsPanel(),
                ),
              ],
            ],
          ),
          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: switch (activeIdx) {
                    0 => 0,
                    2 => 1,
                    3 => 2,
                    4 => 3,
                    _ => 4,
                  },
                  onDestinationSelected: (barIdx) {
                    if (barIdx < 4) {
                      const mapped = [0, 2, 3, 4];
                      ref
                          .read(activeNavIndexProvider.notifier)
                          .setIndex(mapped[barIdx]);
                    } else {
                      _showMoreSectionsSheet(context, activeIdx);
                    }
                  },
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: 'Главная',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book),
                      label: 'Теория',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(Icons.inventory_2),
                      label: 'Задачи',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.science_outlined),
                      selectedIcon: Icon(Icons.science),
                      label: 'Симул.',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.grid_view_outlined),
                      selectedIcon: Icon(Icons.grid_view),
                      label: 'Ещё',
                    ),
                  ],
                ),
        );
      },
    );
  }

  void _showMoreSectionsSheet(BuildContext context, int activeIdx) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: appSections
              .map(
                (s) => ListTile(
                  selected: s.index == activeIdx,
                  leading: Icon(s.index == activeIdx ? s.selectedIcon : s.icon),
                  title: Text(s.label),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    ref.read(activeNavIndexProvider.notifier).setIndex(s.index);
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
