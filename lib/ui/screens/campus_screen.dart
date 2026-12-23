import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/electricity_model.dart';
import '../../core/models/idle_classroom_model.dart';
import '../../core/models/pickup_model.dart';
import '../../core/state/app_controller.dart';
import '../../data/zut_campus_data.dart';
import '../../data/zut_electricity_service.dart';
import '../../data/zut_jw_webview.dart';
import '../widgets/glass_card.dart';

class CampusScreen extends StatefulWidget {
  const CampusScreen({
    super.key,
    this.initialSubTab = 0,
    this.onSubTabChanged,
    this.pendingSharedImagePath,
    this.onSharedImageHandled,
  });

  final int initialSubTab;
  final ValueChanged<int>? onSubTabChanged;
  final String? pendingSharedImagePath;
  final VoidCallback? onSharedImageHandled;

  @override
  State<CampusScreen> createState() => _CampusScreenState();
}

class _CampusScreenState extends State<CampusScreen> {
  static const _ocrChannel = MethodChannel('cn.edu.zut.zutclass/ocr');

  late int _subTab = widget.initialSubTab;
  int _elecDays = 7;
  String _mapQuery = '';
  ZutLandmark? _selectedLandmark;
  String _buildingFilter = '全部楼栋';
  int _sectionFilter = 1;
  bool _onlyFreeClassrooms = true;
  bool _runningOcr = false;

  @override
  void initState() {
    super.initState();
    _scheduleSharedImageCheck();
  }

  @override
  void didUpdateWidget(covariant CampusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSubTab != oldWidget.initialSubTab) {
      _subTab = widget.initialSubTab;
    }
    if (widget.pendingSharedImagePath != null &&
        widget.pendingSharedImagePath != oldWidget.pendingSharedImagePath) {
      _scheduleSharedImageCheck();
    }
  }

  void _scheduleSharedImageCheck() {
    final path = widget.pendingSharedImagePath;
    if (path == null || path.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onSharedImageHandled?.call();
      final controller = context.read<AppController>();
      _importElectricityFromImagePath(context, controller, path);
    });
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            elec.roomLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            elec.hasEcProxy
                                ? '已接入中工电费中转服务 · 免广告一键查电'
                                : (elec.hasEcAuth
                                      ? '易校园接口已绑定 · ${elec.meterType.label}'
                                      : (elec.hasCustomEndpoint
                                            ? '已配置自定义电费接口'
                                            : '支持中转服务免广告一键刷新，或截图/手动记录')),
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          _openElectricityConfigDialog(context, controller),
                      icon: const Icon(Icons.settings_outlined, size: 16),
                      label: const Text('宿舍设置'),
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
                    if (elec.hasAutoElectricity) ...[
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: controller.syncingElectricity
                              ? null
                              : () async {
                                  try {
                                    final msg =
                                        await controller.syncElectricityNow();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(content: Text(msg)),
                                          );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(content: Text('$e')),
                                          );
                                    }
                                  }
                                },
                          icon: controller.syncingElectricity
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.sync_rounded, size: 18),
                          label: const Text('一键刷新电量'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _runningOcr
                              ? null
                              : () => _pickScreenshotAndImportElectricity(
                                  context,
                                  controller,
                                ),
                          icon: const Icon(
                            Icons.document_scanner_outlined,
                            size: 18,
                          ),
                          label: Text(_runningOcr ? '识别中...' : '截图导入'),
                        ),
                      ),
                    ] else ...[
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () =>
                              _openElectricityConfigDialog(context, controller),
                          icon: const Icon(Icons.cloud_done_outlined, size: 18),
                          label: const Text('配置中转查电'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _runningOcr
                              ? null
                              : () => _pickScreenshotAndImportElectricity(
                                  context,
                                  controller,
                                ),
                          icon: _runningOcr
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.document_scanner_outlined,
                                  size: 18,
                                ),
                          label: Text(_runningOcr ? '离线识别中...' : '截图导入'),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.edit_note_rounded, size: 15),
                      label: const Text('手动记一笔'),
                      onPressed: () =>
                          _openRecordKwhDialog(context, controller),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.open_in_new_rounded, size: 15),
                      label: const Text('打开易校园'),
                      onPressed: () => _openYxyApp(context),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.content_paste_go_rounded, size: 15),
                      label: const Text('剪贴板速记'),
                      onPressed: () =>
                          _quickRecordFromClipboard(context, controller),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.tune_rounded, size: 15),
                      label: const Text('选房 / 设置'),
                      onPressed: () =>
                          _openElectricityConfigDialog(context, controller),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  elec.hasEcProxy
                      ? '已启用方案三中转查电：点「一键刷新电量」直接查询，无需打开易校园看广告！'
                      : '提示：部署项目内置的免费 Cloudflare Worker 中转后，填入地址即可全校免抓包免广告一键选房查电！',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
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

  Future<void> _launchDeepLink(
    BuildContext context, {
    required List<String> uris,
    required String fallbackPackage,
    required String label,
  }) async {
    try {
      final ok =
          await _appsChannel.invokeMethod<bool>('openDeepLink', {
            'uris': uris,
            'fallbackPackage': fallbackPackage,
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
                      onPressed: () => _launchDeepLink(
                        context,
                        uris: const [
                          'cainiao://desktop/station_code',
                        ],
                        fallbackPackage: 'com.cainiao.wireless',
                        label: '菜鸟',
                      ),
                      child: const Text('菜鸟码'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => _launchDeepLink(
                        context,
                        uris: const [
                          'pinduoduo://com.xunmeng.pinduoduo/mdkd/package',
                          'pinduoduo://com.xunmeng.pinduoduo/scan.html',
                        ],
                        fallbackPackage: 'com.xunmeng.pinduoduo',
                        label: '拼多多',
                      ),
                      child: const Text('拼多多码'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => _launchDeepLink(
                        context,
                        uris: const [
                          'tbopen://m.taobao.com/tbopen/index.html?h5Url=https%3A%2F%2Fmarket.m.taobao.com%2Fapp%2Fcn-yz%2Fmulti-activity%2FauthCode.html',
                          'taobao://market.m.taobao.com/app/cn-yz/multi-activity/authCode.html',
                        ],
                        fallbackPackage: 'com.taobao.taobao',
                        label: '淘宝',
                      ),
                      child: const Text('淘宝码'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _launchDeepLink(
                    context,
                    uris: const [
                      'alipays://platformapi/startapp?appId=20000067&url=https%3A%2F%2Fmarket.m.taobao.com%2Fapp%2Fcn-yz%2Fmulti-activity%2FauthCode.html%3FbizEntry%3DALIPAY%5FGUOGUO',
                    ],
                    fallbackPackage: 'com.eg.android.AlipayGphone',
                    label: '支付宝',
                  ),
                  icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                  label: const Text('支付宝 · 菜鸟驿站身份码（最稳定）'),
                ),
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
                  '进入中工融合门户打开「自习室查询」并点开任意教学楼后，点击底部「一键提取」即可把整栋楼的实时空教室同步到这里筛选。',
                  style: TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final snapshot = await Navigator.push<IdleClassroomSnapshot>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ZutJwWebViewScreen(
                          mode: ZutPortalMode.idleClassrooms,
                        ),
                      ),
                    );
                    if (snapshot != null) {
                      await controller.saveIdleClassrooms(snapshot);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '已同步 ${snapshot.buildingName} ${snapshot.rooms.length} 间教室占用状态',
                            ),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.meeting_room_outlined),
                  label: const Text('打开并提取官方实时空教室'),
                ),
              ],
            ),
          ),
        ),
        if (controller.idleClassrooms != null) ...[
          const SizedBox(height: 14),
          _buildExtractedClassroomsCard(context, controller.idleClassrooms!),
        ],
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

  Widget _buildExtractedClassroomsCard(
    BuildContext context,
    IdleClassroomSnapshot snapshot,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final rooms = _onlyFreeClassrooms
        ? snapshot.freeRoomsForRange(_sectionFilter, _sectionFilter + 1)
        : snapshot.rooms;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '已同步：${snapshot.buildingName}',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${snapshot.dateText.isEmpty ? DateFormat('M月d日').format(snapshot.fetchedAt) : snapshot.dateText} · 共 ${snapshot.rooms.length} 间（当前筛出 ${rooms.length} 间）',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                FilterChip(
                  label: const Text('仅看空闲'),
                  selected: _onlyFreeClassrooms,
                  onSelected: (v) => setState(() => _onlyFreeClassrooms = v),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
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
            if (rooms.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  '第$_sectionFilter-${_sectionFilter + 1}节暂无空闲教室，可切换其他节次或关闭「仅看空闲」查看全楼占用矩阵',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final room in rooms.take(40))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 112,
                        child: Text(
                          room.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          children: [
                            for (var idx = 0; idx < 10; idx++) ...[
                              if (idx == 4 || idx == 8)
                                const SizedBox(width: 6),
                              Expanded(
                                child: Container(
                                  height: 14,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: room.busySections[idx]
                                        ? const Color(0xFFF5A623)
                                        : scheme.primary.withValues(
                                            alpha: 0.22,
                                          ),
                                    borderRadius: BorderRadius.circular(3),
                                    border:
                                        (idx + 1 >= _sectionFilter &&
                                            idx + 1 <= _sectionFilter + 1)
                                        ? Border.all(
                                            color: scheme.primary,
                                            width: 1.1,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 6),
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '空闲',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5A623),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '已使用（顺序：上午4 · 下午4 · 晚上2）',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickScreenshotAndImportElectricity(
    BuildContext context,
    AppController controller,
  ) async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('离线截图 OCR 需在安卓手机上使用，电脑端可先点「手动记一笔」测试')),
      );
      return;
    }
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null || !context.mounted) return;
      await _importElectricityFromImagePath(context, controller, picked.path);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('选择截图失败：$e')));
      }
    }
  }

  Future<void> _importElectricityFromImagePath(
    BuildContext context,
    AppController controller,
    String imagePath,
  ) async {
    if (_runningOcr) return;
    setState(() => _runningOcr = true);
    String recognizedText = '';
    try {
      recognizedText =
          await _ocrChannel.invokeMethod<String>('recognizeText', {
            'path': imagePath,
          }) ??
          '';
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('离线文字识别失败：$e')));
      }
      return;
    } finally {
      if (mounted) setState(() => _runningOcr = false);
    }

    if (!context.mounted) return;
    final parsed = ZutElectricityService.parseElectricityOcrText(
      recognizedText,
    );

    final valCtrl = TextEditingController(
      text: parsed.kwh == null ? '' : parsed.kwh!.toStringAsFixed(2),
    );
    var updateRoom = parsed.roomHint.isNotEmpty;
    var isRecharge = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
            parsed.kwh != null ? '已从易校园截图识别电费' : '未能自动定位度数，请核对原文',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: valCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText:
                        '识别到的当前电量（${parsed.unit}${parsed.meterHint.isEmpty ? '' : ' · ${parsed.meterHint}'}）',
                    hintText: '例如 41.25',
                  ),
                ),
                if (parsed.roomHint.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: updateRoom,
                    onChanged: (v) => setLocal(() => updateRoom = v ?? false),
                    title: Text('同步更新宿舍名称：${parsed.roomHint}'),
                  ),
                ],
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('这是刚充完电的截图'),
                  subtitle: const Text('勾选后不计入日均耗电'),
                  value: isRecharge,
                  onChanged: (v) => setLocal(() => isRecharge = v),
                ),
                if (parsed.rawText.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text(
                      '查看截图识别原文',
                      style: TextStyle(fontSize: 12.5),
                    ),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            ctx,
                          ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          parsed.rawText,
                          style: const TextStyle(fontSize: 11.5, height: 1.4),
                        ),
                      ),
                    ],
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
                final v = double.tryParse(valCtrl.text.trim());
                if (v == null || v < 0) return;
                if (updateRoom && parsed.roomHint.isNotEmpty) {
                  await controller.updateElectricityProfile(
                    controller.electricity.copyWith(
                      ecRoomName: parsed.roomHint,
                    ),
                  );
                }
                final src = parsed.meterHint.isNotEmpty
                    ? '易校园截图识别（${parsed.meterHint}）'
                    : '易校园截图识别';
                await controller.addElectricityReading(
                  v,
                  source: src,
                  isRecharge: isRecharge,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('已入账：剩余 ${v.toStringAsFixed(2)} ${parsed.unit}'),
                    ),
                  );
                }
              },
              child: const Text('确认入账'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openYxyApp(BuildContext context) async {
    // 1. 易校园（正元智慧 / 浙江云马智慧）真实包名 cn.com.yunma.school.app
    final yxyOk = await _appsChannel
        .invokeMethod<bool>('launchApp', {
          'packageName': 'cn.com.yunma.school.app',
        })
        .catchError((_) => false);
    if (yxyOk == true) return;
    // 2. 备选：完美校园（新开普）真实包名 com.newcapec.mobile.ncp
    if (context.mounted) {
      await _launchThirdPartyApp(
        context,
        packageName: 'com.newcapec.mobile.ncp',
        label: '易校园 / 完美校园',
      );
    }
  }

  Future<void> _quickRecordFromClipboard(
    BuildContext context,
    AppController controller,
  ) async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = (clip?.text ?? '').trim();
    if (raw.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('剪贴板为空，可先在易校园复制电量文本或直接点「记一笔电量」')),
        );
      }
      return;
    }
    final kwh =
        ZutElectricityService.extractKwhFromResponse(raw) ??
        double.tryParse(RegExp(r'\d+(?:\.\d+)?').firstMatch(raw)?.group(0) ?? '');
    if (kwh == null || kwh < 0) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('未能从剪贴板识别出电量数字，请点「记一笔电量」手动输入')),
        );
      }
      return;
    }
    await controller.addElectricityReading(kwh, source: '剪贴板速记');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已速记当前剩余电量：${kwh.toStringAsFixed(1)} 度')),
      );
    }
  }

  Future<void> _openElectricityConfigDialog(
    BuildContext context,
    AppController controller,
  ) async {
    var cur = controller.electricity;
    final buildCtrl = TextEditingController(text: cur.building);
    final roomCtrl = TextEditingController(text: cur.roomNo);
    final threshCtrl = TextEditingController(
      text: cur.lowThresholdKwh.toStringAsFixed(0),
    );
    final proxyCtrl = TextEditingController(text: cur.ecProxyUrl);
    final shiroCtrl = TextEditingController(text: cur.shiroJID);
    final urlCtrl = TextEditingController(text: cur.apiEndpoint);
    final headerCtrl = TextEditingController(text: cur.authHeader);
    final payloadCtrl = TextEditingController(text: cur.customPayload);

    var meterType = cur.meterType;
    var platform = cur.ecPlatform;
    var schoolName = cur.ecSchoolName;
    var areaId = cur.ecAreaId;
    var areaName = cur.ecAreaName;
    var buildingCode = cur.ecBuildingCode;
    var buildingName = cur.ecBuildingName;
    var floorCode = cur.ecFloorCode;
    var floorName = cur.ecFloorName;
    var roomCode = cur.ecRoomCode;
    var roomName = cur.ecRoomName;

    var areas = <ECampusOption>[];
    var buildings = <ECampusOption>[];
    var floors = <ECampusOption>[];
    var rooms = <ECampusOption>[];
    var busyMsg = '';
    var statusMsg = cur.hasEcProxy
        ? (cur.hasEcRoomCodes
              ? '已接入中转服务并绑定房间：${cur.roomLabel}'
              : '已填入中转服务地址，请点下方「在线选房」选择你的宿舍')
        : (cur.hasEcAuth
              ? (cur.hasEcRoomCodes
                    ? '已配置易校园房间：${cur.roomLabel}'
                    : '已填入 shiroJID，请点击下方「读绑定宿舍」或「在线选房」')
              : '填入中工电费中转地址（Cloudflare Worker / Python 服务）后，即可免抓包免广告在线选房并一键查电');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> runBusy(String label, Future<void> Function() fn) async {
            setLocal(() => busyMsg = label);
            try {
              await fn();
            } catch (e) {
              setLocal(() => statusMsg = '$e');
            } finally {
              if (ctx.mounted) setLocal(() => busyMsg = '');
            }
          }

          Future<void> pickOption({
            required String title,
            required List<ECampusOption> options,
            required void Function(ECampusOption) onPicked,
          }) async {
            if (options.isEmpty) return;
            await showModalBottomSheet<void>(
              context: ctx,
              showDragHandle: true,
              builder: (pCtx) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: options.length,
                        itemBuilder: (_, i) => ListTile(
                          title: Text(options[i].name),
                          subtitle: Text('ID: ${options[i].code}'),
                          onTap: () {
                            Navigator.pop(pCtx);
                            onPicked(options[i]);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                MediaQuery.viewInsetsOf(ctx).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '宿舍与易校园自动查电',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (schoolName.isNotEmpty)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(schoolName),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          ctx,
                        ).colorScheme.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            busyMsg.isNotEmpty ? busyMsg : statusMsg,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: proxyCtrl,
                            decoration: const InputDecoration(
                              labelText: '中工电费中转服务地址（方案三，免抓包免广告）',
                              hintText: 'https://zut-electricity-proxy.xxx.workers.dev',
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: busyMsg.isNotEmpty
                                      ? null
                                      : () => runBusy('正在测试中转服务连接...', () async {
                                          final pUrl = proxyCtrl.text.trim();
                                          if (pUrl.isEmpty) {
                                            setLocal(
                                              () => statusMsg =
                                                  '请先填写中转服务地址（参考仓库 server/zut-electricity-proxy 一键部署）',
                                            );
                                            return;
                                          }
                                          final info =
                                              await ZutElectricityService.checkProxyHealth(
                                                proxyUrl: pUrl,
                                              );
                                          setLocal(() {
                                            schoolName = info.schoolName;
                                            statusMsg =
                                                '中转服务连接正常（${info.schoolName}）！现在直接点下方「在线选房」即可';
                                          });
                                        }),
                                  icon: const Icon(
                                    Icons.verified_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('测试连接'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: busyMsg.isNotEmpty
                                      ? null
                                      : () => runBusy('正在加载中工校区列表...', () async {
                                          final pUrl = proxyCtrl.text.trim();
                                          final token = shiroCtrl.text.trim();
                                          areas =
                                              await ZutElectricityService.queryAreas(
                                                proxyUrl: pUrl,
                                                shiroJID: token,
                                                platform: platform,
                                                type: meterType.typeCode,
                                              );
                                          if (areas.isEmpty) {
                                            setLocal(
                                              () => statusMsg =
                                                  '未返回校区列表，请切换电表类型或检查中转服务/shiroJID',
                                            );
                                            return;
                                          }
                                          await pickOption(
                                            title: '第 1 步：选择校区（龙湖/中原）',
                                            options: areas,
                                            onPicked: (pickedArea) {
                                              setLocal(() {
                                                areaId = pickedArea.code;
                                                areaName = pickedArea.name;
                                                buildingCode = '';
                                                buildingName = '';
                                                floorCode = '';
                                                floorName = '';
                                                roomCode = '';
                                                roomName = '';
                                              });
                                              runBusy('正在加载楼栋（照明/空调）...', () async {
                                                buildings =
                                                    await ZutElectricityService.queryBuildings(
                                                      proxyUrl: pUrl,
                                                      shiroJID: token,
                                                      areaId: areaId,
                                                      platform: platform,
                                                    );
                                                await pickOption(
                                                  title: '第 2 步：选择宿舍楼栋（含照明/空调）',
                                                  options: buildings,
                                                  onPicked: (pickedBld) {
                                                    setLocal(() {
                                                      buildingCode =
                                                          pickedBld.code;
                                                      buildingName =
                                                          pickedBld.name;
                                                      buildCtrl.text =
                                                          pickedBld.name;
                                                    });
                                                    runBusy('正在加载楼层...', () async {
                                                      floors =
                                                          await ZutElectricityService.queryFloors(
                                                            proxyUrl: pUrl,
                                                            shiroJID: token,
                                                            areaId: areaId,
                                                            buildingCode:
                                                                buildingCode,
                                                            platform: platform,
                                                          );
                                                      await pickOption(
                                                        title: '第 3 步：选择楼层',
                                                        options: floors,
                                                        onPicked: (pickedFlr) {
                                                          setLocal(() {
                                                            floorCode =
                                                                pickedFlr.code;
                                                            floorName =
                                                                pickedFlr.name;
                                                          });
                                                          runBusy(
                                                            '正在加载房间号...',
                                                            () async {
                                                              rooms =
                                                                  await ZutElectricityService.queryRooms(
                                                                    proxyUrl:
                                                                        pUrl,
                                                                    shiroJID:
                                                                        token,
                                                                    areaId:
                                                                        areaId,
                                                                    buildingCode:
                                                                        buildingCode,
                                                                    floorCode:
                                                                        floorCode,
                                                                    platform:
                                                                        platform,
                                                                  );
                                                              await pickOption(
                                                                title:
                                                                    '第 4 步：选择宿舍房间',
                                                                options: rooms,
                                                                onPicked: (
                                                                  pickedRm,
                                                                ) {
                                                                  setLocal(() {
                                                                    roomCode =
                                                                        pickedRm
                                                                            .code;
                                                                    roomName =
                                                                        pickedRm
                                                                            .name;
                                                                    roomCtrl.text =
                                                                        pickedRm
                                                                            .name;
                                                                    statusMsg =
                                                                        '已选定：$areaName · $roomName（点下方保存即可一键查电）';
                                                                  });
                                                                },
                                                              );
                                                            },
                                                          );
                                                        },
                                                      );
                                                    });
                                                  },
                                                );
                                              });
                                            },
                                          );
                                        }),
                                  icon: const Icon(
                                    Icons.apartment_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('在线选房'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      '电表类型（区分照明电与空调电）',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<EcMeterType>(
                      showSelectedIcon: false,
                      segments: [
                        for (final m in EcMeterType.values)
                          ButtonSegment(value: m, label: Text(m.label)),
                      ],
                      selected: {meterType},
                      onSelectionChanged: (s) =>
                          setLocal(() => meterType = s.first),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: busyMsg.isNotEmpty
                                ? null
                                : () => runBusy('正在验证并读取已绑定宿舍...', () async {
                                    final token = shiroCtrl.text.trim();
                                    final info =
                                        await ZutElectricityService.fetchSchoolInfo(
                                          shiroJID: token,
                                          platform: platform,
                                        );
                                    final bound =
                                        await ZutElectricityService.queryBindRooms(
                                          shiroJID: token,
                                          platform: platform,
                                          bindType: meterType.typeCode,
                                        );
                                    setLocal(() {
                                      schoolName = info.schoolName;
                                      if (bound.isNotEmpty) {
                                        final b = bound.first;
                                        areaId = b.areaId;
                                        areaName = b.areaName;
                                        buildingCode = b.buildingCode;
                                        buildingName = b.buildingName;
                                        floorCode = b.floorCode;
                                        floorName = b.floorName;
                                        roomCode = b.roomCode;
                                        roomName = b.displayLabel;
                                        if (b.buildingName.isNotEmpty) {
                                          buildCtrl.text = b.buildingName;
                                        }
                                        if (b.roomName.isNotEmpty) {
                                          roomCtrl.text = b.roomName;
                                        }
                                        statusMsg =
                                            '已自动匹配绑定宿舍：${b.displayLabel}（${info.schoolName}）';
                                      } else {
                                        statusMsg =
                                            '登录态有效（${info.schoolName}），但未查到已绑定宿舍，请点右侧「在线选房」';
                                      }
                                    });
                                  }),
                            icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                            label: const Text('读绑定宿舍'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: busyMsg.isNotEmpty
                                ? null
                                : () => runBusy('正在加载易校园校区列表...', () async {
                                    final token = shiroCtrl.text.trim();
                                    areas =
                                        await ZutElectricityService.queryAreas(
                                          shiroJID: token,
                                          platform: platform,
                                          type: meterType.typeCode,
                                        );
                                    if (areas.isEmpty) {
                                      setLocal(
                                        () => statusMsg =
                                            '当前电表类型未返回校区，可切换「照明/空调电」重试',
                                      );
                                      return;
                                    }
                                    await pickOption(
                                      title: '第 1 步：选择校区 / 区域',
                                      options: areas,
                                      onPicked: (pickedArea) {
                                        setLocal(() {
                                          areaId = pickedArea.code;
                                          areaName = pickedArea.name;
                                          buildingCode = '';
                                          buildingName = '';
                                          floorCode = '';
                                          floorName = '';
                                          roomCode = '';
                                          roomName = '';
                                        });
                                        runBusy('正在加载楼栋列表...', () async {
                                          buildings =
                                              await ZutElectricityService.queryBuildings(
                                                shiroJID: token,
                                                areaId: areaId,
                                                platform: platform,
                                              );
                                          await pickOption(
                                            title: '第 2 步：选择宿舍楼栋',
                                            options: buildings,
                                            onPicked: (pickedBld) {
                                              setLocal(() {
                                                buildingCode = pickedBld.code;
                                                buildingName = pickedBld.name;
                                                buildCtrl.text = pickedBld.name;
                                              });
                                              runBusy('正在加载楼层列表...', () async {
                                                floors =
                                                    await ZutElectricityService.queryFloors(
                                                      shiroJID: token,
                                                      areaId: areaId,
                                                      buildingCode:
                                                          buildingCode,
                                                      platform: platform,
                                                    );
                                                await pickOption(
                                                  title: '第 3 步：选择楼层',
                                                  options: floors,
                                                  onPicked: (pickedFlr) {
                                                    setLocal(() {
                                                      floorCode =
                                                          pickedFlr.code;
                                                      floorName =
                                                          pickedFlr.name;
                                                    });
                                                    runBusy(
                                                      '正在加载房间列表...',
                                                      () async {
                                                        rooms =
                                                            await ZutElectricityService.queryRooms(
                                                              shiroJID: token,
                                                              areaId: areaId,
                                                              buildingCode:
                                                                  buildingCode,
                                                              floorCode:
                                                                  floorCode,
                                                              platform:
                                                                  platform,
                                                            );
                                                        await pickOption(
                                                          title: '第 4 步：选择房间号',
                                                          options: rooms,
                                                          onPicked: (pickedRm) {
                                                            setLocal(() {
                                                              roomCode =
                                                                  pickedRm.code;
                                                              roomName =
                                                                  pickedRm.name;
                                                              roomCtrl.text =
                                                                  pickedRm.name;
                                                              statusMsg =
                                                                  '已选定：$areaName · $buildingName · $roomName';
                                                            });
                                                          },
                                                        );
                                                      },
                                                    );
                                                  },
                                                );
                                              });
                                            },
                                          );
                                        });
                                      },
                                    );
                                  }),
                            icon: const Icon(Icons.apartment_rounded, size: 16),
                            label: const Text('在线选房'),
                          ),
                        ),
                      ],
                    ),
                    if (roomCode.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        '已绑定房间码：校区 $areaId / 楼栋 $buildingCode / 楼层 $floorCode / 房间 $roomCode',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: buildCtrl,
                            decoration: const InputDecoration(
                              labelText: '宿舍楼栋（如 南苑10号楼）',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 108,
                          child: TextField(
                            controller: roomCtrl,
                            decoration: const InputDecoration(
                              labelText: '房间号',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: threshCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: '低电量提醒阈值（度）',
                      ),
                    ),
                    const SizedBox(height: 8),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text(
                        '高级：手动填入 shiroJID / 平台 / 自定义接口',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      children: [
                        const SizedBox(height: 6),
                        TextField(
                          controller: shiroCtrl,
                          decoration: InputDecoration(
                            labelText: '易校园 shiroJID（可直接粘贴整段 Cookie）',
                            suffixIcon: IconButton(
                              tooltip: '从剪贴板粘贴',
                              icon: const Icon(Icons.paste_rounded, size: 18),
                              onPressed: () async {
                                final clip = await Clipboard.getData(
                                  Clipboard.kTextPlain,
                                );
                                final raw = clip?.text ?? '';
                                if (raw.isNotEmpty) {
                                  shiroCtrl.text =
                                      ZutElectricityService.normalizeShiroJID(
                                        raw,
                                      );
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final p in ZutElectricityService.ecPlatforms)
                              ChoiceChip(
                                label: Text(p.label),
                                selected: platform == p.id,
                                onSelected: (_) =>
                                    setLocal(() => platform = p.id),
                              ),
                          ],
                        ),
                        const Divider(height: 20),
                        TextField(
                          controller: urlCtrl,
                          decoration: const InputDecoration(
                            labelText: '自定义接口 URL（备选，留空使用易校园官方接口）',
                            hintText: 'https://...',
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: headerCtrl,
                          decoration: const InputDecoration(
                            labelText: '自定义鉴权请求头（如 Token: xxx）',
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: payloadCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: '自定义 POST 请求体（GET 留空）',
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('取消'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () async {
                              await controller.updateElectricityProfile(
                                cur.copyWith(
                                  building: buildCtrl.text.trim(),
                                  roomNo: roomCtrl.text.trim(),
                                  lowThresholdKwh:
                                      double.tryParse(threshCtrl.text.trim()) ??
                                      15.0,
                                  ecProxyUrl:
                                      ZutElectricityService.normalizeProxyUrl(
                                        proxyCtrl.text,
                                      ),
                                  shiroJID:
                                      ZutElectricityService.normalizeShiroJID(
                                        shiroCtrl.text,
                                      ),
                                  ecPlatform: platform,
                                  meterType: meterType,
                                  ecSchoolName: schoolName,
                                  ecAreaId: areaId,
                                  ecAreaName: areaName,
                                  ecBuildingCode: buildingCode,
                                  ecBuildingName: buildingName,
                                  ecFloorCode: floorCode,
                                  ecFloorName: floorName,
                                  ecRoomCode: roomCode,
                                  ecRoomName: roomName,
                                  apiEndpoint: urlCtrl.text.trim(),
                                  authHeader: headerCtrl.text.trim(),
                                  customPayload: payloadCtrl.text.trim(),
                                ),
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            child: const Text('保存配置'),
                          ),
                        ),
                      ],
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
