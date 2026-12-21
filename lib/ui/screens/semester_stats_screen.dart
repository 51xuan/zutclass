import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/schedule_adjustment.dart';
import '../../core/models/semester_stats.dart';
import '../../core/state/app_controller.dart';
import '../widgets/glass_card.dart';

/// Combined hub for:
/// 1. Semester Timetable Analytics (early-8 count, busiest day, top building)
/// 2. Statutory Holiday Swaps & Makeup Days (调休补课)
/// 3. Multi-Semester Schedule Archives (多学期课表存档)
class SemesterToolsScreen extends StatefulWidget {
  const SemesterToolsScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<SemesterToolsScreen> createState() => _SemesterToolsScreenState();
}

class _SemesterToolsScreenState extends State<SemesterToolsScreen> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    return Scaffold(
      appBar: AppBar(title: const Text('学期工具箱')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('学期统计')),
                ButtonSegment(value: 1, label: Text('调休补课')),
                ButtonSegment(value: 2, label: Text('学期存档')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: switch (_tab) {
              0 => _buildStatsTab(context, controller),
              1 => _buildAdjustmentsTab(context, controller),
              _ => _buildArchivesTab(context, controller),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatsTab(BuildContext context, AppController controller) {
    final stats = SemesterStats.compute(controller.courses);
    final scheme = Theme.of(context).colorScheme;
    final maxDay = stats.weekdaySessions.fold<int>(1, math.max);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: [
            _StatTile(
              label: '本学期课程',
              value: '${stats.uniqueCourses} 门',
              sub: '共 ${stats.totalSessions} 次课',
              icon: Icons.menu_book_outlined,
            ),
            _StatTile(
              label: '早八次数',
              value: '${stats.earlyEightCount} 次',
              sub: stats.earlyEightCount == 0 ? '完美避开早八！' : '早起冲鸭',
              icon: Icons.alarm_rounded,
            ),
            _StatTile(
              label: '最忙一天',
              value: weekdayFullNames[stats.busiestWeekday - 1],
              sub: '周课时最密集',
              icon: Icons.local_fire_department_outlined,
            ),
            _StatTile(
              label: '最常去教学楼',
              value: stats.topBuilding,
              sub: stats.totalCredits > 0
                  ? '已统计 ${stats.totalCredits.toStringAsFixed(1)} 学分'
                  : controller.campus.label,
              icon: Icons.location_city_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),
        GlassCard(
          enableBlur: controller.glassEffect,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '周一至周日总课次分布',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 140,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${stats.weekdaySessions[i]}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 22,
                              height: math.max(
                                8,
                                92 * (stats.weekdaySessions[i] / maxDay),
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(
                                  alpha: i == stats.busiestWeekday - 1
                                      ? 0.92
                                      : 0.38,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              weekdayShortNames[i],
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAdjustmentsTab(BuildContext context, AppController controller) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        GlassCard(
          enableBlur: controller.glassEffect,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '法定节假日调休与补课',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                '例如国庆/五一调休“周六补周三的课”或“某天全天放假停课”，设置后「今日日程」和倒计时会自动按调休后的课表显示。',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _openAddAdjustmentDialog(context, controller),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('新增调休 / 停课安排'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (controller.adjustments.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('暂无调休安排，遇到法定调休时点上方一键添加即可')),
          )
        else
          for (final adj in controller.adjustments) ...[
            Card(
              child: ListTile(
                leading: Icon(
                  adj.kind == AdjustmentKind.holidayOff
                      ? Icons.beach_access_rounded
                      : Icons.swap_horiz_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(
                  adj.dateKey,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(adj.summary),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => controller.deleteAdjustment(adj.dateKey),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Widget _buildArchivesTab(BuildContext context, AppController controller) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        GlassCard(
          enableBlur: controller.glassEffect,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '多学期课表存档',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                '当前课表共有 ${controller.courses.length} 条记录。换新学期导入前可以先存个档，随时一键切换回顾历年课表。',
                style: const TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _openSaveArchiveDialog(context, controller),
                icon: const Icon(Icons.archive_outlined, size: 18),
                label: const Text('将当前课表另存为学期存档'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (controller.archives.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('还没有保存过历史学期存档')),
          )
        else
          for (final arc in controller.archives) ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.folder_special_outlined),
                title: Text(
                  arc.name,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${arc.courses.length} 条课程 · 开学 ${DateFormat('yyyy-MM-dd').format(arc.semesterStart)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () async {
                        await controller.loadArchive(arc);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('已切换到存档「${arc.name}」')),
                          );
                        }
                      },
                      child: const Text('切换'),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      onPressed: () => controller.deleteArchive(arc.id),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Future<void> _openAddAdjustmentDialog(
    BuildContext context,
    AppController controller,
  ) async {
    var date = DateTime.now();
    var kind = AdjustmentKind.swapWeekday;
    var targetDay = 3;
    final noteCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('添加调休 / 停课'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('日期：${ScheduleAdjustment.keyOf(date)}'),
                trailing: const Icon(Icons.calendar_today_rounded),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: date,
                    firstDate: DateTime(2025),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) setLocal(() => date = picked);
                },
              ),
              SegmentedButton<AdjustmentKind>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: AdjustmentKind.swapWeekday,
                    label: Text('补课(按周几)'),
                  ),
                  ButtonSegment(
                    value: AdjustmentKind.holidayOff,
                    label: Text('放假停课'),
                  ),
                ],
                selected: {kind},
                onSelectionChanged: (s) => setLocal(() => kind = s.first),
              ),
              if (kind == AdjustmentKind.swapWeekday) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: targetDay,
                  decoration: const InputDecoration(labelText: '按哪一天的课表上课？'),
                  items: [
                    for (var d = 1; d <= 7; d++)
                      DropdownMenuItem(
                        value: d,
                        child: Text(weekdayFullNames[d - 1]),
                      ),
                  ],
                  onChanged: (v) => setLocal(() => targetDay = v ?? 1),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: '说明（如 国庆调休 / 五一放假）',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () async {
                await controller.upsertAdjustment(
                  ScheduleAdjustment(
                    dateKey: ScheduleAdjustment.keyOf(date),
                    kind: kind,
                    targetWeekday: kind == AdjustmentKind.swapWeekday
                        ? targetDay
                        : null,
                    note: noteCtrl.text.trim(),
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSaveArchiveDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final ctrl = TextEditingController(text: '2026-2027 第一学期');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('保存学期存档'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: '存档名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              await controller.saveCurrentArchive(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.icon,
  });

  final String label;
  final String value;
  final String sub;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: scheme.primary),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: scheme.primary,
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
