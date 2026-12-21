import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/electricity_model.dart';
import '../../core/models/pickup_model.dart';
import '../../core/state/app_controller.dart';
import '../../data/zut_campus_data.dart';
import '../../data/zut_jw_webview.dart';
import '../widgets/glass_card.dart';

class CampusScreen extends StatefulWidget {
  const CampusScreen({
    super.key,
    this.initialSubTab = 0,
    this.onSubTabChanged,
  });

  final int initialSubTab;
  final ValueChanged<int>? onSubTabChanged;

  @override
  State<CampusScreen> createState() => _CampusScreenState();
}

class _CampusScreenState extends State<CampusScreen> {
  late int _subTab = widget.initialSubTab;
  int _elecDays = 7;
  String _mapQuery = '';
  ZutLandmark? _selectedLandmark;
  String _buildingFilter = '全部楼栋';
  int _sectionFilter = 1;

  @override
  void didUpdateWidget(covariant CampusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSubTab != oldWidget.initialSubTab) {
      _subTab = widget.initialSubTab;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          '中工校园 · ${controller.campus.label}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                for (final item in const [
                  (0, '宿舍电量'),
                  (1, '快递取件'),
                  (2, '空教室'),
                  (3, '地图 / 班车'),
                ]) ...[
                  ChoiceChip(
                    label: Text(item.$2),
                    selected: _subTab == item.$1,
                    onSelected: (_) {
                      setState(() => _subTab = item.$1);
                      widget.onSubTabChanged?.call(item.$1);
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: switch (_subTab) {
              0 => _buildElectricityTab(context, controller),
              1 => _buildPickupTab(context, controller),
              2 => _buildClassroomsTab(context, controller),
              _ => _buildMapAndBusTab(context, controller),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildElectricityTab(BuildContext context, AppController controller) {
    final elec = controller.electricity;
    final latest = elec.latest;
    final daily7 = elec.averageDailyUsage(days: 7);
    final daily30 = elec.averageDailyUsage(days: 30);
    final daysLeft = elec.estimatedDaysLeft();
    final windowReadings = elec.readingsInWindow(_elecDays);
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      color: elec.isLow ? scheme.error : scheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      elec.roomLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () =>
                          _openElectricityConfigDialog(context, controller),
                      icon: const Icon(Icons.settings_outlined, size: 16),
                      label: const Text('宿舍/接口设置'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      latest == null ? '--' : latest.kwh.toStringAsFixed(1),
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: elec.isLow ? scheme.error : scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text('度 (kWh)', style: TextStyle(fontSize: 15)),
                    const Spacer(),
                    if (daysLeft != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: elec.isLow
                              ? scheme.errorContainer
                              : scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '预计可用 ${daysLeft.toStringAsFixed(0)} 天',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: elec.isLow ? scheme.error : scheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                if (elec.isLow) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: scheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '当前剩余电量低于预警阈值 (${elec.lowThresholdKwh.toStringAsFixed(0)} 度)，请尽快在「易校园 / 完美校园」充值！',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            _openRecordKwhDialog(context, controller),
                        icon: const Icon(Icons.edit_note_rounded, size: 18),
                        label: const Text('记一笔电量'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: controller.syncingElectricity
                            ? null
                            : () async {
                                try {
                                  final msg =
                                      await controller.syncElectricityNow();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(msg)),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('$e')),
                                    );
                                  }
                                }
                              },
                        icon: controller.syncingElectricity
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.sync_rounded, size: 18),
                        label: const Text('接口同步'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      '用电走势',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    ChoiceChip(
                      label: const Text('7天'),
                      selected: _elecDays == 7,
                      onSelected: (_) => setState(() => _elecDays = 7),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('30天'),
                      selected: _elecDays == 30,
                      onSelected: (_) => setState(() => _elecDays = 30),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _ElectricityTrendPainter(
                      readings: windowReadings,
                      lineColor: scheme.primary,
                      gridColor: scheme.outlineVariant,
                      textColor: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MiniStat(
                      label: '7天日均',
                      value: daily7 == null
                          ? '--'
                          : '${daily7.toStringAsFixed(1)} 度/天',
                    ),
                    _MiniStat(
                      label: '30天日均',
                      value: daily30 == null
                          ? '--'
                          : '${daily30.toStringAsFixed(1)} 度/天',
                    ),
                    _MiniStat(
                      label: '预警阈值',
                      value: '${elec.lowThresholdKwh.toStringAsFixed(0)} 度',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '最近电量记录',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (final r in elec.sortedReadings.reversed.take(6))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      r.isRecharge
                          ? Icons.add_circle_outline_rounded
                          : Icons.electric_meter_outlined,
                      size: 20,
                    ),
                    title: Text('${r.kwh.toStringAsFixed(1)} 度'),
                    subtitle: Text(r.source),
                    trailing: Text(
                      DateFormat('M/d HH:mm').format(r.recordedAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static const _appsChannel = MethodChannel('cn.edu.zut.zutclass/apps');

  Future<void> _launchThirdPartyApp(
    BuildContext context, {
    required String packageName,
    required String label,
  }) async {
    try {
      final ok =
          await _appsChannel.invokeMethod<bool>('launchApp', {
            'packageName': packageName,
          }) ??
          false;
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('未检测到已安装的「$label」，请先安装对应 App')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('暂无法唤起「$label」')));
      }
    }
  }

  Widget _buildPickupTab(BuildContext context, AppController controller) {
    final pending = controller.pickups.where((p) => !p.pickedUp).toList();
    final done = controller.pickups.where((p) => p.pickedUp).toList();
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
      children: [
        GlassCard(
          enableBlur: controller.glassEffect,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '快捷打开取件身份码 / 查快递',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => _launchThirdPartyApp(
                        context,
                        packageName: 'com.cainiao.wireless',
                        label: '菜鸟',
                      ),
                      child: const Text('菜鸟'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => _launchThirdPartyApp(
                        context,
                        packageName: 'com.xunmeng.pinduoduo',
                        label: '拼多多',
                      ),
                      child: const Text('拼多多'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => _launchThirdPartyApp(
                        context,
                        packageName: 'com.taobao.taobao',
                        label: '淘宝',
                      ),
                      child: const Text('淘宝'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _openAddPickupDialog(context, controller),
                  icon: const Icon(Icons.content_paste_go_rounded, size: 18),
                  label: const Text('粘贴快递短信自动提取取件码'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '待取快递 (${pending.length})',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        const SizedBox(height: 8),
        if (pending.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('暂无待取快递，复制取件短信点上方按钮即可自动识别')),
            ),
          )
        else
          for (final item in pending) ...[
            Card(
              child: ListTile(
                leading: Checkbox(
                  value: item.pickedUp,
                  onChanged: (_) => controller.togglePickup(item.id),
                ),
                title: Text(
                  item.code,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: scheme.primary,
                    letterSpacing: 0.5,
                  ),
                ),
                subtitle: Text(
                  '${item.station}${item.courier.isEmpty ? "" : " · ${item.courier}"}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: '复制取件码',
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: item.code));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('已复制取件码 ${item.code}')),
                          );
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      onPressed: () => controller.deletePickup(item.id),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        if (done.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            '已取件 (${done.length})',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          for (final item in done.take(10))
            Card(
              child: ListTile(
                dense: true,
                leading: Checkbox(
                  value: item.pickedUp,
                  onChanged: (_) => controller.togglePickup(item.id),
                ),
                title: Text(
                  item.code,
                  style: const TextStyle(
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                subtitle: Text(item.station),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => controller.deletePickup(item.id),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _openAddPickupDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final smsCtrl = TextEditingController();
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    if (clip?.text != null && clip!.text!.trim().isNotEmpty) {
      smsCtrl.text = clip.text!.trim();
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('识别快递取件码'),
        content: TextField(
          controller: smsCtrl,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: '粘贴完整取件短信（如：【菜鸟驿站】您的顺丰包裹已到龙湖南苑驿站，请凭取件码 12-3-4567 领取）',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              final raw = smsCtrl.text.trim();
              if (raw.isEmpty) return;
              final parsed = PickupSmsParser.parse(raw);
              await controller.addPickup(parsed);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('已收纳：${parsed.code}（${parsed.station}）'),
                  ),
                );
              }
            },
            child: const Text('识别并收纳'),
          ),
        ],
      ),
    );
  }

  Widget _buildClassroomsTab(BuildContext context, AppController controller) {
    final today = DateTime.now().weekday;
    final busyRooms = controller.courses
        .where(
          (c) =>
              !c.cancelled &&
              c.occursInWeek(controller.currentWeek) &&
              c.dayOfWeek == today &&
              c.startSection <= _sectionFilter + 1 &&
              c.endSection >= _sectionFilter,
        )
        .map((c) => c.room)
        .toSet();

    final filteredRooms = ZutCampusDirectory.commonRoomsSample.where((room) {
      if (_buildingFilter != '全部楼栋' && !room.contains(_buildingFilter)) {
        return false;
      }
      return !busyRooms.any((b) => b.contains(room) || room.contains(b));
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '中工教务官方空闲教室查询',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  '直连中原工学院教务系统 jw.zut.edu.cn/jwapp/sys/kxjas，可按校区、教学楼、日期和节次查询全校实时空教室。',
                  style: TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ZutJwWebViewScreen(
                          mode: ZutPortalMode.idleClassrooms,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.meeting_room_outlined),
                  label: const Text('打开官方实时空教室系统'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '离线自习教室快速筛选（龙湖校区参考）',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final b in ZutCampusDirectory.commonBuildingsLonghu)
                      ChoiceChip(
                        label: Text(b),
                        selected: _buildingFilter == b,
                        onSelected: (_) => setState(() => _buildingFilter = b),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final s in const [1, 3, 5, 7, 9])
                      ChoiceChip(
                        label: Text('第$s-${s + 1}节'),
                        selected: _sectionFilter == s,
                        onSelected: (_) => setState(() => _sectionFilter = s),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final room in filteredRooms)
                      Chip(
                        avatar: const Icon(Icons.chair_outlined, size: 16),
                        label: Text(room),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '提示：离线列表仅排除你个人课表占用，现场是否有临时活动请以官方实时查询为准。',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMapAndBusTab(BuildContext context, AppController controller) {
    final campus = controller.campus == ZutCampus.zhongyuan
        ? ZutCampus.zhongyuan
        : ZutCampus.longhu;
    final places = ZutCampusDirectory.landmarks
        .where((p) => p.campus == campus && p.matches(_mapQuery))
        .toList();
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
      children: [
        TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: '搜索中工建筑、教学组团、餐厅、宿舍、图书馆...',
          ),
          onChanged: (v) => setState(() => _mapQuery = v),
        ),
        const SizedBox(height: 12),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                child: Row(
                  children: [
                    Text(
                      '${campus.label}离线示意地图',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    Text(
                      campus.address,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 240,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (ctx, box) {
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _CampusMapPainter(
                              bg: scheme.surfaceContainerLowest,
                              road: scheme.outlineVariant.withValues(alpha: 0.45),
                              lake: scheme.primaryContainer.withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                        for (final place in places)
                          Positioned(
                            left: (place.x * box.maxWidth - 46).clamp(
                              4.0,
                              math.max(4.0, box.maxWidth - 96),
                            ),
                            top: (place.y * box.maxHeight - 16).clamp(
                              4.0,
                              math.max(4.0, box.maxHeight - 36),
                            ),
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedLandmark = place),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _selectedLandmark == place
                                      ? scheme.primary
                                      : scheme.surface.withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: scheme.primary.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Text(
                                  place.name,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: _selectedLandmark == place
                                        ? Colors.white
                                        : scheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              if (_selectedLandmark != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.place_rounded, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_selectedLandmark!.name}：${_selectedLandmark!.description}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            '校园班车与通勤指引',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        for (final tip in ZutCampusDirectory.commuteTips) ...[
          Card(
            child: ListTile(
              leading: const Icon(Icons.directions_bus_outlined),
              title: Text(
                tip.route,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('${tip.subtitle}\n${tip.details}'),
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Future<void> _openRecordKwhDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final kwhCtrl = TextEditingController();
    var isRecharge = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('记录宿舍当前电量'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: kwhCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: '剩余电量（度 / kWh）',
                  hintText: '例如 38.5',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('这是一次刚充完电的读数'),
                subtitle: const Text('勾选后不会干扰日均耗电计算'),
                value: isRecharge,
                onChanged: (v) => setLocal(() => isRecharge = v),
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
                final v = double.tryParse(kwhCtrl.text.trim());
                if (v == null || v < 0) return;
                await controller.addElectricityReading(
                  v,
                  source: isRecharge ? '充值后记录' : '易校园手动录入',
                  isRecharge: isRecharge,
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

  Future<void> _openElectricityConfigDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final cur = controller.electricity;
    final buildCtrl = TextEditingController(text: cur.building);
    final roomCtrl = TextEditingController(text: cur.roomNo);
    final threshCtrl = TextEditingController(
      text: cur.lowThresholdKwh.toStringAsFixed(0),
    );
    final urlCtrl = TextEditingController(text: cur.apiEndpoint);
    final headerCtrl = TextEditingController(text: cur.authHeader);
    final payloadCtrl = TextEditingController(text: cur.customPayload);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('宿舍与易校园接口配置'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: buildCtrl,
                decoration: const InputDecoration(
                  labelText: '宿舍楼栋（如 南苑10号楼）',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: roomCtrl,
                decoration: const InputDecoration(labelText: '房间号（如 512）'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: threshCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '低电量提醒阈值（度）'),
              ),
              const Divider(height: 24),
              const Text(
                '可选：易校园 / 完美校园自动查询接口（抓包获取个人房间查询 URL 与 Token 后填写，留空可随时手动记录）',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  labelText: '接口 URL（可选）',
                  hintText: 'https://...',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: headerCtrl,
                decoration: const InputDecoration(
                  labelText: '鉴权请求头（如 Token: xxx）',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: payloadCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'POST 请求体（JSON 或表单，GET 留空）',
                ),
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
              await controller.updateElectricityProfile(
                cur.copyWith(
                  building: buildCtrl.text.trim(),
                  roomNo: roomCtrl.text.trim(),
                  lowThresholdKwh:
                      double.tryParse(threshCtrl.text.trim()) ?? 15.0,
                  apiEndpoint: urlCtrl.text.trim(),
                  authHeader: headerCtrl.text.trim(),
                  customPayload: payloadCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _ElectricityTrendPainter extends CustomPainter {
  const _ElectricityTrendPainter({
    required this.readings,
    required this.lineColor,
    required this.gridColor,
    required this.textColor,
  });

  final List<ElectricityReading> readings;
  final Color lineColor;
  final Color gridColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.4)
      ..strokeWidth = 1;

    for (var i = 0; i <= 3; i++) {
      final y = 16 + (size.height - 40) * (i / 3);
      canvas.drawLine(Offset(10, y), Offset(size.width - 10, y), gridPaint);
    }

    if (readings.isEmpty) return;

    final values = readings.map((r) => r.kwh).toList();
    final minV = math.max(0.0, values.reduce(math.min) - 5);
    final maxV = math.max(minV + 10, values.reduce(math.max) + 5);

    final path = Path();
    final fillPath = Path();
    final points = <Offset>[];

    for (var i = 0; i < readings.length; i++) {
      final x = readings.length == 1
          ? size.width / 2
          : 18 + (size.width - 36) * (i / (readings.length - 1));
      final norm = (readings[i].kwh - minV) / (maxV - minV);
      final y = size.height - 26 - norm * (size.height - 44);
      points.add(Offset(x, y));
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height - 24);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    if (points.length >= 2) {
      fillPath.lineTo(points.last.dx, size.height - 24);
      fillPath.close();
      canvas.drawPath(
        fillPath,
        Paint()..color = lineColor.withValues(alpha: 0.14),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final dotPaint = Paint()..color = lineColor;
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(points[i], 4, dotPaint);
      if (i == 0 || i == points.length - 1) {
        final label = TextPainter(
          text: TextSpan(
            text: '${readings[i].kwh.toStringAsFixed(0)}度',
            style: TextStyle(color: textColor, fontSize: 10),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        label.paint(
          canvas,
          Offset(
            (points[i].dx - label.width / 2).clamp(4, size.width - label.width),
            points[i].dy - 18,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ElectricityTrendPainter oldDelegate) =>
      oldDelegate.readings != readings || oldDelegate.lineColor != lineColor;
}

class _CampusMapPainter extends CustomPainter {
  const _CampusMapPainter({
    required this.bg,
    required this.road,
    required this.lake,
  });

  final Color bg;
  final Color road;
  final Color lake;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);

    // Decorative green/lake area (龙湖水系示意)
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.50, size.height * 0.34),
        width: size.width * 0.36,
        height: size.height * 0.24,
      ),
      Paint()..color = lake,
    );

    final roadPaint = Paint()
      ..color = road
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.12, size.height * 0.52),
      Offset(size.width * 0.88, size.height * 0.52),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.50, size.height * 0.10),
      Offset(size.width * 0.50, size.height * 0.92),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CampusMapPainter oldDelegate) =>
      oldDelegate.bg != bg;
}
