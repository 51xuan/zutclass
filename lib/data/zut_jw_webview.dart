import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/models/course.dart';
import 'zut_jw_parser.dart';

enum ZutPortalMode { schedule, idleClassrooms }

enum _ZutChannel { portal, webvpn, emapHome }

/// Interactive WebView for official Zhongyuan University of Technology portals.
///
/// Uses a 3-layer extraction strategy:
/// 1. Passive XHR/fetch capture of Wisedu timetable JSON responses.
/// 2. Active Wisedu `wdkb` API queries via `JavaScriptChannel` (`ZutBridge`).
/// 3. Synchronous rendered-DOM card parser (climbing from each time badge to
///    its enclosing single-course card container), verified on real ZUT cards.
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
  static const _buildTag = 'v1.0.5';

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

  static const _pageHooksJs = r'''
(function() {
  if (!window.__zutSameTabInstalled) {
    window.__zutSameTabInstalled = true;
    window.open = function(url) {
      if (url && typeof url === 'string') window.location.href = url;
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
  }

  if (!window.__zutNetHookInstalled) {
    window.__zutNetHookInstalled = true;
    window.__zutCapturedRows = [];
    window.__zutCapturedKeys = {};

    function collectFromJson(parsed) {
      if (!parsed || typeof parsed !== 'object') return;
      var d = parsed.datas || parsed;
      if (!d || typeof d !== 'object') return;
      var keys = Object.keys(d);
      for (var i = 0; i < keys.length; i++) {
        var bucket = d[keys[i]];
        var rows = Array.isArray(bucket) ? bucket : (bucket && Array.isArray(bucket.rows) ? bucket.rows : null);
        if (!rows) continue;
        for (var j = 0; j < rows.length; j++) {
          var r = rows[j];
          if (!r || typeof r !== 'object') continue;
          if (!(r.KCM || r.KCMC || r.SYXMMC) || !(r.SKXQ || r.XQ || r.KSJC || r.KSJCDM)) continue;
          var key = [
            r.KCM || r.KCMC || r.SYXMMC || '',
            r.SKXQ || r.XQ || '',
            r.KSJC || r.KSJCDM || '',
            r.JSJC || r.JSJCDM || '',
            r.ZCMC || r.SKZC || '',
            r.JASMC || r.SKDD || r.JXDD || ''
          ].join('|');
          if (!window.__zutCapturedKeys[key]) {
            window.__zutCapturedKeys[key] = true;
            window.__zutCapturedRows.push(r);
          }
        }
      }
    }

    var origOpen = XMLHttpRequest.prototype.open;
    var origSend = XMLHttpRequest.prototype.send;
    XMLHttpRequest.prototype.open = function(method, url) {
      this.__zutUrl = String(url || '');
      return origOpen.apply(this, arguments);
    };
    XMLHttpRequest.prototype.send = function() {
      this.addEventListener('load', function() {
        try {
          if (this.responseText && this.responseText.indexOf('"rows"') >= 0) {
            collectFromJson(JSON.parse(this.responseText));
          }
        } catch (_) {}
      });
      return origSend.apply(this, arguments);
    };

    if (window.fetch) {
      var origFetch = window.fetch;
      window.fetch = function() {
        return origFetch.apply(this, arguments).then(function(res) {
          try {
            res.clone().text().then(function(txt) {
              if (txt && txt.indexOf('"rows"') >= 0) {
                try { collectFromJson(JSON.parse(txt)); } catch (_) {}
              }
            }).catch(function(){});
          } catch (_) {}
          return res;
        });
      };
    }
  }
})();
''';

  /// Synchronous DOM extractor that climbs from every time-badge leaf up to
  /// its single enclosing course card container. Runs reliably even without
  /// async Promises or XHR.
  static const _syncDomExtractJs = r'''
(function() {
  try {
    var mapDay = {'1':1,'2':2,'3':3,'4':4,'5':5,'6':6,'7':7,'一':1,'二':2,'三':3,'四':4,'五':5,'六':6,'日':7,'天':7};
    var timeRe = /((?:\d+(?:-\d+)?周(?:\([单双]\))?[,，]?)+)[,，]\s*星期([1-7一二三四五六日天])[,，]\s*(\d+)\s*[-~]\s*(\d+)\s*节(?:[,，]\s*([^\n]+))?/;
    var timeReG = /((?:\d+(?:-\d+)?周(?:\([单双]\))?[,，]?)+)[,，]\s*星期([1-7一二三四五六日天])[,，]\s*(\d+)\s*[-~]\s*(\d+)\s*节/g;

    var docs = [document];
    try {
      var frames = document.querySelectorAll('iframe');
      for (var fi = 0; fi < frames.length; fi++) {
        if (frames[fi].contentDocument) docs.push(frames[fi].contentDocument);
      }
    } catch (_) {}

    // 1. Check passively captured Wisedu XHR rows first
    if (window.__zutCapturedRows && window.__zutCapturedRows.length > 0) {
      return JSON.stringify({
        ok: true,
        source: 'capture',
        host: window.location.host,
        payload: window.__zutCapturedRows
      });
    }

    // 2. Climb from each time-badge leaf element up to its single-card container
    var out = [];
    var seen = {};
    for (var di = 0; di < docs.length; di++) {
      var doc = docs[di];
      var all = doc.querySelectorAll('div, span, p, td, li');
      for (var i = 0; i < all.length; i++) {
        var el = all[i];
        var txt = (el.innerText || '').trim();
        if (!txt || txt.length > 260 || txt.indexOf('星期') < 0 || txt.indexOf('节') < 0) continue;
        if (!timeRe.test(txt)) continue;

        // Ensure `el` is a leaf time-line element (no child itself matches timeRe)
        var hasMatchingChild = false;
        for (var ci = 0; ci < el.children.length; ci++) {
          var ct = (el.children[ci].innerText || '').trim();
          if (ct && timeRe.test(ct)) { hasMatchingChild = true; break; }
        }
        if (hasMatchingChild) continue;

        // Climb up to enclosing single-course card (still containing exactly 1 time match)
        var card = el;
        for (var step = 0; step < 4; step++) {
          var parent = card.parentElement;
          if (!parent) break;
          var tag = parent.tagName;
          if (tag === 'TABLE' || tag === 'TBODY' || tag === 'TR' || tag === 'BODY' || tag === 'HTML') break;
          var pt = (parent.innerText || '').trim();
          if (!pt || pt.length > 420) break;
          var matches = pt.match(timeReG);
          if (!matches || matches.length !== 1) break;
          card = parent;
        }

        var cardText = (card.innerText || '').trim();
        var m = timeRe.exec(cardText);
        if (!m) continue;

        var lines = cardText.split(/\n+/).map(function(s){ return s.trim(); }).filter(Boolean);
        var timeIdx = -1;
        for (var li = 0; li < lines.length; li++) {
          if (timeRe.test(lines[li])) { timeIdx = li; break; }
        }
        var before = timeIdx > 0 ? lines.slice(0, timeIdx) : [];
        var after = timeIdx >= 0 ? lines.slice(timeIdx + 1) : [];

        var nameParts = before.slice();
        var teacher = '';
        if (nameParts.length >= 2) {
          teacher = nameParts.pop();
        }
        var name = nameParts.join(' ')
          .replace(/^实\s*/, '')
          .replace(/^[A-Z]{1,4}\d{5,}\s+/, '')
          .trim();
        if (!name) name = '未命名课程';

        var room = (m[5] || '').trim();
        if (!room && after.length > 0) room = after.join(' ').trim();

        var day = mapDay[m[2]] || 1;
        var start = parseInt(m[3], 10);
        var end = parseInt(m[4], 10);
        var weeksText = m[1];
        var key = [name, day, start, end, weeksText, room].join('|');
        if (seen[key]) continue;
        seen[key] = true;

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

    return JSON.stringify({
      ok: out.length > 0,
      source: 'dom',
      host: window.location.host,
      path: window.location.pathname,
      payload: out
    });
  } catch (e) {
    return JSON.stringify({ok: false, error: 'DOM解析异常: ' + String(e)});
  }
})()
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
            _controller.runJavaScript(_pageHooksJs).catchError((_) {});
          },
          onPageFinished: (url) async {
            if (!mounted) return;
            try {
              await _controller.runJavaScript(_pageHooksJs);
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
                    '已登录！请在页面内点开「我的课表」（看到课表后再点底部提取）';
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

  Map<String, dynamic>? _decodeJsResult(Object raw) {
    try {
      var text = raw.toString().trim();
      if (text.startsWith('"') && text.endsWith('"')) {
        text = jsonDecode(text) as String;
      }
      final decoded = jsonDecode(text);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  Future<void> _extractSchedule() async {
    if (_extracting) return;
    setState(() {
      _extracting = true;
      _statusNote = '正在读取课表（接口 + 页面直采）...';
    });

    try {
      // Layer 1 & 2: Try async Wisedu API via ZutBridge first (6s timeout)
      Map<String, dynamic>? winner;
      final completer = Completer<String>();
      _pendingExtract = completer;

      const apiJs = r'''
(async function() {
  function send(obj) {
    try { ZutBridge.postMessage(JSON.stringify(obj)); } catch (_) {}
  }
  try {
    const href = window.location.href;
    const match = href.match(/^(https?:\/\/[^#?]+?\/sys\/wdkb\/)/i);
    const base = match ? match[1] : '/jwapp/sys/wdkb/';
    const headers = {
      'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
      'X-Requested-With': 'XMLHttpRequest'
    };

    let xnxqdm = '';
    try {
      const tRes = await fetch(base + 'modules/jshkcb/dqxnxq.do', {
        method: 'POST', credentials: 'include', headers
      });
      if (tRes.ok) {
        const tj = await tRes.json();
        const rows = (tj && tj.datas && tj.datas.dqxnxq && tj.datas.dqxnxq.rows) || [];
        if (rows.length > 0) xnxqdm = rows[0].DM || rows[0].XNXQDM || '';
      }
    } catch (_) {}
    if (!xnxqdm) {
      const m = (document.body.innerHTML || '').match(/20\d{2}-20\d{2}-[12]/);
      if (m) xnxqdm = m[0];
    }

    const body = xnxqdm ? ('XNXQDM=' + encodeURIComponent(xnxqdm)) : '';
    const merged = [];
    const seen = new Set();
    const statuses = [];
    for (const ep of [
      'modules/xskcb/xskcb.do',
      'modules/xskcb/cxxszhxqkb.do',
      'modules/xskcb/xsjxkcb.do',
      'modules/xskcb/xskcsj.do'
    ]) {
      try {
        const r = await fetch(base + ep, {
          method: 'POST', credentials: 'include', headers, body
        });
        statuses.push(ep.split('/').pop() + ':' + r.status);
        if (!r.ok) continue;
        const j = await r.json();
        const d = j && j.datas;
        if (!d) continue;
        for (const k of Object.keys(d)) {
          const rows = d[k] && d[k].rows;
          if (!Array.isArray(rows)) continue;
          for (const row of rows) {
            if (!row || typeof row !== 'object') continue;
            const key = [
              row.KCM || row.KCMC || row.SYXMMC || '',
              row.SKXQ || row.XQ || '',
              row.KSJC || row.KSJCDM || '',
              row.JSJC || row.JSJCDM || '',
              row.ZCMC || row.SKZC || '',
              row.JASMC || row.SKDD || row.JXDD || ''
            ].join('|');
            if (!seen.has(key)) {
              seen.add(key);
              merged.push(row);
            }
          }
        }
      } catch (_) {}
    }
    send({ok: merged.length > 0, source: 'api', host: window.location.host, statuses: statuses.join(','), payload: merged});
  } catch (e) {
    send({ok: false, source: 'api', error: String(e)});
  }
})();
''';

      await _controller.runJavaScript(apiJs);
      final apiRaw = await completer.future.timeout(
        const Duration(seconds: 6),
        onTimeout: () => '',
      );
      if (apiRaw.isNotEmpty) {
        final decoded = _decodeJsResult(apiRaw);
        if (decoded != null && decoded['ok'] == true) {
          winner = decoded;
        }
      }

      // Layer 3: Always fall back to synchronous captured-XHR + DOM card parser
      Map<String, dynamic>? domResult;
      if (winner == null) {
        final syncRaw = await _controller.runJavaScriptReturningResult(
          _syncDomExtractJs,
        );
        domResult = _decodeJsResult(syncRaw);
        if (domResult != null && domResult['ok'] == true) {
          winner = domResult;
        }
      }

      if (winner == null) {
        final host = domResult?['host'] ?? Uri.tryParse(_currentUrl)?.host ?? '';
        final path = domResult?['path'] ?? Uri.tryParse(_currentUrl)?.path ?? '';
        if (mounted) {
          setState(() {
            _statusNote =
                '未提取到课表（$_buildTag · $host$path）。请确认页面已显示出课程卡片后再点提取。';
          });
        }
        return;
      }

      final courses = ZutJwParser.parseWiseduJson(
        jsonEncode(winner['payload']),
      );
      if (courses.isEmpty) {
        if (mounted) {
          setState(() => _statusNote = '提取到的课程列表为空，请切换学期视图后重试');
        }
        return;
      }

      if (!mounted) return;
      final sourceTag = switch (winner['source']) {
        'api' => '教务接口',
        'capture' => '会话捕获',
        _ => '页面直采',
      };
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('已提取 ${courses.length} 条课程（$sourceTag）'),
          content: SizedBox(
            width: double.maxFinite,
            height: 280,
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
        setState(() => _statusNote = '提取异常（$_buildTag）：$e');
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
        title: Text(
          isSchedule ? '中工教务导入 $_buildTag' : '中工官方空闲教室 $_buildTag',
        ),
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
