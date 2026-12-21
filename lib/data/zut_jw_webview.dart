import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/models/course.dart';
import 'zut_jw_parser.dart';

enum ZutPortalMode { schedule, idleClassrooms }

/// Interactive WebView for official Zhongyuan University of Technology portals:
/// - Schedule: https://jw.zut.edu.cn/jwapp/sys/wdkb/*default/index.do
/// - Idle Classrooms: https://jw.zut.edu.cn/jwapp/sys/kxjas/*default/index.do
///
/// The student completes the official authserver.zut.edu.cn login and slider
/// verification directly; once authenticated on jw.zut.edu.cn, a single tap
/// extracts the structured timetable via Wisedu's standard wdkb endpoints.
class ZutJwWebViewScreen extends StatefulWidget {
  const ZutJwWebViewScreen({
    super.key,
    this.mode = ZutPortalMode.schedule,
  });

  final ZutPortalMode mode;

  @override
  State<ZutJwWebViewScreen> createState() => _ZutJwWebViewScreenState();
}

class _ZutJwWebViewScreenState extends State<ZutJwWebViewScreen> {
  static const _scheduleUrl =
      'https://jw.zut.edu.cn/jwapp/sys/wdkb/*default/index.do';
  static const _classroomUrl =
      'https://jw.zut.edu.cn/jwapp/sys/kxjas/*default/index.do';

  late final WebViewController _controller;
  String _currentUrl = '';
  double _progress = 0;
  bool _extracting = false;
  String? _statusNote;

  bool get _onJwHost => _currentUrl.contains('jw.zut.edu.cn');

  @override
  void initState() {
    super.initState();
    final initialUrl = widget.mode == ZutPortalMode.schedule
        ? _scheduleUrl
        : _classroomUrl;
    _currentUrl = initialUrl;

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p / 100.0);
          },
          onPageStarted: (url) {
            if (mounted) setState(() => _currentUrl = url);
          },
          onPageFinished: (url) {
            if (mounted) {
              setState(() {
                _currentUrl = url;
                if (url.contains('authserver.zut.edu.cn')) {
                  _statusNote = '请在页面中完成中原工学院统一身份认证登录';
                } else if (url.contains('jw.zut.edu.cn')) {
                  _statusNote = widget.mode == ZutPortalMode.schedule
                      ? '已登录教务系统，点击下方按钮一键提取本学期课表'
                      : '已进入中原工学院空闲教室查询系统';
                }
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(initialUrl));
  }

  Future<void> _extractSchedule() async {
    if (_extracting) return;
    setState(() {
      _extracting = true;
      _statusNote = '正在向 jw.zut.edu.cn 读取当前学期与个人课表...';
    });

    const js = r'''
(async function() {
  try {
    const termRes = await fetch('/jwapp/sys/wdkb/modules/jshkcb/dqxnxq.do', {
      method: 'POST',
      credentials: 'include',
      headers: {'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'}
    });
    const termJson = await termRes.json();
    const rows = (termJson && termJson.datas && termJson.datas.dqxnxq && termJson.datas.dqxnxq.rows) || [];
    const xnxqdm = rows.length > 0 ? (rows[0].DM || rows[0].XNXQDM || '') : '';

    const body = xnxqdm ? ('XNXQDM=' + encodeURIComponent(xnxqdm)) : '';
    let kbRes = await fetch('/jwapp/sys/wdkb/modules/xskcb/xskcb.do', {
      method: 'POST',
      credentials: 'include',
      headers: {'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'},
      body
    });
    let kbJson = await kbRes.json();
    const primaryRows = (kbJson && kbJson.datas && kbJson.datas.xskcb && kbJson.datas.xskcb.rows) || [];
    if (!primaryRows.length) {
      kbRes = await fetch('/jwapp/sys/wdkb/modules/xskcb/cxxszhxqkb.do', {
        method: 'POST',
        credentials: 'include',
        headers: {'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'},
        body
      });
      kbJson = await kbRes.json();
    }
    return JSON.stringify({ok: true, xnxqdm: xnxqdm, payload: kbJson});
  } catch (e) {
    return JSON.stringify({ok: false, error: String(e)});
  }
})()
''';

    try {
      final raw = await _controller.runJavaScriptReturningResult(js);
      var text = raw.toString();
      if (text.startsWith('"') && text.endsWith('"')) {
        text = jsonDecode(text) as String;
      }
      final wrapper = jsonDecode(text) as Map<String, dynamic>;
      if (wrapper['ok'] != true) {
        throw Exception(wrapper['error'] ?? '教务返回异常');
      }
      final courses = ZutJwParser.parseWiseduJson(
        jsonEncode(wrapper['payload']),
      );
      if (courses.isEmpty) {
        if (mounted) {
          setState(() {
            _statusNote = '未检测到课程数据，请确认页面已显示课表后重试';
          });
        }
        return;
      }
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('已提取 ${courses.length} 条课程记录'),
          content: SizedBox(
            width: double.maxFinite,
            height: 240,
            child: ListView.separated(
              itemCount: courses.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final c = courses[i];
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(c.name),
                  subtitle: Text(
                    '${weekdayFullNames[c.dayOfWeek - 1]} ${c.startSection}-${c.endSection}节 · ${c.room} · ${c.weeksLabel}',
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('覆盖导入课表'),
            ),
          ],
        ),
      );
      if (confirmed == true && mounted) {
        Navigator.pop<List<Course>>(context, courses);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusNote = '提取失败：$e');
      }
    } finally {
      if (mounted) setState(() => _extracting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSchedule = widget.mode == ZutPortalMode.schedule;
    return Scaffold(
      appBar: AppBar(
        title: Text(isSchedule ? '中工教务导入课表' : '中工官方空闲教室'),
        actions: [
          IconButton(
            tooltip: '刷新',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _controller.reload(),
          ),
        ],
        bottom: _progress < 1
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _progress),
              )
            : null,
      ),
      body: Column(
        children: [
          if (_statusNote != null)
            Material(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      _onJwHost
                          ? Icons.verified_user_outlined
                          : Icons.lock_outline_rounded,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _statusNote!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
      bottomNavigationBar: isSchedule
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: (_onJwHost && !_extracting)
                      ? _extractSchedule
                      : null,
                  icon: _extracting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_done_rounded),
                  label: Text(
                    _onJwHost
                        ? '一键提取当前学期课表'
                        : '请先完成上方中工统一身份认证登录',
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
