import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/task_model.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  final List<Task> tasks;
  final Future<void> Function(int, bool) onToggleTask;
  final ValueChanged<int> onNavigateToTab;

  const HomeScreen({
    super.key,
    required this.tasks,
    required this.onToggleTask,
    required this.onNavigateToTab,
  });

  @override
  Widget build(BuildContext context) {
    final totalTasks = tasks.length;
    final completedTasks = tasks.where((task) => task.isDone).length;
    final totalHours = tasks.fold<double>(0, (sum, task) => sum + task.hours);
    final taskEntries = _dashboardTasks();

    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _HomeHeader(),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              label: 'Total Tasks',
                              value: '$totalTasks',
                              change: 'All tasks',
                              valueColor: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              label: 'Completed',
                              value: '$completedTasks',
                              change: 'Done',
                              valueColor: AppTheme.accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              label: 'Study Hrs',
                              value: '${totalHours.toStringAsFixed(1)}h',
                              change: 'Total',
                              valueColor: AppTheme.warning,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _SectionHeader(
                        title: "Today's Tasks",
                        actionLabel: 'View all',
                        onAction: () => onNavigateToTab(1),
                      ),
                      const SizedBox(height: 10),
                      _TodayTasks(
                        taskEntries: taskEntries,
                        onToggleTask: onToggleTask,
                        onAddTask: () => onNavigateToTab(1),
                      ),
                      const SizedBox(height: 22),
                      const Text('Quick Actions', style: AppTheme.subheading),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionCard(
                              title: 'Add Task',
                              icon: Icons.add_task_rounded,
                              color: AppTheme.primary,
                              onTap: () => onNavigateToTab(1),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionCard(
                              title: 'Open Notes',
                              icon: Icons.menu_book_rounded,
                              color: AppTheme.subjectEng,
                              onTap: () => onNavigateToTab(2),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionCard(
                              title: 'AI Assistant',
                              icon: Icons.smart_toy_rounded,
                              color: AppTheme.accent,
                              onTap: () => onNavigateToTab(3),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _SectionHeader(
                        title: 'Continue Reading',
                        actionLabel: 'Notes',
                        onAction: () => onNavigateToTab(2),
                      ),
                      const SizedBox(height: 10),
                      _NotesShortcuts(onOpenNotes: () => onNavigateToTab(2)),
                      const SizedBox(height: 22),
                      const Text('Weekly Progress', style: AppTheme.subheading),
                      const SizedBox(height: 10),
                      _WeeklyProgressChart(tasks: tasks),
                      const SizedBox(height: 22),
                      const _MotivationCard(),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<MapEntry<int, Task>> _dashboardTasks() {
    final entries = tasks.asMap().entries.toList()
      ..sort((a, b) {
        if (a.value.isDone != b.value.isDone) {
          return a.value.isDone ? 1 : -1;
        }

        final aDate = a.value.dueDate;
        final bDate = b.value.dueDate;
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        return aDate.compareTo(bDate);
      });

    return entries.take(5).toList();
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome back',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Stay consistent!',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],
        ),
        CircleAvatar(
          radius: 22,
          backgroundColor: AppTheme.primaryLight,
          child: const Text(
            'U',
            style: TextStyle(
              color: AppTheme.primary,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppTheme.subheading),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.primary,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 34),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            actionLabel,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _TodayTasks extends StatelessWidget {
  final List<MapEntry<int, Task>> taskEntries;
  final Future<void> Function(int, bool) onToggleTask;
  final VoidCallback onAddTask;

  const _TodayTasks({
    required this.taskEntries,
    required this.onToggleTask,
    required this.onAddTask,
  });

  @override
  Widget build(BuildContext context) {
    if (taskEntries.isEmpty) {
      return InkWell(
        onTap: onAddTask,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderColor, width: 0.5),
          ),
          child: const Row(
            children: [
              Icon(Icons.add_circle_outline_rounded, color: AppTheme.primary),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No tasks yet. Add your first study task.',
                  style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: taskEntries.map((entry) {
        return _CompactTaskCard(
          task: entry.value,
          onToggle: (value) => onToggleTask(entry.key, value),
        );
      }).toList(),
    );
  }
}

class _CompactTaskCard extends StatelessWidget {
  final Task task;
  final ValueChanged<bool> onToggle;

  const _CompactTaskCard({required this.task, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor, width: 0.5),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: Checkbox(
              value: task.isDone,
              onChanged: (value) => onToggle(value ?? false),
              activeColor: AppTheme.success,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              side: const BorderSide(color: AppTheme.borderColor, width: 1.4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: task.isDone ? AppTheme.textMuted : AppTheme.textDark,
                    decoration: task.isDone
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _taskMeta(task),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _PriorityDot(priority: task.priority),
        ],
      ),
    );
  }

  String _taskMeta(Task task) {
    final due = task.dueDate;
    final dueText = due == null ? 'No due date' : '${due.day}/${due.month}';
    return '${task.subject} - ${task.hours.toStringAsFixed(1)}h - $dueText';
  }
}

class _PriorityDot extends StatelessWidget {
  final String priority;

  const _PriorityDot({required this.priority});

  @override
  Widget build(BuildContext context) {
    final color = switch (priority.toLowerCase()) {
      'high' => AppTheme.accent,
      'medium' => AppTheme.warning,
      'low' => AppTheme.success,
      _ => AppTheme.textMuted,
    };

    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        height: 82,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderColor, width: 0.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotesShortcuts extends StatelessWidget {
  final VoidCallback onOpenNotes;

  const _NotesShortcuts({required this.onOpenNotes});

  static const _notes = [
    _NoteShortcut(
      title: 'OS Unit 3',
      subtitle: 'Operating System',
      icon: Icons.memory_rounded,
      color: AppTheme.primary,
    ),
    _NoteShortcut(
      title: 'ADA PYQs',
      subtitle: 'Algorithms',
      icon: Icons.account_tree_rounded,
      color: AppTheme.accent,
    ),
    _NoteShortcut(
      title: 'SE Unit 2',
      subtitle: 'Software Eng.',
      icon: Icons.design_services_rounded,
      color: AppTheme.success,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _notes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final note = _notes[index];

          return SizedBox(
            width: 154,
            child: InkWell(
              onTap: onOpenNotes,
              borderRadius: BorderRadius.circular(14),
              child: Ink(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderColor, width: 0.5),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: note.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(note.icon, color: note.color, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            note.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            note.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.textMuted,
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
      ),
    );
  }
}

class _WeeklyProgressChart extends StatelessWidget {
  final List<Task> tasks;

  const _WeeklyProgressChart({required this.tasks});

  @override
  Widget build(BuildContext context) {
    final values = _weeklyCompletedHours();
    final maxValue = values.fold<double>(0, (max, value) {
      return value > max ? value : max;
    });

    return Container(
      height: 190,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor, width: 0.5),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxValue <= 0 ? 4 : maxValue + 1,
          minY: 0,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppTheme.borderColor, strokeWidth: 0.8),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                  final index = value.toInt();
                  if (index < 0 || index >= days.length) {
                    return const SizedBox.shrink();
                  }

                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      days[index],
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(enabled: false),
          barGroups: List.generate(values.length, (index) {
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: values[index],
                  width: 14,
                  borderRadius: BorderRadius.circular(5),
                  color: values[index] > 0
                      ? AppTheme.primary
                      : AppTheme.primaryLight,
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  List<double> _weeklyCompletedHours() {
    final now = DateTime.now();
    final weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final values = List<double>.filled(7, 0);

    for (final task in tasks) {
      if (!task.isDone || task.dueDate == null) continue;

      final dueDate = task.dueDate!;
      final normalized = DateTime(dueDate.year, dueDate.month, dueDate.day);
      final dayOffset = normalized.difference(weekStart).inDays;
      if (dayOffset < 0 || dayOffset > 6) continue;

      values[dayOffset] += task.hours;
    }

    return values;
  }
}

class _MotivationCard extends StatelessWidget {
  const _MotivationCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor, width: 0.5),
      ),
      child: const Row(
        children: [
          Icon(Icons.auto_awesome_rounded, color: AppTheme.primary, size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Small progress every day adds up.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String change;
  final Color valueColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.change,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            change,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9, color: AppTheme.success),
          ),
        ],
      ),
    );
  }
}

class _NoteShortcut {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _NoteShortcut({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}
