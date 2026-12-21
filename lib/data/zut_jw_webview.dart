import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/models/course.dart';
import 'zut_jw_parser.dart';

enum ZutPortalMode { schedule, idleClassrooms }

enum _ZutChannel { portal, webvpn, emapHome }

/// Interactive WebView for official Zhongyuan University of Technology portals:
/// - Primary (`i.zut.edu.cn/login`): Enters 中原工学院网上办事服务大厅 so Wisedu
///   issues the proper `_WEU` app-bound cookie via `/appShow?appId=...` (avoiding 403).
/// - WebVPN (`wpn.zut.edu.cn/login?cas_login=true`): Works on 5G/off-campus networks.
/// - EmapHome (`i.zut.edu.cn/jwapp/sys/emaphome/portal/index.do`): Direct JW portal.
///
/// Injects a same-tab navigation shim (`window.open` & `target="_blank"`) so
/// clicking app cards inside 融合门户 or WebVPN opens cleanly inside this WebView.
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
  late final WebViewController _controller;
  _ZutChannel _channel = _ZutChannel.portal;
  String _currentUrl = '';
  double _progress = 0;
  bool _extracting = false;
  bool _pageHasError = false;
  String? _statusNote;

  String _urlFor(_ZutChannel channel) {
    return switch (channel) {
      _ZutChannel.portal => 'https://i.zut.edu.cn/login',
      _ZutChannel.webvpn => 'https://wpn.zut.edu.cn/login?cas_login=true',
      _ZutChannel.emapHome =>
        'https://i.zut.edu.cn/jwapp/sys/emaphome/portal/index.do',
    };
  }

  bool get _isOnLogin {
    final lower = _currentUrl.toLowerCase();
    return lower.contains('authserver.zut.edu.cn') ||
        lower.endsWith('/login') ||
        lower.contains('/login?');
  }

  bool get _isOnWdkb => _currentUrl.toLowerCase().contains('wdkb');

  bool get _canExtract {
    if (_pageHasError) return false;
    if (_isOnWdkb) return true;
    if (_isOnLogin) return false;
    final lower = _currentUrl.toLowerCase();
    return lower.contains('zut.edu.cn');
  }

  static const _sameTabShimJs = r'''
(function() {
  if (window.__zutSameTabInstalled) return;
  window.__zutSameTabInstalled = true;
  window.open = function(url) {
    if (url && typeof url === 'string') {
      window.location.href = url;
    }
    return window;
  };
  document.addEventListener('click', function(e) {
    var el = e.target;
    while (el && el.tagName !== 'A') el = el.parentElement;
    if (el && el.href && el.target === '_blank') {
      e.preventDefault();
      window.location.href = el.href;
    }
  }, true);
})();
''';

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
            try {
              await _controller.runJavaScript(_sameTabShimJs);
            } catch (_) {}

            var hasError = false;
            try {
              final check = await _controller.runJavaScriptReturningResult(
                r"(function(){var t=(document.body&&document.body.innerText)||''; return t.indexOf('出错啦')>=0||t.indexOf('错误代码：502')>=0||t.indexOf('没有对IPv6进行发布')>=0||t.indexOf('错误403')>=0||t.indexOf('无权限，服务器拒绝处理')>=0;})()",
              );
              hasError = check == true || '$check' == 'true';
            } catch (_) {}

            if (!mounted) return;
            setState(() {
              _currentUrl = url;
              _pageHasError = hasError;
              if (hasError) {
                _statusNote =
                    '当前页面受限(403/502)，请切换上方「融合门户」或「WebVPN」并从大厅点开「我的课表」';
              } else if (_isOnLogin) {
                _statusNote = '请在页面中完成中原工学院统一身份认证登录与滑块验证';
              } else if (_isOnWdkb) {
                _statusNote = '已打开「我的课表」！点击下方按钮一键提取本学期课表';
              } else if (widget.mode == ZutPortalMode.idleClassrooms) {
                _statusNote = '登录大厅后，搜索或点击「空闲教室」即可查看实时空教室';
              } else {
                _statusNote =
                    '已登录！请在页面内点开「我的课表」（或直接点下方按钮尝试自动定位提取）';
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
    _ZutChannel.emapHome => '教务大厅',
  };

  Future<void> _extractSchedule() async {
    if (_extracting) return;
    setState(() {
      _extracting = true;
      _statusNote = '正在查找课表应用权限并提取当前学期课表...';
    });

    const js = r'''
(async function() {
  try {
    const href = window.location.href;
    const marker = '/jwapp/sys/wdkb/';
    let base = '';
    const idx = href.indexOf(marker);
    if (idx >= 0) {
      base = href.substring(0, idx + marker.length);
    } else {
      // On portal homepage (i.zut.edu.cn/new/index.html), try locating wdkb appId
      // and calling /appShow?appId=... first so Wisedu issues the app-bound _WEU cookie.
      try {
        const searchRes = await fetch('/jsonp/serviceSearchCustom.json?searchKey=%E8%AF%BE%E8%A1%A8&pageNumber=1&pageSize=20', {
          credentials: 'include'
        });
        if (searchRes.ok) {
          const sJson = await searchRes.json();
          const list = (sJson && sJson.hasLogin !== false && (sJson.data || sJson.rows || (sJson.datas && sJson.datas.rows))) || [];
          for (const app of list) {
            const name = String(app.appName || app.name || '');
            const url = String(app.openUrl || app.appUrl || '');
            const appId = String(app.appId || app.id || '');
            if ((name.includes('我的课表') || url.includes('wdkb')) && appId) {
              await fetch('/appShow?appId=' + encodeURIComponent(appId), { credentials: 'include' });
              break;
            }
          }
        }
      } catch (_) {}
      base = '/jwapp/sys/wdkb/';
    }

    const commonHeaders = {
      'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
      'X-Requested-With': 'XMLHttpRequest'
    };

    const termRes = await fetch(base + 'modules/jshkcb/dqxnxq.do', {
      method: 'POST',
      credentials: 'include',
      headers: commonHeaders
    });
    if (termRes.status === 403) {
      return JSON.stringify({
        ok: false,
        needOpenApp: true,
        error: '需要先在上方网页中点开「我的课表」应用获取权限(_WEU)，打开看到课表后再点提取！'
      });
    }
    const termText = await termRes.text();
    let xnxqdm = '';
    try {
      const termJson = JSON.parse(termText);
      const rows = (termJson && termJson.datas && termJson.datas.dqxnxq && termJson.datas.dqxnxq.rows) || [];
      if (rows.length > 0) xnxqdm = rows[0].DM || rows[0].XNXQDM || '';
    } catch (_) {}

    const body = xnxqdm ? ('XNXQDM=' + encodeURIComponent(xnxqdm)) : '';
    const mergedRows = [];
    const seenKeys = new Set();
    const endpoints = [
      'modules/xskcb/xskcb.do',
      'modules/xskcb/cxxszhxqkb.do',
      'modules/xskcb/xsjxkcb.do',
      'modules/xskcb/xskcsj.do'
    ];
    for (const ep of endpoints) {
      try {
        const kbRes = await fetch(base + ep, {
          method: 'POST',
          credentials: 'include',
          headers: commonHeaders,
          body
        });
        if (!kbRes.ok) continue;
        const parsed = await kbRes.json();
        const d = parsed && parsed.datas;
        if (!d || typeof d !== 'object') continue;
        for (const k of Object.keys(d)) {
          const rows = d[k] && d[k].rows;
          if (!Array.isArray(rows)) continue;
          for (const r of rows) {
            if (!r || typeof r !== 'object') continue;
            const key = [
              r.KCM || r.KCMC || r.SYXMMC || '',
              r.SKXQ || r.XQ || '',
              r.KSJC || r.KSJCDM || '',
              r.JSJC || r.JSJCDM || '',
              r.ZCMC || r.SKZC || '',
              r.JASMC || r.SKDD || r.JXDD || ''
            ].join('|');
            if (!seenKeys.has(key)) {
              seenKeys.add(key);
              mergedRows.push(r);
            }
          }
        }
      } catch (_) {}
    }

    if (mergedRows.length === 0) {
      return JSON.stringify({
        ok: false,
        needOpenApp: true,
        error: '当前地址(' + window.location.host + ')未返回课表接口数据，请确认已点开「我的课表」且页面已显示课程后重试。'
      });
    }
    return JSON.stringify({ok: true, xnxqdm: xnxqdm, payload: mergedRows});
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
        if (mounted) {
          setState(() => _statusNote = '${wrapper['error'] ?? '提取未成功，请先点开我的课表'}');
        }
        return;
      }
      final courses = ZutJwParser.parseWiseduJson(
        jsonEncode(wrapper['payload']),
      );
      if (courses.isEmpty) {
        if (mounted) {
          setState(() {
            _statusNote = '未检测到课程数据，请先在页面点开「我的课表」看到课程后再点提取';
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
            tooltip: '网页后退',
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            onPressed: () async {
              if (await _controller.canGoBack()) {
                await _controller.goBack();
              }
            },
          ),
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
                          : (_isOnWdkb
                                ? Icons.verified_user_outlined
                                : Icons.info_outline_rounded),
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
                    _isOnWdkb
                        ? '一键提取当前学期课表'
                        : (_canExtract
                              ? '尝试提取课表（建议先点开“我的课表”）'
                              : '请先完成上方中工统一身份认证登录'),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
