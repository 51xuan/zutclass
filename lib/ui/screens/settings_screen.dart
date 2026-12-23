import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/state/app_controller.dart';
import '../../core/widgets/widget_bridge.dart';
import '../../theme/app_theme.dart';
import '../widgets/glass_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _moduleLabels = {
    'countdown': '上下课实时倒计时',
    'today_classes': '今日课程时间轴',
    'electricity': '宿舍电量速览卡',
    'cat': '龙湖小橘猫互动',
    'tomorrow': '明日课程预告',
  };

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '个性化与设置',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
        children: [
          _SectionTitle('中原工学院校区与作息'),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: SegmentedButton<ZutCampus>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ZutCampus.longhu,
                        label: Text('龙湖校区'),
                      ),
                      ButtonSegment(
                        value: ZutCampus.zhongyuan,
                        label: Text('中原校区'),
                      ),
                      ButtonSegment(
                        value: ZutCampus.hangkonggang,
                        label: Text('航空港'),
                      ),
                    ],
                    selected: {controller.campus},
                    onSelectionChanged: (s) => controller.setCampus(s.first),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.event_note_outlined),
                  title: const Text('开学第一周周一日期'),
                  subtitle: Text(
                    '${DateFormat('yyyy-MM-dd').format(controller.semesterStart)}（当前第 ${controller.currentWeek} 周）',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: controller.semesterStart,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      await controller.setSemesterStart(picked);
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.access_time_rounded),
                  title: const Text('调整作息时间表'),
                  subtitle: Text(
                    '第1节 ${controller.bells.first.rangeText} · 第9节 ${controller.bells[8].rangeText}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openBellEditor(context, controller),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle('主题配色与课表壁纸'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final p in ZutPalette.values)
                        ChoiceChip(
                          avatar: CircleAvatar(
                            radius: 9,
                            backgroundColor: p
                                .resolve(Theme.of(context).brightness)
                                .accent,
                          ),
                          label: Text(p.shortLabel),
                          selected: controller.palette == p,
                          onSelected: (_) => controller.setPalette(p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '内置美学背景（深浅模式独立适配）',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 98,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: ZutBackdropPreset.values.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, idx) {
                        final preset = ZutBackdropPreset.values[idx];
                        final selected = controller.backdropPreset == preset;
                        final brightness = Theme.of(context).brightness;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            controller.setBackdropPreset(preset);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            width: 72,
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: selected
                                          ? scheme.primary
                                          : scheme.outlineVariant,
                                      width: selected ? 2.2 : 1.0,
                                    ),
                                    boxShadow: selected
                                        ? [
                                            BoxShadow(
                                              color: scheme.primary.withValues(
                                                alpha: 0.28,
                                              ),
                                              blurRadius: 12,
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        ZutBackdropCanvas(
                                          preset: preset,
                                          brightness: brightness,
                                          accentColor: scheme.primary,
                                        ),
                                        if (selected)
                                          Align(
                                            alignment: Alignment.topRight,
                                            child: Container(
                                              margin: const EdgeInsets.all(5),
                                              width: 18,
                                              height: 18,
                                              decoration: BoxDecoration(
                                                color: scheme.primary,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.check_rounded,
                                                size: 12,
                                                color: scheme.onPrimary,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  preset.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: selected
                                        ? scheme.primary
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('跟随系统')),
                      ButtonSegment(value: ThemeMode.light, label: Text('浅色')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('深色')),
                    ],
                    selected: {controller.themeMode},
                    onSelectionChanged: (s) => controller.setThemeMode(s.first),
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picker = ImagePicker();
                            final file = await picker.pickImage(
                              source: ImageSource.gallery,
                            );
                            if (file != null) {
                              await controller.setWallpaper(file.path);
                            }
                          },
                          icon: const Icon(Icons.wallpaper_rounded, size: 18),
                          label: const Text('选择背景壁纸'),
                        ),
                      ),
                      if (controller.wallpaperPath != null) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => controller.setWallpaper(null),
                          child: const Text('清除'),
                        ),
                      ],
                    ],
                  ),
                  if (controller.wallpaperPath != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text('壁纸透明度'),
                        Expanded(
                          child: Slider(
                            value: controller.wallpaperOpacity,
                            min: 0.05,
                            max: 0.75,
                            onChanged: (v) => controller.setWallpaper(
                              controller.wallpaperPath,
                              opacity: v,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Text('高斯模糊度'),
                        Expanded(
                          child: Slider(
                            value: controller.wallpaperBlur,
                            min: 0.0,
                            max: 20.0,
                            onChanged: (v) => controller.setWallpaper(
                              controller.wallpaperPath,
                              blur: v,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const Divider(height: 20),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('全局磨砂玻璃质感'),
                    value: controller.glassEffect,
                    onChanged: (v) => controller.updateAppearance(glassEffect: v),
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('周课表灰显非本周课程'),
                    value: controller.showNonCurrentWeek,
                    onChanged: (v) =>
                        controller.updateAppearance(showNonCurrentWeek: v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle('课前提醒通知'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.notifications_active_outlined,
                      color: scheme.primary,
                    ),
                    title: const Text(
                      '开启课前系统通知提醒',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      controller.reminderEnabled
                          ? '已排期未来 14 天内 ${controller.scheduledReminderCount} 节提醒 · 自动适配调休与停课'
                          : '上课前自动推送课程名、节次与教学楼教室，点击直达周课表',
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: controller.reminderEnabled,
                    onChanged: (v) async {
                      final ok = await controller.setReminderEnabled(v);
                      if (!context.mounted) return;
                      if (v && !ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('未获得系统通知权限，请在手机「设置 → 应用管理 → 中工课表」开启通知'),
                          ),
                        );
                      } else if (v) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '已开启课前 ${controller.reminderLeadMinutes} 分钟提醒（已排期 ${controller.scheduledReminderCount} 节课）',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        '提前提醒时间（当前：提前 ${controller.reminderLeadMinutes} 分钟）',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () async {
                          final ok = await controller.sendTestReminder();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? '已发送一条测试上课提醒，请查看手机通知栏'
                                      : '当前环境不支持或未授予通知权限',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.send_rounded, size: 15),
                        label: const Text('发送测试提醒'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final min in const [10, 15, 20, 30])
                        ChoiceChip(
                          label: Text('$min 分钟'),
                          selected: controller.reminderLeadMinutes == min,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            controller.setReminderLeadMinutes(min);
                          },
                        ),
                      ActionChip(
                        avatar: const Icon(Icons.edit_outlined, size: 15),
                        backgroundColor:
                            const [10, 15, 20, 30]
                                .contains(controller.reminderLeadMinutes)
                            ? null
                            : scheme.primary.withValues(alpha: 0.18),
                        label: Text(
                          const [10, 15, 20, 30]
                                  .contains(controller.reminderLeadMinutes)
                              ? '自定义分钟...'
                              : '自定义：${controller.reminderLeadMinutes} 分钟',
                        ),
                        onPressed: () =>
                            _openCustomReminderMinutesDialog(context, controller),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle('安卓液态玻璃桌面小组件（5 款 · 自动跟随系统深浅色）'),
          Card(
            child: Column(
              children: [
                for (final w in ZutWidgetBridge.availableWidgets)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Text(
                        w.size,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      w.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(w.desc),
                    trailing: FilledButton.tonal(
                      onPressed: () async {
                        final ok = await ZutWidgetBridge.pinWidget(w.provider);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? '已请求添加「${w.title}」到桌面'
                                    : '请在安卓手机桌面长按空白处 → 小组件 → 找到「中工课表」添加',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('添加'),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle('今日页布局与校园橘猫'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.pets_rounded),
                  title: const Text('显示龙湖小橘猫卡片'),
                  value: controller.showCat,
                  onChanged: controller.setShowCat,
                ),
                ListTile(
                  leading: const Icon(Icons.reorder_rounded),
                  title: const Text('自定义今日页模块顺序'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openOrderDialog(context, controller),
                ),
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('我的分享昵称'),
                  subtitle: Text(controller.userNickname),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _openNicknameDialog(context, controller),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle('数据备份与关于'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: const Text('导出完整备份 JSON'),
                  subtitle: const Text('包含课表、作息、电费记录、待办与好友列表'),
                  onTap: () async {
                    final json = controller.exportBackupJson();
                    await Clipboard.setData(ClipboardData(text: json));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('完整备份 JSON 已复制到剪贴板')),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('从备份 JSON 恢复'),
                  onTap: () => _openRestoreDialog(context, controller),
                ),
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('中工课表 · ZUTClass v3.5.1'),
                  subtitle: Text(
                    '专为中原工学院同学打造的开源无广告校园助手\n博学弘德 · 自强不息',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCustomReminderMinutesDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final ctrl = TextEditingController(
      text: '${controller.reminderLeadMinutes}',
    );
    String? errorText;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('自定义课前提醒时间'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: '提前分钟数（1 ~ 180）',
                  suffixText: '分钟',
                  errorText: errorText,
                ),
                onChanged: (_) {
                  if (errorText != null) setLocal(() => errorText = null);
                },
              ),
              const SizedBox(height: 8),
              Text(
                '例如：早八想提前 45 分钟洗漱出门，或课间只提前 5 分钟提醒，均可自由填写。',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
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
                final parsed = int.tryParse(ctrl.text.trim());
                if (parsed == null || parsed < 1 || parsed > 180) {
                  setLocal(() => errorText = '请输入 1 到 180 之间的整数');
                  return;
                }
                await controller.setReminderLeadMinutes(parsed);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('已设为课前 $parsed 分钟提醒')),
                  );
                }
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBellEditor(
    BuildContext context,
    AppController controller,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(ctx).height * 0.72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    Text(
                      '${controller.campus.label} 作息时间表',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        controller.setCampus(controller.campus, resetBells: true);
                        Navigator.pop(ctx);
                      },
                      child: const Text('恢复官方默认'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: controller.bells.length,
                  itemBuilder: (_, i) {
                    final slot = controller.bells[i];
                    return ListTile(
                      title: Text('第 ${slot.section} 节'),
                      subtitle: Text(slot.rangeText),
                      trailing: const Text('点击修改'),
                      onTap: () async {
                        final startPicked = await showTimePicker(
                          context: ctx,
                          initialTime: TimeOfDay(
                            hour: slot.startMinutes ~/ 60,
                            minute: slot.startMinutes % 60,
                          ),
                        );
                        if (startPicked == null || !ctx.mounted) return;
                        final endPicked = await showTimePicker(
                          context: ctx,
                          initialTime: TimeOfDay(
                            hour: slot.endMinutes ~/ 60,
                            minute: slot.endMinutes % 60,
                          ),
                        );
                        if (endPicked == null) return;
                        final sMin = startPicked.hour * 60 + startPicked.minute;
                        final eMin = endPicked.hour * 60 + endPicked.minute;
                        if (eMin > sMin) {
                          await controller.updateBellSlot(
                            slot.copyWith(startMinutes: sMin, endMinutes: eMin),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openOrderDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final items = List<String>.from(controller.homeOrder);
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('调整今日页模块顺序'),
          content: SizedBox(
            width: double.maxFinite,
            height: 280,
            child: ReorderableListView(
              onReorderItem: (oldIndex, newIndex) {
                setLocal(() {
                  final item = items.removeAt(oldIndex);
                  items.insert(newIndex, item);
                });
              },
              children: [
                for (final key in items)
                  ListTile(
                    key: ValueKey(key),
                    title: Text(_moduleLabels[key] ?? key),
                    trailing: const Icon(Icons.drag_handle_rounded),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () async {
                await controller.setHomeOrder(items);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('保存顺序'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openNicknameDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final ctrl = TextEditingController(text: controller.userNickname);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('修改分享昵称'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: '昵称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              await controller.setUserNickname(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  Future<void> _openRestoreDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('从备份 JSON 恢复'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(hintText: '粘贴之前导出的 JSON 备份内容...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await controller.importBackupJson(ctrl.text);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('数据恢复成功！')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('恢复失败：$e')),
                  );
                }
              }
            },
            child: const Text('恢复'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
