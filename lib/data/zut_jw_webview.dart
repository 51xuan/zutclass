import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/models/course.dart';
import 'zut_jw_parser.dart';

enum ZutPortalMode { schedule, idleClassrooms }

enum _ZutChannel { portal, webvpn, emapHome }

/// Interactive WebView for official Zhongyuan University of Technology portals.
/// Uses a `JavaScriptChannel` (`ZutBridge`) so async `fetch()` calls resolve
/// cleanly on Android WebView (where `evaluateJavascript` cannot await Promises),
/// paired with a rendered-DOM fallback extractor for Wisedu `wdkb` cards.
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
  Completer<String>? _pendingExtract;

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
    return _currentUrl.toLowerCase().contains('zut.edu.cn');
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
      ..addJavaScriptChannel(
        'ZutBridge',
        onMessageReceived: (message) {
          final completer = _pendingExtract;
          if (completer != null && !completer.isCompleted) {
            completer.complete(message.message);
          }
        },
      )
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
      _statusNote = '正在读取当前学期课表数据...';
    });

    final completer = Completer<String>();
    _pendingExtract = completer;

    const js = r'''
(async function() {
  function send(obj) {
    try {
      ZutBridge.postMessage(JSON.stringify(obj));
    } catch (e) {}
  }

  function parseDayNum(ch) {
    const map = {'1':1,'2':2,'3':3,'4':4,'5':5,'6':6,'7':7,'一':1,'二':2,'三':3,'四':4,'五':5,'六':6,'日':7,'天':7};
    return map[ch] || 1;
  }

  function extractFromDom() {
    const out = [];
    const seen = new Set();
    const docs = [document];
    try {
      for (const f of document.querySelectorAll('iframe')) {
        if (f.contentDocument) docs.push(f.contentDocument);
      }
    } catch (_) {}

    const timeRe = /((?:\d+(?:-\d+)?周(?:\([单双]\))?[,，]?)+)[,，]\s*星期([1-7一二三四五六日天])[,，]\s*(\d+)\s*[-~]\s*(\d+)\s*节(?:[,，]\s*([^\n]+))?/;

    for (const doc of docs) {
      // Look for smallest card containers that include a schedule time pattern.
      const candidates = doc.querySelectorAll('div, td, li');
      for (const el of candidates) {
        const text = (el.innerText || '').trim();
        if (!text || text.length > 350 || !text.includes('星期') || !text.includes('节')) continue;
        // Skip outer containers that wrap multiple cards
        let childMatch = false;
        for (const ch of el.children) {
          const ct = (ch.innerText || '').trim();
          if (ct && timeRe.test(ct)) {
            childMatch = true;
            break;
          }
        }
        if (childMatch) continue;

        const m = timeRe.exec(text);
        if (!m) continue;

        const lines = text.split(/\n+/).map(s => s.trim()).filter(Boolean);
        const timeLineIdx = lines.findIndex(l => timeRe.test(l));
        const before = timeLineIdx > 0 ? lines.slice(0, timeLineIdx) : [];
        const after = timeLineIdx >= 0 ? lines.slice(timeLineIdx + 1) : [];

        let name = before.length > 0 ? before[0] : '未命名课程';
        name = name.replace(/^实\s*/, '').replace(/^[A-Z]{1,4}\d{5,}\s+/, '').trim();
        let teacher = '';
        if (before.length >= 2) {
          teacher = before[before.length - 1];
          if (before.length >= 3) {
            name = before.slice(0, before.length - 1).join(' ').replace(/^实\s*/, '').trim();
          }
        }
        let room = (m[5] || '').trim();
        if (!room && after.length > 0) {
          room = after.join(' ').trim();
        }

        const weeksText = m[1];
        const day = parseDayNum(m[2]);
        const start = parseInt(m[3], 10);
        const end = parseInt(m[4], 10);
        const key = [name, day, start, end, weeksText, room].join('|');
        if (seen.has(key)) continue;
        seen.add(key);

        out.push({
          KCM: name,
          SKJS: teacher,
          JASMC: room,
          SKXQ: day,
          KSJC: start,
          JSJC: end,
          ZCMC: weeksText
        });
      }
    }
    return out;
  }

  try {
    const href = window.location.href;
    const marker = '/jwapp/sys/wdkb/';
    let base = '';
    const idx = href.indexOf(marker);
    if (idx >= 0) {
      base = href.substring(0, idx + marker.length);
    } else {
      base = '/jwapp/sys/wdkb/';
    }

    const commonHeaders = {
      'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
      'X-Requested-With': 'XMLHttpRequest'
    };

    let xnxqdm = '';
    try {
      const termRes = await fetch(base + 'modules/jshkcb/dqxnxq.do', {
        method: 'POST',
        credentials: 'include',
        headers: commonHeaders
      });
      if (termRes.ok) {
        const termJson = await termRes.json();
        const rows = (termJson && termJson.datas && termJson.datas.dqxnxq && termJson.datas.dqxnxq.rows) || [];
        if (rows.length > 0) xnxqdm = rows[0].DM || rows[0].XNXQDM || '';
      }
    } catch (_) {}

    // Also try reading selected semester code directly from page dropdown if present
    if (!xnxqdm) {
      try {
        const m = document.body.innerHTML.match(/20\d{2}-20\d{2}-[12]/);
        if (m) xnxqdm = m[0];
      } catch (_) {}
    }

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

    if (mergedRows.length > 0) {
      send({ok: true, source: 'api', xnxqdm: xnxqdm, payload: mergedRows});
      return;
    }

    // Fallback: parse the already-rendered Wisedu timetable cards from DOM
    const domRows = extractFromDom();
    if (domRows.length > 0) {
      send({ok: true, source: 'dom', xnxqdm: xnxqdm, payload: domRows});
      return;
    }

    send({
      ok: false,
      error: '未在当前页面(' + window.location.host + ')提取到课表，请确认已展开显示完整课表后再点提取。'
    });
  } catch (e) {
    send({ok: false, error: '脚本异常: ' + String(e)});
  }
})();
''';

    try {
      await _controller.runJavaScript(js);
      final raw = await completer.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () => jsonEncode({'ok': false, 'error': '提取超时，请重试'}),
      );
      final wrapper = jsonDecode(raw) as Map<String, dynamic>;
      if (wrapper['ok'] != true) {
        if (mounted) {
          setState(() => _statusNote = '${wrapper['error'] ?? '提取失败'}');
        }
        return;
      }
      final courses = ZutJwParser.parseWiseduJson(
        jsonEncode(wrapper['payload']),
      );
      if (courses.isEmpty) {
        if (mounted) {
          setState(() {
            _statusNote = '未解析出有效课程，请确认页面已显示课表后重试';
          });
        }
        return;
      }
      if (!mounted) return;
      final sourceTag = wrapper['source'] == 'dom' ? '页面解析' : '教务接口';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('已提取 ${courses.length} 条课程（$sourceTag）'),
          content: SizedBox(
            width: double.maxFinite,
            height: 260,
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
      _pendingExtract = null;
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
