import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/models/course.dart';
import 'zut_jw_parser.dart';

enum ZutPortalMode { schedule, idleClassrooms }

enum _ZutChannel { portal, webvpn, campusJw }

/// Interactive WebView for official Zhongyuan University of Technology portals:
/// - Primary (5G/IPv6 + Wi-Fi): https://i.zut.edu.cn/jwapp/sys/wdkb/*default/index.do
/// - Idle Classrooms:           https://i.zut.edu.cn/jwapp/sys/kxjas/*default/index.do
/// - WebVPN fallback:           https://wpn.zut.edu.cn/login?cas_login=true
/// - Campus-only alias:         https://jw.zut.edu.cn/jwapp/sys/wdkb/*default/index.do
///
/// The student completes the official authserver.zut.edu.cn login and slider
/// verification directly; once authenticated, a single tap extracts the
/// structured timetable via Wisedu's standard wdkb endpoints.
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
  static const _wdkbPath = '/jwapp/sys/wdkb/*default/index.do';
  static const _kxjasPath = '/jwapp/sys/kxjas/*default/index.do';

  late final WebViewController _controller;
  _ZutChannel _channel = _ZutChannel.portal;
  String _currentUrl = '';
  double _progress = 0;
  bool _extracting = false;
  bool _pageHasError = false;
  String? _statusNote;

  String _urlFor(_ZutChannel channel) {
    final path = widget.mode == ZutPortalMode.schedule ? _wdkbPath : _kxjasPath;
    return switch (channel) {
      _ZutChannel.portal => 'https://i.zut.edu.cn$path',
      _ZutChannel.webvpn => 'https://wpn.zut.edu.cn/login?cas_login=true',
      _ZutChannel.campusJw => 'https://jw.zut.edu.cn$path',
    };
  }

  bool get _canExtract {
    if (_pageHasError) return false;
    final lower = _currentUrl.toLowerCase();
    if (lower.contains('authserver.zut.edu.cn') || lower.contains('/login')) {
      return false;
    }
    return lower.contains('i.zut.edu.cn') ||
        lower.contains('jw.zut.edu.cn') ||
        lower.contains('wpn.zut.edu.cn');
  }

  @override
  void initState() {
    super.initState();
    final initialUrl = _urlFor(_channel);
    _currentUrl = initialUrl;

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p / 100.0);
          },
          onPageStarted: (url) {
            if (mounted) {
              setState(() {
                _currentUrl = url;
                _pageHasError = false;
              });
            }
          },
          onPageFinished: (url) async {
            if (!mounted) return;
            var hasError = false;
            try {
              final check = await _controller.runJavaScriptReturningResult(
                r"(function(){var t=(document.body&&document.body.innerText)||''; return t.indexOf('出错啦')>=0||t.indexOf('错误代码：502')>=0||t.indexOf('没有对IPv6进行发布')>=0;})()",
              );
              hasError = check == true || '$check' == 'true';
            } catch (_) {}
            if (!mounted) return;
            setState(() {
              _currentUrl = url;
              _pageHasError = hasError;
              if (hasError) {
                _statusNote =
                    '当前线路返回错误，请切换上方「融合门户」或「WebVPN」线路重试';
              } else if (url.contains('authserver.zut.edu.cn')) {
                _statusNote = '请在页面中完成中原工学院统一身份认证登录与滑块验证';
              } else if (url.contains('wpn.zut.edu.cn') &&
                  !url.contains('wdkb')) {
                _statusNote =
                    'WebVPN 登录后，请先在门户里点开「我的课表」，再点下方提取按钮';
              } else if (_canExtract) {
                _statusNote = widget.mode == ZutPortalMode.schedule
                    ? '已进入中原工学院教务系统，点击下方按钮一键提取本学期课表'
                    : '已进入中原工学院空闲教室查询系统';
              }
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(initialUrl));
  }

  void _switchChannel(_ZutChannel next) {
    setState(() {
      _channel = next;
      _pageHasError = false;
      _statusNote = '正在切换到${_channelLabel(next)}...';
    });
    _controller.loadRequest(Uri.parse(_urlFor(next)));
  }

  String _channelLabel(_ZutChannel c) => switch (c) {
    _ZutChannel.portal => '融合门户 (推荐)',
    _ZutChannel.webvpn => 'WebVPN',
    _ZutChannel.campusJw => '校内教务',
  };

  Future<void> _extractSchedule() async {
    if (_extracting) return;
    setState(() {
      _extracting = true;
      _statusNote = '正在读取当前学期与个人课表数据...';
    });

    const js = r'''
(async function() {
  try {
    const href = window.location.href;
    const marker = '/jwapp/sys/wdkb/';
    const idx = href.indexOf(marker);
    const base = idx >= 0 ? href.substring(0, idx + marker.length) : '/jwapp/sys/wdkb/';

    const termRes = await fetch(base + 'modules/jshkcb/dqxnxq.do', {
      method: 'POST',
      credentials: 'include',
      headers: {'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'}
    });
    const termJson = await termRes.json();
    const rows = (termJson && termJson.datas && termJson.datas.dqxnxq && termJson.datas.dqxnxq.rows) || [];
    const xnxqdm = rows.length > 0 ? (rows[0].DM || rows[0].XNXQDM || '') : '';

    const body = xnxqdm ? ('XNXQDM=' + encodeURIComponent(xnxqdm)) : '';
    let kbRes = await fetch(base + 'modules/xskcb/xskcb.do', {
      method: 'POST',
      credentials: 'include',
      headers: {'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'},
      body
    });
    let kbJson = await kbRes.json();
    const primaryRows = (kbJson && kbJson.datas && kbJson.datas.xskcb && kbJson.datas.xskcb.rows) || [];
    if (!primaryRows.length) {
      kbRes = await fetch(base + 'modules/xskcb/cxxszhxqkb.do', {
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
            _statusNote = '未检测到课程数据，请确认页面已显示个人课表后再点击提取';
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
    final scheme = Theme.of(context).colorScheme;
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
            child: Row(
              children: [
                for (final ch in _ZutChannel.values) ...[
                  ChoiceChip(
                    label: Text(_channelLabel(ch)),
                    selected: _channel == ch,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => _switchChannel(ch),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          if (_statusNote != null)
            Material(
              color: _pageHasError
                  ? scheme.errorContainer
                  : scheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      _pageHasError
                          ? Icons.error_outline_rounded
                          : (_canExtract
                                ? Icons.verified_user_outlined
                                : Icons.lock_outline_rounded),
                      size: 18,
                      color: _pageHasError ? scheme.error : null,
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
                  onPressed: (_canExtract && !_extracting)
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
                    _canExtract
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
