import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/models/course.dart';
import '../core/models/exam_model.dart';
import '../core/models/grade_model.dart';
import '../core/models/idle_classroom_model.dart';
import 'zut_electricity_service.dart';
import 'zut_jw_parser.dart';

enum ZutPortalMode { schedule, grades, exams, idleClassrooms, electricity }

enum _ZutChannel { portal, webvpn, emapHome }

/// Returned by `ZutJwWebViewScreen(mode: ZutPortalMode.electricity)` so the user
/// can sign in inside the built-in WebView without any packet-capture tools.
class ElectricityWebExtractResult {
  const ElectricityWebExtractResult({
    this.kwh,
    this.shiroJID = '',
    this.areaId = '',
    this.buildingCode = '',
    this.floorCode = '',
    this.roomCode = '',
    this.roomName = '',
    this.platform = 'DING_TALK_H5',
  });

  final double? kwh;
  final String shiroJID;
  final String areaId;
  final String buildingCode;
  final String floorCode;
  final String roomCode;
  final String roomName;
  final String platform;

  bool get hasAnyData => kwh != null || shiroJID.isNotEmpty;
}

/// Returned by `ZutJwWebViewScreen(mode: ZutPortalMode.grades)` so callers know
/// whether to merge with or replace existing grade records.
class GradeExtractResult {
  const GradeExtractResult({required this.grades, this.merge = false});

  final List<GradeRecord> grades;
  final bool merge;
}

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
  static const _buildTag = 'v3.4.0';
  static const _cookieChannel = MethodChannel('cn.edu.zut.zutclass/cookies');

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
      ZutPortalMode.idleClassrooms =>
        lower.contains('kxjas') ||
            lower.contains('zxs') ||
            lower.contains('classroom') ||
            lower.contains('idle'),
      ZutPortalMode.electricity =>
        lower.contains('xiaofubao.com') ||
            lower.contains('electric') ||
            lower.contains('df') ||
            lower.contains('shuidian') ||
            lower.contains('pay'),
    };
  }

  bool get _canExtract {
    if (_pageHasError) return false;
    if (_isOnTargetApp) return true;
    if (_isOnLogin) return false;
    final lower = _currentUrl.toLowerCase();
    return lower.contains('zut.edu.cn') || lower.contains('xiaofubao.com');
  }

  String get _targetAppName => switch (widget.mode) {
    ZutPortalMode.schedule => '我的课表',
    ZutPortalMode.grades => '成绩查询 / 我的成绩',
    ZutPortalMode.exams => '我的考试安排',
    ZutPortalMode.idleClassrooms => '自习室 / 空闲教室',
    ZutPortalMode.electricity => '电费查询 / 易校园',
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
    window.__zutCapturedElec = {};
    window.__zutGradeApi = null;
    window.__zutSeenC = {};
    window.__zutSeenG = {};
    window.__zutSeenE = {};

    function parseFormBody(body) {
      var map = {};
      if (typeof body !== 'string') return map;
      body.split('&').forEach(function(pair) {
        var idx = pair.indexOf('=');
        if (idx > 0) {
          try {
            map[decodeURIComponent(pair.slice(0, idx))] = decodeURIComponent(pair.slice(idx + 1).replace(/\+/g, ' '));
          } catch (_) {}
        }
      });
      return map;
    }

    function captureElectric(url, reqBody, txt) {
      try {
        var u = String(url || '').toLowerCase();
        if (u.indexOf('electric') < 0 && u.indexOf('xiaofubao') < 0 && u.indexOf('surplus') < 0) return;
        var form = parseFormBody(reqBody);
        ['areaId', 'buildingCode', 'floorCode', 'roomCode', 'platform'].forEach(function(k) {
          if (form[k]) window.__zutCapturedElec[k] = form[k];
        });
        var parsed = JSON.parse(txt);
        if (!parsed || typeof parsed !== 'object') return;
        var d = parsed.data || {};
        if (d.surplus !== undefined) window.__zutCapturedElec.surplus = d.surplus;
        if (d.amount !== undefined) window.__zutCapturedElec.amount = d.amount;
        if (d.displayRoomName || d.roomName) window.__zutCapturedElec.roomName = d.displayRoomName || d.roomName;
        if (Array.isArray(parsed.rows) && parsed.rows.length > 0 && u.indexOf('querybind') >= 0) {
          var b = parsed.rows[0];
          ['areaId', 'buildingCode', 'floorCode', 'roomCode'].forEach(function(k) {
            if (b[k]) window.__zutCapturedElec[k] = String(b[k]);
          });
          if (b.displayRoomName || b.roomName) window.__zutCapturedElec.roomName = b.displayRoomName || b.roomName;
        }
      } catch (_) {}
    }

    function collectFromJson(parsed, reqUrl, reqBody) {
      if (!parsed || typeof parsed !== 'object') return;
      var d = parsed.datas || parsed;
      if (!d || typeof d !== 'object') return;
      var keys = Object.keys(d);
      var sawGrade = false;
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
            sawGrade = true;
            var gk = [r.XNXQDM||'', r.KCH||'', r.KCM||r.KCMC||'', r.ZCJ||r.XSZCJMC||r.DJCJMC||''].join('|');
            if (!window.__zutSeenG[gk]) { window.__zutSeenG[gk] = true; window.__zutCapturedGrades.push(r); }
          }
          // Exam row
          if ((r.KCM || r.KCMC) && (r.KSSJ || r.KSSJMS || r.KSRQ || r.ZWH || r.KSZWH)) {
            var ek = [r.KCM||r.KCMC||'', r.KSSJ||r.KSRQ||'', r.JASMC||r.KCDD||'', r.ZWH||''].join('|');
            if (!window.__zutSeenE[ek]) { window.__zutSeenE[ek] = true; window.__zutCapturedExams.push(r); }
          }
        }
      }
      if (sawGrade && reqUrl) {
        window.__zutGradeApi = { url: String(reqUrl), body: String(reqBody || '') };
      }
    }

    var origOpen = XMLHttpRequest.prototype.open;
    var origSend = XMLHttpRequest.prototype.send;
    XMLHttpRequest.prototype.open = function(method, url) {
      this.__zutUrl = String(url || '');
      return origOpen.apply(this, arguments);
    };
    XMLHttpRequest.prototype.send = function(body) {
      this.__zutBody = typeof body === 'string' ? body : '';
      this.addEventListener('load', function() {
        try {
          if (this.responseText) {
            captureElectric(this.__zutUrl, this.__zutBody, this.responseText);
            if (this.responseText.indexOf('"rows"') >= 0) {
              collectFromJson(JSON.parse(this.responseText), this.__zutUrl, this.__zutBody);
            }
          }
        } catch (_) {}
      });
      return origSend.apply(this, arguments);
    };

    if (window.fetch) {
      var origFetch = window.fetch;
      window.fetch = function(input, init) {
        var reqUrl = typeof input === 'string' ? input : (input && input.url ? input.url : '');
        var reqBody = init && typeof init.body === 'string' ? init.body : '';
        return origFetch.apply(this, arguments).then(function(res) {
          try {
            res.clone().text().then(function(txt) {
              if (txt) {
                captureElectric(reqUrl, reqBody, txt);
                if (txt.indexOf('"rows"') >= 0) {
                  try { collectFromJson(JSON.parse(txt), reqUrl, reqBody); } catch (_) {}
                }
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
    if (kIsWeb) return;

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
          await _extractIdleClassrooms();
        case ZutPortalMode.electricity:
          await _extractElectricity();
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
    const href = window.location.href;
    const match = href.match(/^(https?:\/\/[^#?]+?\/sys\/cjcx\/)/i);
    const base = match ? match[1] : '/jwapp/sys/cjcx/';
    const headers = {
      'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
      'X-Requested-With': 'XMLHttpRequest'
    };

    const merged = [];
    const seen = new Set();
    const termsSeen = new Set();

    function addRows(rows) {
      if (!Array.isArray(rows)) return 0;
      let added = 0;
      for (const r of rows) {
        if (!r || typeof r !== 'object') continue;
        if (!(r.KCM || r.KCMC)) continue;
        if (r.ZCJ === undefined && r.XSZCJMC === undefined && r.DJCJMC === undefined && r.XFJD === undefined) continue;
        const term = String(r.XNXQDM || r.XNXQDM_DISPLAY || '');
        const key = [term, r.KCH || '', r.KCM || r.KCMC || '', r.ZCJ || r.XSZCJMC || r.DJCJMC || ''].join('|');
        if (!seen.has(key)) {
          seen.add(key);
          merged.push(r);
          added++;
        }
        if (term) termsSeen.add(term);
      }
      return added;
    }

    function extractBucket(json) {
      const d = json && (json.datas || json);
      if (!d || typeof d !== 'object') return { rows: [], totalSize: 0 };
      for (const k of Object.keys(d)) {
        const b = d[k];
        if (b && Array.isArray(b.rows)) {
          return { rows: b.rows, totalSize: Number(b.totalSize || b.rows.length) };
        }
        if (Array.isArray(b)) {
          return { rows: b, totalSize: b.length };
        }
      }
      return { rows: [], totalSize: 0 };
    }

    async function fetchAllPages(url, baseParams) {
      let totalAdded = 0;
      for (let page = 1; page <= 5; page++) {
        const params = new URLSearchParams(baseParams);
        params.set('pageSize', '500');
        params.set('pageNumber', String(page));
        try {
          const r = await fetch(url, { method: 'POST', credentials: 'include', headers, body: params.toString() });
          if (!r.ok) break;
          const j = await r.json();
          const { rows, totalSize } = extractBucket(j);
          if (!rows.length) break;
          totalAdded += addRows(rows);
          if (rows.length < 500 || page * 500 >= totalSize) break;
        } catch (_) {
          break;
        }
      }
      return totalAdded;
    }

    // 1. Seed with any rows already captured on page load
    if (window.__zutCapturedGrades && window.__zutCapturedGrades.length > 0) {
      addRows(window.__zutCapturedGrades);
    }

    // 2. Replay the exact grade API URL captured by XHR/fetch hooks with term filter stripped
    const capturedApi = window.__zutGradeApi;
    if (capturedApi && capturedApi.url) {
      const stripped = new URLSearchParams(capturedApi.body || '');
      stripped.delete('XNXQDM');
      stripped.delete('xnxqdm');
      const qsRaw = stripped.get('querySetting');
      if (qsRaw) {
        try {
          const arr = JSON.parse(qsRaw);
          if (Array.isArray(arr)) {
            const cleaned = arr.filter(function(item) {
              return !(item && String(item.name || '').toUpperCase() === 'XNXQDM');
            });
            stripped.set('querySetting', JSON.stringify(cleaned));
          }
        } catch (_) {
          stripped.set('querySetting', '[]');
        }
      } else {
        stripped.set('querySetting', '[]');
      }
      await fetchAllPages(capturedApi.url, stripped);
      // Also try without querySetting at all (some Wisedu versions ignore empty querySetting)
      const plain = new URLSearchParams();
      plain.set('*order', '-XNXQDM,-KCH,-KXH');
      await fetchAllPages(capturedApi.url, plain);
    }

    // 3. Query standard Wisedu Ehall all-semester endpoints directly
    const allEndpoints = [
      base + 'modules/cjcx/xscjcx.do',
      base + 'modules/cjcx/xscjcx_ls.do',
      base + 'modules/cjcx/cxxscj.do',
      base + 'modules/cjcx/xscjcx_dqxnxq.do'
    ];
    for (const ep of allEndpoints) {
      const p1 = new URLSearchParams();
      p1.set('querySetting', '[]');
      p1.set('*order', '-XNXQDM,-KCH,-KXH');
      await fetchAllPages(ep, p1);
      if (termsSeen.size <= 1) {
        await fetchAllPages(ep, new URLSearchParams());
      }
    }

    // 4. If the server still returned <= 1 term (e.g. mobile endpoint requires explicit XNXQDM),
    //    discover all terms and query each term in small parallel batches.
    if (termsSeen.size <= 1) {
      const candidateTerms = new Set();
      // Try official term-list endpoints
      for (const tep of [
        base + 'modules/cjcx/xnxqcx.do',
        base + 'modules/cjcx/cxkxnxq.do',
        base + 'modules/cjcx/dqxnxq.do'
      ]) {
        try {
          const r = await fetch(tep, { method: 'POST', credentials: 'include', headers, body: 'pageSize=100&pageNumber=1' });
          if (!r.ok) continue;
          const j = await r.json();
          const { rows } = extractBucket(j);
          for (const row of rows) {
            const dm = row && (row.DM || row.XNXQDM || row.id);
            if (dm && /^20\d{2}-20\d{2}-[12]$/.test(String(dm))) candidateTerms.add(String(dm));
          }
        } catch (_) {}
      }
      // Scan page HTML/options for term codes
      try {
        const htmlMatches = (document.body ? document.body.innerHTML : '').match(/20\d{2}-20\d{2}-[12]/g) || [];
        for (const m of htmlMatches) candidateTerms.add(m);
      } catch (_) {}
      // Add recent 5 academic years as safe fallback
      const nowYear = new Date().getFullYear();
      for (let y = nowYear; y >= nowYear - 5; y--) {
        candidateTerms.add(y + '-' + (y + 1) + '-1');
        candidateTerms.add(y + '-' + (y + 1) + '-2');
      }

      const queryUrl = (capturedApi && capturedApi.url) ? capturedApi.url : (base + 'modules/cjcx/xscjcx.do');
      const termList = Array.from(candidateTerms).filter(function(t) { return !termsSeen.has(t); });
      for (let i = 0; i < termList.length; i += 3) {
        const batch = termList.slice(i, i + 3);
        await Promise.all(batch.map(async function(term) {
          const pDirect = new URLSearchParams();
          pDirect.set('XNXQDM', term);
          const added = await fetchAllPages(queryUrl, pDirect);
          if (added === 0) {
            const pQs = new URLSearchParams();
            pQs.set('querySetting', JSON.stringify([{ name: 'XNXQDM', value: term, linkOpt: 'and', builder: 'equal' }]));
            await fetchAllPages(queryUrl, pQs);
          }
        }));
      }
    }

    if (merged.length > 0) {
      send({
        ok: true,
        source: 'all_terms',
        termCount: termsSeen.size,
        terms: Array.from(termsSeen).sort(),
        payload: merged
      });
      return;
    }
    send({ok: false, error: '请先在融合门户中搜索并点开「成绩查询 / 我的成绩」，看到成绩列表后再点下方提取按钮'});
  } catch (e) { send({ok: false, error: String(e)}); }
})();
''';

    await _controller.runJavaScript(gradesJs);
    final raw = await completer.future.timeout(
      const Duration(seconds: 18),
      onTimeout: () => jsonEncode({'ok': false, 'error': '历年成绩拉取超时，请重试'}),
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
    final termNames = summary.byTerm.map((e) => e.term).toList();
    final termsHint = termNames.isEmpty
        ? ''
        : '\n覆盖学期（${termNames.length} 个）：${termNames.join('、')}';
    final singleTermTip = termNames.length <= 1
        ? '\n\n提示：如果教务系统页面里切到了单个学期，可在页面上方切换其他学期后再次点击提取，选择「合并导入」即可累加所有学期。'
        : '';

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('已提取 ${grades.length} 门成绩'),
        content: Text(
          '加权 GPA：${summary.weightedGpa.toStringAsFixed(2)}\n'
          '加权均分：${summary.weightedScore.toStringAsFixed(1)}\n'
          '总计学分：${summary.totalCredits.toStringAsFixed(1)}'
          '$termsHint'
          '$singleTermTip',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('取消'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, 'merge'),
            child: const Text('合并导入'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'replace'),
            child: const Text('覆盖导入'),
          ),
        ],
      ),
    );
    if (action != null && mounted) {
      Navigator.pop<GradeExtractResult>(
        context,
        GradeExtractResult(grades: grades, merge: action == 'merge'),
      );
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

  Future<void> _extractIdleClassrooms() async {
    // Scrapes ZUT's real「教学楼信息」page (classroom name + 10 colored status blocks:
    // 上午 4 + 下午 4 + 晚上 2; neutral grey = 空闲中, saturated orange/color = 已使用).
    const domJs = r'''
(function() {
  try {
    var bodyText = (document.body && document.body.innerText) || '';
    var docs = [document];
    try {
      var frames = document.querySelectorAll('iframe');
      for (var fi = 0; fi < frames.length; fi++) {
        if (frames[fi].contentDocument) docs.push(frames[fi].contentDocument);
      }
    } catch (_) {}

    function parseRgb(bg) {
      var m = String(bg || '').match(/rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*([\d.]+))?\)/);
      if (!m) return null;
      var a = m[4] === undefined ? 1 : parseFloat(m[4]);
      if (a < 0.15) return null;
      return {r: parseInt(m[1], 10), g: parseInt(m[2], 10), b: parseInt(m[3], 10)};
    }

    function isOccupiedColor(rgb) {
      if (!rgb) return false;
      var mx = Math.max(rgb.r, rgb.g, rgb.b);
      var mn = Math.min(rgb.r, rgb.g, rgb.b);
      // Grey/white idle boxes have low chroma (max-min <= 28); orange/amber/accent busy boxes have high chroma.
      return (mx - mn) > 28;
    }

    var roomRe = /(?:教学楼|组团|实验楼|工训|教室|楼)[A-Za-z0-9\-]*\d{3,4}[左右南北]?/;
    var dateMatch = bodyText.match(/20\d{2}年\d{1,2}月\d{1,2}日|20\d{2}-\d{1,2}-\d{1,2}/);
    var buildingMatch = bodyText.match(/(?:龙湖校区|中原校区|航空港校区)?[^\n]{1,12}(?:教学楼|教学组团|实验楼|工训中心|号楼)/);

    var rooms = [];
    var seen = {};

    for (var di = 0; di < docs.length; di++) {
      var doc = docs[di];
      var candidates = doc.querySelectorAll('tr, li, div');
      for (var i = 0; i < candidates.length; i++) {
        var row = candidates[i];
        var txt = (row.innerText || '').trim();
        if (!txt || txt.length > 90) continue;
        var rm = roomRe.exec(txt);
        if (!rm) continue;

        // Collect small visual square indicators inside this row
        var els = row.querySelectorAll('span, div, i, em, td');
        var squares = [];
        for (var j = 0; j < els.length; j++) {
          var el = els[j];
          if (el.children && el.children.length > 0) continue;
          if ((el.innerText || '').trim().length > 0) continue;
          var rect = el.getBoundingClientRect();
          if (rect.width < 5 || rect.width > 34 || rect.height < 5 || rect.height > 34) continue;
          var st = window.getComputedStyle(el);
          var rgb = parseRgb(st.backgroundColor);
          if (!rgb) continue;
          // Exclude pure white background cells
          if (rgb.r > 248 && rgb.g > 248 && rgb.b > 248) continue;
          squares.push({x: rect.left, busy: isOccupiedColor(rgb)});
        }
        if (squares.length < 8 || squares.length > 14) continue;
        squares.sort(function(a, b) { return a.x - b.x; });
        var mask = [];
        for (var k = 0; k < Math.min(10, squares.length); k++) {
          mask.push(squares[k].busy);
        }
        while (mask.length < 10) mask.push(false);
        var name = txt.split(/\n+/).map(function(s){ return s.trim(); }).filter(Boolean).join('');
        if (name.length > 26) name = rm[0];
        if (seen[name]) continue;
        seen[name] = true;
        rooms.push({name: name, busySections: mask});
      }
    }

    return JSON.stringify({
      ok: rooms.length > 0,
      buildingName: buildingMatch ? buildingMatch[0] : '当前教学楼',
      dateText: dateMatch ? dateMatch[0] : '',
      onBuildingList: bodyText.indexOf('自习室查询') >= 0 && bodyText.indexOf('教室号') < 0,
      rooms: rooms
    });
  } catch (e) {
    return JSON.stringify({ok: false, error: String(e)});
  }
})()
''';

    final raw = await _controller.runJavaScriptReturningResult(domJs);
    final decoded = _decodeJsResult(raw);
    if (decoded == null || decoded['ok'] != true) {
      if (mounted) {
        final onList = decoded?['onBuildingList'] == true;
        setState(
          () => _statusNote = onList
              ? '请先在列表中点开一栋具体教学楼（如「龙湖校区3号教学楼」），进入「教学楼信息」看到方格后再点提取'
              : '${decoded?['error'] ?? '未识别到空教室方格列表，请先点开任意一栋教学楼后再提取'}',
        );
      }
      return;
    }

    final snapshot = IdleClassroomSnapshot.fromJson({
      'buildingName': decoded['buildingName'] ?? '教学楼',
      'dateText': decoded['dateText'] ?? '',
      'fetchedAt': DateTime.now().toIso8601String(),
      'rooms': decoded['rooms'] ?? const [],
    });

    if (snapshot.rooms.isEmpty) {
      if (mounted) setState(() => _statusNote = '当前教学楼未解析出教室条目');
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('已提取 ${snapshot.buildingName}（${snapshot.rooms.length} 间）'),
        content: SizedBox(
          width: double.maxFinite,
          height: 250,
          child: ListView.separated(
            itemCount: snapshot.rooms.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final r = snapshot.rooms[i];
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(r.name),
                subtitle: Text('全天共 ${r.freeSectionCount} / 10 节空闲'),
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
            child: const Text('导入空教室列表'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.pop<IdleClassroomSnapshot>(context, snapshot);
    }
  }

  Future<String> _readNativeCookies(String url) async {
    try {
      final res = await _cookieChannel.invokeMethod<String>('getCookies', {
        'url': url,
      });
      return res ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> _extractElectricity() async {
    // 1. Automatically read WebView's own cookies (including HttpOnly shiroJID!)
    var shiroJID = '';
    for (final candidateUrl in [
      'https://application.xiaofubao.com/app/electric/queryArea',
      'https://application.xiaofubao.com/',
      _currentUrl,
    ]) {
      if (candidateUrl.isEmpty) continue;
      final cookieStr = await _readNativeCookies(candidateUrl);
      final found = ZutElectricityService.normalizeShiroJID(cookieStr);
      if (found.isNotEmpty && cookieStr.toLowerCase().contains('shirojid')) {
        shiroJID = found;
        break;
      }
    }

    // 2. Read passively captured 易校园 responses + visible page text
    const elecJs = r'''
(function() {
  try {
    var cap = window.__zutCapturedElec || {};
    var bodyText = (document.body && document.body.innerText) || '';
    var docCookie = document.cookie || '';
    return JSON.stringify({
      ok: true,
      captured: cap,
      cookie: docCookie,
      bodyText: bodyText.slice(0, 4000)
    });
  } catch (e) {
    return JSON.stringify({ok: false, error: String(e)});
  }
})()
''';
    final raw = await _controller.runJavaScriptReturningResult(elecJs);
    final decoded = _decodeJsResult(raw);

    if (shiroJID.isEmpty && decoded != null) {
      final docCookie = '${decoded['cookie'] ?? ''}';
      if (docCookie.toLowerCase().contains('shirojid')) {
        shiroJID = ZutElectricityService.normalizeShiroJID(docCookie);
      }
    }

    final cap = decoded?['captured'] is Map
        ? Map<String, dynamic>.from(decoded!['captured'] as Map)
        : const <String, dynamic>{};
    final bodyText = '${decoded?['bodyText'] ?? ''}';

    double? kwh;
    final capSurplus = cap['surplus'] ?? cap['amount'];
    if (capSurplus is num) {
      kwh = capSurplus.toDouble();
    } else if (capSurplus is String) {
      kwh = double.tryParse(capSurplus);
    }
    kwh ??= ZutElectricityService.extractKwhFromResponse(bodyText);

    final result = ElectricityWebExtractResult(
      kwh: kwh,
      shiroJID: shiroJID,
      areaId: '${cap['areaId'] ?? ''}',
      buildingCode: '${cap['buildingCode'] ?? ''}',
      floorCode: '${cap['floorCode'] ?? ''}',
      roomCode: '${cap['roomCode'] ?? ''}',
      roomName: '${cap['roomName'] ?? ''}',
      platform: '${cap['platform'] ?? 'DING_TALK_H5'}',
    );

    if (!result.hasAnyData) {
      if (mounted) {
        setState(
          () => _statusNote =
              '暂未检测到电费数据或 shiroJID。请在门户中点开「电费查询 / 水电缴费 / 易校园」看到宿舍余额后再点提取',
        );
      }
      return;
    }

    if (!mounted) return;
    Navigator.pop<ElectricityWebExtractResult>(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final titleText = switch (widget.mode) {
      ZutPortalMode.schedule => '中工教务导入课表 $_buildTag',
      ZutPortalMode.grades => '中工教务成绩提取 $_buildTag',
      ZutPortalMode.exams => '中工官方考试安排 $_buildTag',
      ZutPortalMode.idleClassrooms => '中工官方空闲教室 $_buildTag',
      ZutPortalMode.electricity => '中工 / 易校园电费提取 $_buildTag',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(titleText),
        actions: kIsWeb
            ? null
            : [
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
        bottom: !kIsWeb && _progress < 1
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _progress),
              )
            : null,
      ),
      body: kIsWeb
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.phone_android_rounded,
                          size: 42,
                          color: scheme.primary,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          '当前为电脑浏览器 UI 预览模式',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '内置中工教务 / 易校园 WebView 登录与 Cookie 自动提取依赖 Android 原生组件，在 Chrome 网页预览里无法直接内嵌跨站登录。\n\n请在安卓真机或 MuMu 模拟器中测试该功能。',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('返回继续预览其他页面'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : Column(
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
      bottomNavigationBar: kIsWeb
          ? null
          : SafeArea(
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
      ),
    );
  }
}
