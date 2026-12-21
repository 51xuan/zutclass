import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/models/course.dart';
import '../core/models/exam_model.dart';
import '../core/models/grade_model.dart';
import 'zut_jw_parser.dart';

enum ZutPortalMode { schedule, grades, exams, idleClassrooms }

enum _ZutChannel { portal, webvpn, emapHome }

/// Unified interactive WebView for official Zhongyuan University of Technology
/// Wisedu Ehall portals:
/// - `schedule` (`wdkb`): returns `List<Course>`
/// - `grades` (`cjcx`): returns `List<GradeRecord>`
/// - `exams` (`wdksap`): returns `List<ExamItem>`
/// - `idleClassrooms` (`kxjas`): interactive browsing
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
  static const _buildTag = 'v2.2.0';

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

  bool get _isOnTargetApp {
    final lower = _currentUrl.toLowerCase();
    return switch (widget.mode) {
      ZutPortalMode.schedule => lower.contains('wdkb'),
      ZutPortalMode.grades => lower.contains('cjcx'),
      ZutPortalMode.exams =>
        lower.contains('wdksap') || lower.contains('ksap'),
      ZutPortalMode.idleClassrooms => lower.contains('kxjas'),
    };
  }

  bool get _canExtract {
    if (widget.mode == ZutPortalMode.idleClassrooms) return false;
    if (_pageHasError) return false;
    if (_isOnTargetApp) return true;
    if (_isOnLogin) return false;
    return _currentUrl.toLowerCase().contains('zut.edu.cn');
  }

  String get _targetAppName => switch (widget.mode) {
    ZutPortalMode.schedule => '我的课表',
    ZutPortalMode.grades => '成绩查询 / 我的成绩',
    ZutPortalMode.exams => '我的考试安排',
    ZutPortalMode.idleClassrooms => '空闲教室',
  };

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
    window.__zutCapturedCourses = [];
    window.__zutCapturedGrades = [];
    window.__zutCapturedExams = [];
    window.__zutSeenC = {};
    window.__zutSeenG = {};
    window.__zutSeenE = {};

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
          // Timetable row
          if ((r.KCM || r.KCMC || r.SYXMMC) && (r.SKXQ || r.XQ || r.KSJC || r.KSJCDM)) {
            var ck = [r.KCM||r.KCMC||r.SYXMMC||'', r.SKXQ||r.XQ||'', r.KSJC||r.KSJCDM||'', r.JSJC||r.JSJCDM||'', r.ZCMC||r.SKZC||'', r.JASMC||r.SKDD||''].join('|');
            if (!window.__zutSeenC[ck]) { window.__zutSeenC[ck] = true; window.__zutCapturedCourses.push(r); }
          }
          // Grade row
          if ((r.KCM || r.KCMC) && (r.ZCJ !== undefined || r.XSZCJMC !== undefined || r.DJCJMC !== undefined || r.XFJD !== undefined)) {
            var gk = [r.XNXQDM||'', r.KCM||r.KCMC||'', r.ZCJ||r.XSZCJMC||r.DJCJMC||''].join('|');
            if (!window.__zutSeenG[gk]) { window.__zutSeenG[gk] = true; window.__zutCapturedGrades.push(r); }
          }
          // Exam row
          if ((r.KCM || r.KCMC) && (r.KSSJ || r.KSSJMS || r.KSRQ || r.ZWH || r.KSZWH)) {
            var ek = [r.KCM||r.KCMC||'', r.KSSJ||r.KSRQ||'', r.JASMC||r.KCDD||'', r.ZWH||''].join('|');
            if (!window.__zutSeenE[ek]) { window.__zutSeenE[ek] = true; window.__zutCapturedExams.push(r); }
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

  static const _syncDomScheduleJs = r'''
(function() {
  try {
    if (window.__zutCapturedCourses && window.__zutCapturedCourses.length > 0) {
      return JSON.stringify({ok: true, source: 'capture', payload: window.__zutCapturedCourses});
    }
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

        var hasChild = false;
        for (var ci = 0; ci < el.children.length; ci++) {
          var ct = (el.children[ci].innerText || '').trim();
          if (ct && timeRe.test(ct)) { hasChild = true; break; }
        }
        if (hasChild) continue;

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
        if (nameParts.length >= 2) teacher = nameParts.pop();
        var name = nameParts.join(' ').replace(/^实\s*/, '').replace(/^[A-Z]{1,4}\d{5,}\s+/, '').trim() || '未命名课程';
        var room = (m[5] || '').trim();
        if (!room && after.length > 0) room = after.join(' ').trim();

        var day = mapDay[m[2]] || 1;
        var start = parseInt(m[3], 10);
        var end = parseInt(m[4], 10);
        var weeksText = m[1];
        var key = [name, day, start, end, weeksText, room].join('|');
        if (seen[key]) continue;
        seen[key] = true;
        out.push({KCM: name, SKJS: teacher, JASMC: room, SKXQ: day, KSJC: start, JSJC: end, ZCMC: weeksText});
      }
    }
    return JSON.stringify({ok: out.length > 0, source: 'dom', host: window.location.host, path: window.location.pathname, payload: out});
  } catch (e) {
    return JSON.stringify({ok: false, error: String(e)});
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
                    '当前页面受限(403/502)，请切换上方「融合门户」或「WebVPN」并从大厅点开「$_targetAppName」';
              } else if (_isOnLogin) {
                _statusNote = '请在页面中完成中原工学院统一身份认证登录与滑块验证';
              } else if (_isOnTargetApp) {
                _statusNote = '已打开「$_targetAppName」！点击下方按钮一键提取';
              } else {
                _statusNote = '已登录！请在页面搜索并点开「$_targetAppName」，加载出列表后再点底部提取';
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

  Future<void> _runExtract() async {
    if (_extracting) return;
    setState(() {
      _extracting = true;
      _statusNote = '正在提取「$_targetAppName」数据...';
    });

    try {
      switch (widget.mode) {
        case ZutPortalMode.schedule:
          await _extractSchedule();
        case ZutPortalMode.grades:
          await _extractGrades();
        case ZutPortalMode.exams:
          await _extractExams();
        case ZutPortalMode.idleClassrooms:
          break;
      }
    } catch (e) {
      if (mounted) setState(() => _statusNote = '提取异常（$_buildTag）：$e');
    } finally {
      _pendingExtract = null;
      if (mounted) setState(() => _extracting = false);
    }
  }

  Future<void> _extractSchedule() async {
    Map<String, dynamic>? winner;
    final completer = Completer<String>();
    _pendingExtract = completer;

    const apiJs = r'''
(async function() {
  function send(obj) { try { ZutBridge.postMessage(JSON.stringify(obj)); } catch (_) {} }
  try {
    const href = window.location.href;
    const match = href.match(/^(https?:\/\/[^#?]+?\/sys\/wdkb\/)/i);
    const base = match ? match[1] : '/jwapp/sys/wdkb/';
    const headers = {'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8', 'X-Requested-With': 'XMLHttpRequest'};
    let xnxqdm = '';
    try {
      const tRes = await fetch(base + 'modules/jshkcb/dqxnxq.do', {method: 'POST', credentials: 'include', headers});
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
    for (const ep of ['modules/xskcb/xskcb.do', 'modules/xskcb/cxxszhxqkb.do', 'modules/xskcb/xsjxkcb.do', 'modules/xskcb/xskcsj.do']) {
      try {
        const r = await fetch(base + ep, {method: 'POST', credentials: 'include', headers, body});
        if (!r.ok) continue;
        const j = await r.json();
        const d = j && j.datas;
        if (!d) continue;
        for (const k of Object.keys(d)) {
          const rows = d[k] && d[k].rows;
          if (!Array.isArray(rows)) continue;
          for (const row of rows) {
            if (!row || typeof row !== 'object') continue;
            const key = [row.KCM||row.KCMC||row.SYXMMC||'', row.SKXQ||row.XQ||'', row.KSJC||row.KSJCDM||'', row.JSJC||row.JSJCDM||'', row.ZCMC||row.SKZC||'', row.JASMC||row.SKDD||''].join('|');
            if (!seen.has(key)) { seen.add(key); merged.push(row); }
          }
        }
      } catch (_) {}
    }
    send({ok: merged.length > 0, source: 'api', payload: merged});
  } catch (e) { send({ok: false, error: String(e)}); }
})();
''';

    await _controller.runJavaScript(apiJs);
    final apiRaw = await completer.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () => '',
    );
    if (apiRaw.isNotEmpty) {
      final decoded = _decodeJsResult(apiRaw);
      if (decoded != null && decoded['ok'] == true) winner = decoded;
    }

    if (winner == null) {
      final syncRaw = await _controller.runJavaScriptReturningResult(
        _syncDomScheduleJs,
      );
      final domRes = _decodeJsResult(syncRaw);
      if (domRes != null && domRes['ok'] == true) winner = domRes;
    }

    if (winner == null) {
      if (mounted) {
        setState(() => _statusNote = '未提取到课表，请确认已点开「我的课表」看到课程卡片后再点提取');
      }
      return;
    }

    final courses = ZutJwParser.parseWiseduJson(jsonEncode(winner['payload']));
    if (courses.isEmpty || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('已提取 ${courses.length} 条课程'),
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
  }

  Future<void> _extractGrades() async {
    final completer = Completer<String>();
    _pendingExtract = completer;

    const gradesJs = r'''
(async function() {
  function send(obj) { try { ZutBridge.postMessage(JSON.stringify(obj)); } catch (_) {} }
  try {
    if (window.__zutCapturedGrades && window.__zutCapturedGrades.length > 0) {
      send({ok: true, source: 'capture', payload: window.__zutCapturedGrades});
      return;
    }
    const href = window.location.href;
    const match = href.match(/^(https?:\/\/[^#?]+?\/sys\/cjcx\/)/i);
    const base = match ? match[1] : '/jwapp/sys/cjcx/';
    const headers = {'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8', 'X-Requested-With': 'XMLHttpRequest'};
    const body = 'pageSize=300&pageNumber=1';
    for (const ep of ['modules/cjcx/xscjcx.do', 'modules/cjcx/xscjcx_dqxnxq.do']) {
      try {
        const r = await fetch(base + ep, {method: 'POST', credentials: 'include', headers, body});
        if (!r.ok) continue;
        const j = await r.json();
        const d = j && j.datas;
        if (!d) continue;
        for (const k of Object.keys(d)) {
          const rows = d[k] && d[k].rows;
          if (Array.isArray(rows) && rows.length > 0) {
            send({ok: true, source: 'api', payload: rows});
            return;
          }
        }
      } catch (_) {}
    }
    send({ok: false, error: '请先在融合门户中搜索并点开「成绩查询 / 我的成绩」，看到成绩列表后再点下方提取按钮'});
  } catch (e) { send({ok: false, error: String(e)}); }
})();
''';

    await _controller.runJavaScript(gradesJs);
    final raw = await completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => jsonEncode({'ok': false, 'error': '成绩提取超时，请重试'}),
    );
    final decoded = _decodeJsResult(raw);
    if (decoded == null || decoded['ok'] != true) {
      if (mounted) {
        setState(
          () => _statusNote = '${decoded?['error'] ?? '未获取到成绩，请先点开「成绩查询」'}',
        );
      }
      return;
    }

    final grades = GradeParser.parseWiseduJson(jsonEncode(decoded['payload']));
    if (grades.isEmpty) {
      if (mounted) setState(() => _statusNote = '未解析到有效成绩记录');
      return;
    }
    if (!mounted) return;
    final summary = GpaSummary.compute(grades);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('已提取 ${grades.length} 门成绩'),
        content: Text(
          '加权 GPA：${summary.weightedGpa.toStringAsFixed(2)}\n加权均分：${summary.weightedScore.toStringAsFixed(1)}\n总计学分：${summary.totalCredits.toStringAsFixed(1)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('导入成绩单'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.pop<List<GradeRecord>>(context, grades);
    }
  }

  Future<void> _extractExams() async {
    final completer = Completer<String>();
    _pendingExtract = completer;

    const examsJs = r'''
(async function() {
  function send(obj) { try { ZutBridge.postMessage(JSON.stringify(obj)); } catch (_) {} }
  try {
    if (window.__zutCapturedExams && window.__zutCapturedExams.length > 0) {
      send({ok: true, source: 'capture', payload: window.__zutCapturedExams});
      return;
    }
    const href = window.location.href;
    const match = href.match(/^(https?:\/\/[^#?]+?\/sys\/[^/]+\/)/i);
    const base = match ? match[1] : '/jwapp/sys/wdksap/';
    const headers = {'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8', 'X-Requested-With': 'XMLHttpRequest'};
    for (const ep of ['modules/wdksap/cxxsksap.do', 'modules/wdksap/wdksap.do', 'modules/ksap/cxxsksap.do']) {
      try {
        const r = await fetch(base + ep, {method: 'POST', credentials: 'include', headers, body: 'pageSize=100&pageNumber=1'});
        if (!r.ok) continue;
        const j = await r.json();
        const d = j && j.datas;
        if (!d) continue;
        for (const k of Object.keys(d)) {
          const rows = d[k] && d[k].rows;
          if (Array.isArray(rows) && rows.length > 0) {
            send({ok: true, source: 'api', payload: rows});
            return;
          }
        }
      } catch (_) {}
    }
    send({ok: false, error: '请先在融合门户中搜索并点开「我的考试安排」，看到考场列表后再点下方提取按钮'});
  } catch (e) { send({ok: false, error: String(e)}); }
})();
''';

    await _controller.runJavaScript(examsJs);
    final raw = await completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => jsonEncode({'ok': false, 'error': '考试安排提取超时，请重试'}),
    );
    final decoded = _decodeJsResult(raw);
    if (decoded == null || decoded['ok'] != true) {
      if (mounted) {
        setState(
          () => _statusNote = '${decoded?['error'] ?? '未获取到考试安排，请先点开「我的考试安排」'}',
        );
      }
      return;
    }

    final exams = ExamParser.parseWiseduJson(jsonEncode(decoded['payload']));
    if (exams.isEmpty) {
      if (mounted) setState(() => _statusNote = '当前学期暂未公布官方考试安排');
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('已提取 ${exams.length} 场考试安排'),
        content: SizedBox(
          width: double.maxFinite,
          height: 240,
          child: ListView.separated(
            itemCount: exams.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final e = exams[i];
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(e.courseName),
                subtitle: Text(
                  '${e.timeText} · ${e.room}${e.seatNo.isEmpty ? "" : " · ${e.seatNo}座"}',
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
            child: const Text('导入考试安排'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.pop<List<ExamItem>>(context, exams);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final showExtractBar = widget.mode != ZutPortalMode.idleClassrooms;
    final titleText = switch (widget.mode) {
      ZutPortalMode.schedule => '中工教务导入课表 $_buildTag',
      ZutPortalMode.grades => '中工教务成绩提取 $_buildTag',
      ZutPortalMode.exams => '中工官方考试安排 $_buildTag',
      ZutPortalMode.idleClassrooms => '中工官方空闲教室 $_buildTag',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(titleText),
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
                          : (_isOnTargetApp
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
      bottomNavigationBar: showExtractBar
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: (_canExtract && !_extracting) ? _runExtract : null,
                  icon: _extracting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_done_rounded),
                  label: Text(
                    _isOnTargetApp
                        ? '一键提取「$_targetAppName」'
                        : (_canExtract
                              ? '提取数据（建议先点开“$_targetAppName”）'
                              : '请先完成上方中工统一身份认证登录'),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
