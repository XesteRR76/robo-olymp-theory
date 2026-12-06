import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task_item.dart';
import '../models/topic.dart';
import '../providers/app_providers.dart';
import '../services/task_generator.dart';
import '../widgets/task_player_widget.dart';

class TaskBankScreen extends ConsumerStatefulWidget {
  const TaskBankScreen({super.key});

  @override
  ConsumerState<TaskBankScreen> createState() => _TaskBankScreenState();
}

class _TaskBankScreenState extends ConsumerState<TaskBankScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _searchCtrl = TextEditingController();
  TopicId? _topicFilter;
  DifficultyLevel? _diffFilter;
  String _regionFilter = 'Все';
  TaskType? _typeFilter;
  bool _bookmarksOnly = false;
  TaskItem? _selectedTask;

  // Generator state
  GeneratorTemplate _genTemplate = GeneratorTemplate.voltageDivider;
  final _seedCtrl = TextEditingController(text: '202611');
  late TaskItem _generatedTask;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _generatedTask = ParametricTaskGenerator.generate(_genTemplate, 202611);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    _seedCtrl.dispose();
    super.dispose();
  }

  void _regenerate({bool randomSeed = false}) {
    var seed = int.tryParse(_seedCtrl.text.trim()) ?? 202611;
    if (randomSeed) {
      seed = math.Random().nextInt(900000) + 100000;
      _seedCtrl.text = '$seed';
    }
    setState(() {
      _generatedTask = ParametricTaskGenerator.generate(_genTemplate, seed);
    });
  }

  bool _matchesRegion(TaskItem t, String region) {
    if (region == 'Все') return true;
    if (region == 'СПб') {
      return t.region.contains('СПб') || t.source.contains('СПб');
    }
    if (region == 'Москва') {
      return t.region.contains('Москва') || t.source.contains('Москва');
    }
    if (region == 'РЭ / ЗЭ ВсОШ') {
      return t.region.contains('РЭ') ||
          t.region.contains('ЗЭ') ||
          t.difficulty == DifficultyLevel.olympiadPlus;
    }
    if (region == 'ЦПМК / Методика') {
      return t.source.contains('ЦПМК') || t.region.contains('РФ');
    }
    if (region == 'Авторские') {
      return t.source.toLowerCase().contains('авторск') ||
          t.region.toLowerCase().contains('авторск');
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksProvider);
    final progress = ref.watch(progressProvider).asData?.value;
    final bookmarks = progress?.bookmarks ?? const <String>{};
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Material(
          color: scheme.surface,
          child: TabBar(
            controller: _tabs,
            tabs: [
              Tab(
                icon: const Icon(Icons.inventory_2_outlined),
                text:
                    'Банк задач (${tasksAsync.asData?.value.length ?? 320})',
              ),
              const Tab(
                icon: Icon(Icons.auto_awesome_outlined),
                text: 'Генератор по шаблонам',
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              tasksAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Ошибка загрузки: $e')),
                data: (allTasks) {
                  final q = _searchCtrl.text.trim().toLowerCase();
                  final filtered = allTasks.where((t) {
                    if (_topicFilter != null && t.topic != _topicFilter) {
                      return false;
                    }
                    if (_diffFilter != null && t.difficulty != _diffFilter) {
                      return false;
                    }
                    if (!_matchesRegion(t, _regionFilter)) return false;
                    if (_typeFilter != null && t.type != _typeFilter) {
                      return false;
                    }
                    if (_bookmarksOnly && !bookmarks.contains(t.id)) {
                      return false;
                    }
                    if (q.isNotEmpty) {
                      final hit = t.condition.toLowerCase().contains(q) ||
                          t.source.toLowerCase().contains(q) ||
                          t.id.toLowerCase().contains(q);
                      if (!hit) return false;
                    }
                    return true;
                  }).toList();

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 960;

                      if (!isWide && _selectedTask != null) {
                        final idx = filtered.indexOf(_selectedTask!);
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                              child: Row(
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        setState(() => _selectedTask = null),
                                    icon: const Icon(Icons.arrow_back),
                                    label: const Text('К списку'),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'В избранное',
                                    onPressed: () => ref
                                        .read(progressProvider.notifier)
                                        .toggleBookmark(_selectedTask!.id),
                                    icon: Icon(
                                      bookmarks.contains(_selectedTask!.id)
                                          ? Icons.bookmark
                                          : Icons.bookmark_border,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(14),
                                child: TaskPlayerWidget(
                                  task: _selectedTask!,
                                  onNextTask: (idx >= 0 &&
                                          idx + 1 < filtered.length)
                                      ? () => setState(() {
                                            _selectedTask = filtered[idx + 1];
                                          })
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        );
                      }

                      final listPane = Column(
                        children: [
                          _buildFilterBar(filtered.length, allTasks.length),
                          Expanded(
                            child: filtered.isEmpty
                                ? const Center(
                                    child: Text(
                                      'Задачи по выбранным фильтрам не найдены.',
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    itemCount: filtered.length,
                                    itemBuilder: (ctx, i) {
                                      final t = filtered[i];
                                      final selected = _selectedTask?.id == t.id;
                                      final isBookmarked =
                                          bookmarks.contains(t.id);
                                      return Card(
                                        color: selected
                                            ? scheme.primaryContainer
                                                .withValues(alpha: 0.45)
                                            : null,
                                        margin: const EdgeInsets.only(bottom: 8),
                                        child: ListTile(
                                          onTap: () =>
                                              setState(() => _selectedTask = t),
                                          leading: CircleAvatar(
                                            radius: 17,
                                            backgroundColor: t.difficulty
                                                .badgeColor(scheme)
                                                .withValues(alpha: 0.16),
                                            child: Icon(
                                              t.topic.icon,
                                              size: 18,
                                              color:
                                                  t.difficulty.badgeColor(scheme),
                                            ),
                                          ),
                                          title: Text(
                                            t.condition,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.bodyMedium?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          subtitle: Text(
                                            '${t.topic.shortTitleRu} • ${t.difficulty.titleRu} • ${t.source}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.bodySmall,
                                          ),
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (isBookmarked)
                                                Icon(
                                                  Icons.bookmark,
                                                  size: 16,
                                                  color: scheme.primary,
                                                ),
                                              const Icon(Icons.chevron_right),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );

                      if (!isWide) return listPane;

                      final activeTask = _selectedTask ??
                          (filtered.isNotEmpty ? filtered.first : null);
                      final activeIdx =
                          activeTask == null ? -1 : filtered.indexOf(activeTask);

                      return Row(
                        children: [
                          SizedBox(width: 400, child: listPane),
                          const VerticalDivider(width: 1),
                          Expanded(
                            child: activeTask == null
                                ? const Center(
                                    child: Text('Выберите задачу слева.'),
                                  )
                                : SingleChildScrollView(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        IconButton.filledTonal(
                                          tooltip: 'Добавить в избранное',
                                          onPressed: () => ref
                                              .read(progressProvider.notifier)
                                              .toggleBookmark(activeTask.id),
                                          icon: Icon(
                                            bookmarks.contains(activeTask.id)
                                                ? Icons.bookmark
                                                : Icons.bookmark_border,
                                          ),
                                        ),
                                        TaskPlayerWidget(
                                          task: activeTask,
                                          onNextTask: (activeIdx >= 0 &&
                                                  activeIdx + 1 <
                                                      filtered.length)
                                              ? () => setState(() {
                                                    _selectedTask =
                                                        filtered[activeIdx + 1];
                                                  })
                                              : null,
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),

              // Tab 2: Generator
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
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
                                  'Параметрический генератор олимпиадных задач',
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Создаёт неограниченное количество расчётных задач с точным воспроизведением по числовому seed и подробным пошаговым решением.',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 320,
                                      child: DropdownButtonFormField<
                                          GeneratorTemplate>(
                                        initialValue: _genTemplate,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Шаблон задачи',
                                        ),
                                        items: GeneratorTemplate.values
                                            .map(
                                              (g) => DropdownMenuItem(
                                                value: g,
                                                child: Text(
                                                  g.titleRu,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (v) {
                                          if (v == null) return;
                                          _genTemplate = v;
                                          _regenerate();
                                        },
                                      ),
                                    ),
                                    SizedBox(
                                      width: 150,
                                      child: TextField(
                                        controller: _seedCtrl,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Seed (код)',
                                        ),
                                      ),
                                    ),
                                    FilledButton.icon(
                                      onPressed: () =>
                                          _regenerate(randomSeed: false),
                                      icon: const Icon(Icons.replay),
                                      label: const Text('По seed'),
                                    ),
                                    FilledButton.tonalIcon(
                                      onPressed: () =>
                                          _regenerate(randomSeed: true),
                                      icon: const Icon(Icons.casino_outlined),
                                      label: const Text('Новая случайная'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TaskPlayerWidget(
                          task: _generatedTask,
                          onNextTask: () => _regenerate(randomSeed: true),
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
  }

  Widget _buildFilterBar(int shown, int total) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Поиск по условию, ID или источнику...',
              isDense: true,
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 185,
                child: DropdownButtonFormField<TopicId?>(
                  initialValue: _topicFilter,
                  isDense: true,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Тема'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Все темы')),
                    ...TopicId.values.map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text(t.shortTitleRu,
                            overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _topicFilter = v),
                ),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<DifficultyLevel?>(
                  initialValue: _diffFilter,
                  isDense: true,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Уровень'),
                  items: [
                    const DropdownMenuItem(
                        value: null, child: Text('Все уровни')),
                    ...DifficultyLevel.values.map(
                      (d) => DropdownMenuItem(
                        value: d,
                        child: Text(d.titleRu, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _diffFilter = v),
                ),
              ),
              SizedBox(
                width: 165,
                child: DropdownButtonFormField<String>(
                  initialValue: _regionFilter,
                  isDense: true,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Источник'),
                  items: const [
                    DropdownMenuItem(value: 'Все', child: Text('Все источники')),
                    DropdownMenuItem(value: 'СПб', child: Text('СПб')),
                    DropdownMenuItem(value: 'Москва', child: Text('Москва')),
                    DropdownMenuItem(
                        value: 'РЭ / ЗЭ ВсОШ', child: Text('РЭ / ЗЭ ВсОШ')),
                    DropdownMenuItem(
                        value: 'ЦПМК / Методика', child: Text('ЦПМК 26/27')),
                    DropdownMenuItem(
                        value: 'Авторские', child: Text('Авторские')),
                  ],
                  onChanged: (v) =>
                      setState(() => _regionFilter = v ?? 'Все'),
                ),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<TaskType?>(
                  initialValue: _typeFilter,
                  isDense: true,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Тип'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Любой тип')),
                    ...TaskType.values.map(
                      (tp) => DropdownMenuItem(
                        value: tp,
                        child: Text(tp.titleRu, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _typeFilter = v),
                ),
              ),
              FilterChip(
                label: const Text('Избранное'),
                selected: _bookmarksOnly,
                onSelected: (v) => setState(() => _bookmarksOnly = v),
              ),
              Text(
                'Найдено: $shown / $total',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
