import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/models/electricity_model.dart';

class ECampusException implements Exception {
  const ECampusException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ECampusSchoolInfo {
  const ECampusSchoolInfo({
    required this.schoolCode,
    required this.schoolName,
  });

  final String schoolCode;
  final String schoolName;
}

class ECampusOption {
  const ECampusOption({required this.code, required this.name});

  final String code;
  final String name;
}

class ECampusBindRoom {
  const ECampusBindRoom({
    required this.areaId,
    required this.areaName,
    required this.buildingCode,
    required this.buildingName,
    required this.floorCode,
    required this.floorName,
    required this.roomCode,
    required this.roomName,
  });

  final String areaId;
  final String areaName;
  final String buildingCode;
  final String buildingName;
  final String floorCode;
  final String floorName;
  final String roomCode;
  final String roomName;

  String get displayLabel {
    if (roomName.isNotEmpty) return roomName;
    return [areaName, buildingName, floorName, roomCode]
        .where((s) => s.isNotEmpty)
        .join(' · ');
  }
}

class ElectricityFetchResult {
  const ElectricityFetchResult({
    required this.kwh,
    required this.source,
    this.roomName = '',
    this.amount,
  });

  final double kwh;
  final String source;
  final String roomName;
  final double? amount;
}

class ElectricityOcrResult {
  const ElectricityOcrResult({
    this.kwh,
    this.roomHint = '',
    this.meterHint = '',
    this.unit = '度',
    this.rawText = '',
  });

  final double? kwh;
  final String roomHint;
  final String meterHint;
  final String unit;
  final String rawText;
}

/// Port of `ArisuMika520/ECampusElectricity` (`application.xiaofubao.com/app/electric/*`)
/// for Zhongyuan University of Technology (ZUT) 易校园 / 完美校园 electricity queries,
/// plus fallback support for user-defined custom HTTP endpoints and manual entry.
class ZutElectricityService {
  const ZutElectricityService._();

  static const String ecBaseUrl =
      'https://application.xiaofubao.com/app/electric';

  static const List<({String id, String label})> ecPlatforms = [
    (id: '', label: '易校园 App（中工推荐）'),
    (id: 'DING_TALK_H5', label: '钉钉 H5'),
    (id: 'WECHAT_H5', label: '微信小程序 / H5'),
    (id: 'ALIPAY_H5', label: '支付宝 H5'),
  ];

  /// Clean `shiroJID=...` if user pasted a full Cookie line.
  static String normalizeShiroJID(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final m = RegExp(r'shiroJID\s*=\s*([^;\s]+)', caseSensitive: false)
        .firstMatch(trimmed);
    if (m != null) return m.group(1)!.trim();
    return trimmed;
  }

  /// Core POST request to `https://application.xiaofubao.com/app/electric/{uri}`
  /// using `Cookie: shiroJID=...` and `application/x-www-form-urlencoded`.
  static Future<Map<String, dynamic>> _ecRequest(
    String uriPath,
    Map<String, String> params, {
    required String shiroJID,
    String platform = 'DING_TALK_H5',
    http.Client? client,
  }) async {
    final token = normalizeShiroJID(shiroJID);
    if (token.isEmpty) {
      throw const ECampusException(
        '尚未填写 shiroJID，请先在「宿舍/接口设置」中填入从易校园抓取的 shiroJID，或直接手动记一笔电量',
        statusCode: 233,
      );
    }

    final url = Uri.parse('$ecBaseUrl/$uriPath');
    final bodyParams = <String, String>{...params};
    if (platform.trim().isNotEmpty) {
      bodyParams['platform'] = platform.trim();
    }

    final headers = <String, String>{
      'Cookie': 'shiroJID=$token',
      'Content-Type': 'application/x-www-form-urlencoded;charset=UTF-8',
      'X-Requested-With': 'XMLHttpRequest',
      'Accept': 'application/json, text/plain, */*',
      'User-Agent':
          'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Mobile Safari/537.36',
    };

    final httpClient = client ?? http.Client();
    final owns = client == null;
    try {
      final response = await httpClient
          .post(url, headers: headers, body: bodyParams)
          .timeout(const Duration(seconds: 12));

      final text = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
      Map<String, dynamic> decoded;
      try {
        final raw = jsonDecode(text);
        if (raw is! Map) {
          throw const ECampusException(
            '易校园接口返回了非 JSON 对象，请检查 shiroJID 是否有效',
            statusCode: 598,
          );
        }
        decoded = Map<String, dynamic>.from(raw);
      } on ECampusException {
        rethrow;
      } catch (_) {
        if (text.contains('容器不存在')) {
          throw const ECampusException(
            '易校园授权容器不可用（容器不存在），请在手机端易校园重新抓包获取最新 shiroJID',
            statusCode: 598,
          );
        }
        throw ECampusException(
          '易校园接口返回非 JSON（HTTP ${response.statusCode}），可能是登录态失效，请重新抓取 shiroJID',
          statusCode: 598,
        );
      }

      if (decoded['success'] == true) {
        return decoded;
      }

      final statusCode = _parseInt(decoded['statusCode']);
      final serverMsg = '${decoded['message'] ?? ''}'.trim();
      if (statusCode == 233 ||
          statusCode == 204 ||
          serverMsg.contains('登录') ||
          serverMsg.contains('失效') ||
          serverMsg.contains('过期')) {
        throw ECampusException(
          '易校园登录态已失效（shiroJID 无效或已过期${statusCode != null ? '，错误码 $statusCode' : ''}），请重新抓包更新 shiroJID',
          statusCode: statusCode ?? 233,
        );
      }
      if (statusCode == 598) {
        throw const ECampusException(
          '易校园授权页拦截（错误码 598），请在手机端重新抓取 shiroJID',
          statusCode: 598,
        );
      }
      throw ECampusException(
        serverMsg.isNotEmpty
            ? '易校园返回错误：$serverMsg'
            : '易校园查询失败（statusCode: ${statusCode ?? response.statusCode}）',
        statusCode: statusCode,
      );
    } on ECampusException {
      rethrow;
    } on TimeoutException {
      throw const ECampusException('连接易校园服务器超时（12秒），请检查网络后重试');
    } on SocketException {
      throw const ECampusException('无法连接易校园服务器，请检查当前网络');
    } on HandshakeException {
      throw const ECampusException('易校园服务器 HTTPS 证书校验异常，请检查网络或代理设置');
    } finally {
      if (owns) httpClient.close();
    }
  }

  /// Normalize a user-supplied relay base URL (strips trailing slash).
  static String normalizeProxyUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.replaceAll(RegExp(r'/+$'), '');
  }

  /// GET request to our lightweight ZUT electricity relay (`server/zut-electricity-proxy`).
  static Future<Map<String, dynamic>> _proxyGet(
    String proxyUrl,
    String path, {
    Map<String, String> query = const {},
    http.Client? client,
  }) async {
    final base = normalizeProxyUrl(proxyUrl);
    final parsedBase = Uri.tryParse(base);
    if (parsedBase == null || !parsedBase.hasScheme) {
      throw const ECampusException('中转服务地址格式无效，请以 https:// 或 http:// 开头');
    }
    final uri = Uri.parse('$base$path').replace(
      queryParameters: query.isEmpty ? null : query,
    );

    final httpClient = client ?? http.Client();
    final owns = client == null;
    try {
      final response = await httpClient
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 12));
      final text = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
      Map<String, dynamic> decoded;
      try {
        final raw = jsonDecode(text);
        if (raw is! Map) {
          throw const ECampusException('中转服务返回了非 JSON 对象，请检查服务地址');
        }
        decoded = Map<String, dynamic>.from(raw);
      } on ECampusException {
        rethrow;
      } catch (_) {
        throw ECampusException(
          '中转服务返回非 JSON（HTTP ${response.statusCode}），请确认地址正确',
        );
      }
      if (decoded['ok'] == true) {
        return decoded;
      }
      final code = _parseInt(decoded['statusCode']);
      final msg = '${decoded['message'] ?? ''}'.trim();
      throw ECampusException(
        msg.isNotEmpty ? msg : '中转服务查询失败（状态码 ${code ?? response.statusCode}）',
        statusCode: code,
      );
    } on ECampusException {
      rethrow;
    } on TimeoutException {
      throw const ECampusException('连接电费中转服务超时（12秒），请检查网络或服务状态');
    } on SocketException {
      throw const ECampusException('无法连接电费中转服务，请检查网络或地址是否正确');
    } finally {
      if (owns) httpClient.close();
    }
  }

  /// `GET /health` -> verifies the relay server and returns matched school info.
  static Future<ECampusSchoolInfo> checkProxyHealth({
    required String proxyUrl,
    http.Client? client,
  }) async {
    final json = await _proxyGet(proxyUrl, '/health', client: client);
    return ECampusSchoolInfo(
      schoolCode: '${json['schoolCode'] ?? ''}'.trim(),
      schoolName: '${json['schoolName'] ?? '中原工学院'}'.trim(),
    );
  }

  /// `getCoutomConfig` -> verify shiroJID and fetch bound school info.
  static Future<ECampusSchoolInfo> fetchSchoolInfo({
    required String shiroJID,
    String platform = 'DING_TALK_H5',
    http.Client? client,
  }) async {
    final json = await _ecRequest(
      'getCoutomConfig',
      {'customType': '1'},
      shiroJID: shiroJID,
      platform: platform,
      client: client,
    );
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : const <String, dynamic>{};
    return ECampusSchoolInfo(
      schoolCode: '${data['schoolCode'] ?? ''}'.trim(),
      schoolName: '${data['schoolName'] ?? ''}'.trim(),
    );
  }

  /// `queryBind` -> fetch dorm rooms already bound to this 易校园 account.
  static Future<List<ECampusBindRoom>> queryBindRooms({
    required String shiroJID,
    String platform = 'DING_TALK_H5',
    int bindType = 1,
    http.Client? client,
  }) async {
    final json = await _ecRequest(
      'queryBind',
      {'bindType': '$bindType'},
      shiroJID: shiroJID,
      platform: platform,
      client: client,
    );
    final rows = json['rows'] is List ? json['rows'] as List : const [];
    final out = <ECampusBindRoom>[];
    for (final item in rows) {
      if (item is! Map) continue;
      final m = Map<String, dynamic>.from(item);
      final areaId = _pickStr(m, ['areaId', 'id']);
      final buildingCode = _pickStr(m, ['buildingCode']);
      final floorCode = _pickStr(m, ['floorCode']);
      final roomCode = _pickStr(m, ['roomCode']);
      if (roomCode.isEmpty) continue;
      out.add(
        ECampusBindRoom(
          areaId: areaId,
          areaName: _pickStr(m, ['areaName']),
          buildingCode: buildingCode,
          buildingName: _pickStr(m, ['buildingName']),
          floorCode: floorCode,
          floorName: _pickStr(m, ['floorName']),
          roomCode: roomCode,
          roomName: _pickStr(m, ['displayRoomName', 'roomName', 'roomAlias']),
        ),
      );
    }
    return out;
  }

  /// `queryArea` -> dynamic list of campuses / meter zones (`type`: 1 lighting, 2 AC).
  static Future<List<ECampusOption>> queryAreas({
    String shiroJID = '',
    String proxyUrl = '',
    String platform = 'DING_TALK_H5',
    int type = 1,
    http.Client? client,
  }) async {
    if (normalizeProxyUrl(proxyUrl).isNotEmpty) {
      final json = await _proxyGet(
        proxyUrl,
        '/api/areas',
        query: {'type': '$type'},
        client: client,
      );
      return _parseProxyOptions(json['rows']);
    }
    final json = await _ecRequest(
      'queryArea',
      {'type': '$type'},
      shiroJID: shiroJID,
      platform: platform,
      client: client,
    );
    final rows = json['rows'] is List ? json['rows'] as List : const [];
    return [
      for (final item in rows.whereType<Map>())
        ECampusOption(
          code: _pickStr(Map<String, dynamic>.from(item), ['id', 'areaId']),
          name: _pickStr(Map<String, dynamic>.from(item), [
            'areaName',
            'name',
            'id',
          ]),
        ),
    ].where((e) => e.code.isNotEmpty).toList();
  }

  /// `queryBuilding` -> dynamic list of dorm buildings in `areaId`.
  static Future<List<ECampusOption>> queryBuildings({
    String shiroJID = '',
    String proxyUrl = '',
    required String areaId,
    String platform = 'DING_TALK_H5',
    http.Client? client,
  }) async {
    if (normalizeProxyUrl(proxyUrl).isNotEmpty) {
      final json = await _proxyGet(
        proxyUrl,
        '/api/buildings',
        query: {'areaId': areaId},
        client: client,
      );
      return _parseProxyOptions(json['rows']);
    }
    final json = await _ecRequest(
      'queryBuilding',
      {'areaId': areaId},
      shiroJID: shiroJID,
      platform: platform,
      client: client,
    );
    final rows = json['rows'] is List ? json['rows'] as List : const [];
    return [
      for (final item in rows.whereType<Map>())
        ECampusOption(
          code: _pickStr(Map<String, dynamic>.from(item), [
            'buildingCode',
            'id',
          ]),
          name: _pickStr(Map<String, dynamic>.from(item), [
            'buildingName',
            'name',
            'buildingCode',
          ]),
        ),
    ].where((e) => e.code.isNotEmpty).toList();
  }

  /// `queryFloor` -> dynamic list of floors in `(areaId, buildingCode)`.
  static Future<List<ECampusOption>> queryFloors({
    String shiroJID = '',
    String proxyUrl = '',
    required String areaId,
    required String buildingCode,
    String platform = 'DING_TALK_H5',
    http.Client? client,
  }) async {
    if (normalizeProxyUrl(proxyUrl).isNotEmpty) {
      final json = await _proxyGet(
        proxyUrl,
        '/api/floors',
        query: {'areaId': areaId, 'buildingCode': buildingCode},
        client: client,
      );
      return _parseProxyOptions(json['rows']);
    }
    final json = await _ecRequest(
      'queryFloor',
      {'areaId': areaId, 'buildingCode': buildingCode},
      shiroJID: shiroJID,
      platform: platform,
      client: client,
    );
    final rows = json['rows'] is List ? json['rows'] as List : const [];
    return [
      for (final item in rows.whereType<Map>())
        ECampusOption(
          code: _pickStr(Map<String, dynamic>.from(item), ['floorCode', 'id']),
          name: _pickStr(Map<String, dynamic>.from(item), [
            'floorName',
            'name',
            'floorCode',
          ]),
        ),
    ].where((e) => e.code.isNotEmpty).toList();
  }

  /// `queryRoom` -> dynamic list of rooms on `(areaId, buildingCode, floorCode)`.
  static Future<List<ECampusOption>> queryRooms({
    String shiroJID = '',
    String proxyUrl = '',
    required String areaId,
    required String buildingCode,
    required String floorCode,
    String platform = 'DING_TALK_H5',
    http.Client? client,
  }) async {
    if (normalizeProxyUrl(proxyUrl).isNotEmpty) {
      final json = await _proxyGet(
        proxyUrl,
        '/api/rooms',
        query: {
          'areaId': areaId,
          'buildingCode': buildingCode,
          'floorCode': floorCode,
        },
        client: client,
      );
      return _parseProxyOptions(json['rows']);
    }
    final json = await _ecRequest(
      'queryRoom',
      {
        'areaId': areaId,
        'buildingCode': buildingCode,
        'floorCode': floorCode,
      },
      shiroJID: shiroJID,
      platform: platform,
      client: client,
    );
    final rows = json['rows'] is List ? json['rows'] as List : const [];
    return [
      for (final item in rows.whereType<Map>())
        ECampusOption(
          code: _pickStr(Map<String, dynamic>.from(item), ['roomCode', 'id']),
          name: _pickStr(Map<String, dynamic>.from(item), [
            'displayRoomName',
            'roomName',
            'roomAlias',
            'roomCode',
          ]),
        ),
    ].where((e) => e.code.isNotEmpty).toList();
  }

  static List<ECampusOption> _parseProxyOptions(dynamic rawRows) {
    final rows = rawRows is List ? rawRows : const [];
    return [
      for (final item in rows.whereType<Map>())
        ECampusOption(
          code: _pickStr(Map<String, dynamic>.from(item), ['code', 'id']),
          name: _pickStr(Map<String, dynamic>.from(item), ['name', 'code']),
        ),
    ].where((e) => e.code.isNotEmpty).toList();
  }

  /// `queryRoomSurplus` -> tries ZUT's `queryISIMSRoomSurplus` first, then `queryRoomSurplus`.
  static Future<ElectricityFetchResult> queryRoomSurplus({
    String shiroJID = '',
    String proxyUrl = '',
    required String areaId,
    required String buildingCode,
    required String floorCode,
    required String roomCode,
    String platform = '',
    String sourceLabel = '易校园自动同步',
    http.Client? client,
  }) async {
    if (normalizeProxyUrl(proxyUrl).isNotEmpty) {
      final json = await _proxyGet(
        proxyUrl,
        '/api/surplus',
        query: {
          'areaId': areaId,
          'buildingCode': buildingCode,
          'floorCode': floorCode,
          'roomCode': roomCode,
        },
        client: client,
      );
      final surplusVal = _parseDouble(json['surplus']);
      final amountVal = _parseDouble(json['amount']);
      final value =
          surplusVal ??
          amountVal ??
          _findNumericKey(json['rawData']) ??
          _findNumericKey(json['rawRows']);
      if (value == null) {
        throw const ECampusException('中转服务返回成功，但未包含有效电量/余额数值');
      }
      return ElectricityFetchResult(
        kwh: value,
        amount: amountVal,
        roomName: '${json['roomName'] ?? ''}'.trim(),
        source: sourceLabel,
      );
    }
    final reqParams = {
      'areaId': areaId,
      'buildingCode': buildingCode,
      'floorCode': floorCode,
      'roomCode': roomCode,
    };
    Map<String, dynamic> json;
    try {
      json = await _ecRequest(
        'queryISIMSRoomSurplus',
        reqParams,
        shiroJID: shiroJID,
        platform: platform,
        client: client,
      );
    } on ECampusException catch (e) {
      if (e.statusCode == 203 || e.statusCode == 404) {
        json = await _ecRequest(
          'queryRoomSurplus',
          reqParams,
          shiroJID: shiroJID,
          platform: platform,
          client: client,
        );
      } else {
        rethrow;
      }
    }
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : const <String, dynamic>{};

    final surplusVal = _parseDouble(data['surplus']);
    final amountVal = _parseDouble(data['amount']);
    final value =
        surplusVal ?? amountVal ?? _findNumericKey(data) ?? _findNumericKey(json['rows']);
    if (value == null) {
      throw const ECampusException('易校园响应成功，但未解析出有效剩余电量/余额字段');
    }
    final roomName = _pickStr(data, ['displayRoomName', 'roomName']);
    return ElectricityFetchResult(
      kwh: value,
      amount: amountVal,
      roomName: roomName,
      source: sourceLabel,
    );
  }

  /// Unified entry called by `AppController.syncElectricityNow()`:
  /// 1) Plan 3: Relay proxy (`ecProxyUrl`) — zero-capture, zero-ad, school-wide
  /// 2) Direct 易校园 (`shiroJID`) — saved room codes or auto `queryBind`
  /// 3) Fallback: advanced custom HTTP URL / Header / Payload
  static Future<ElectricityFetchResult> fetchFromProfile(
    ElectricityProfile profile, {
    http.Client? client,
  }) async {
    if (profile.hasEcProxy) {
      if (!profile.hasEcRoomCodes) {
        throw const ECampusException(
          '已填写中转服务地址，请点击「宿舍设置 → 在线选房」选择你的校区、楼栋、楼层与房间',
        );
      }
      return queryRoomSurplus(
        proxyUrl: profile.ecProxyUrl,
        areaId: profile.ecAreaId,
        buildingCode: profile.ecBuildingCode,
        floorCode: profile.ecFloorCode,
        roomCode: profile.ecRoomCode,
        sourceLabel: '中工电费中转同步',
        client: client,
      );
    }

    if (profile.hasEcAuth) {
      final sourceLabel = '易校园（${profile.meterType.label}）';
      if (profile.hasEcRoomCodes) {
        return queryRoomSurplus(
          shiroJID: profile.shiroJID,
          areaId: profile.ecAreaId,
          buildingCode: profile.ecBuildingCode,
          floorCode: profile.ecFloorCode,
          roomCode: profile.ecRoomCode,
          platform: profile.ecPlatform,
          sourceLabel: sourceLabel,
          client: client,
        );
      }

      // Auto-fallback: check if account already has a bound dorm room in 易校园
      final bound = await queryBindRooms(
        shiroJID: profile.shiroJID,
        platform: profile.ecPlatform,
        bindType: profile.meterType.typeCode,
        client: client,
      );
      if (bound.isNotEmpty) {
        final first = bound.first;
        return queryRoomSurplus(
          shiroJID: profile.shiroJID,
          areaId: first.areaId,
          buildingCode: first.buildingCode,
          floorCode: first.floorCode,
          roomCode: first.roomCode,
          platform: profile.ecPlatform,
          sourceLabel: sourceLabel,
          client: client,
        );
      }

      throw const ECampusException(
        '已填写 shiroJID，但尚未选择房间且账号未绑定默认宿舍。请在「宿舍/接口设置」中点击「在线选择校区/楼栋/房间」',
      );
    }

    if (profile.hasCustomEndpoint) {
      return _fetchFromCustomEndpoint(profile, client: client);
    }

    throw const ECampusException(
      '尚未配置易校园 shiroJID 或自定义接口，请点击右上角「宿舍/接口设置」配置，或直接点击「记一笔电量」手动记录',
    );
  }

  static Future<ElectricityFetchResult> _fetchFromCustomEndpoint(
    ElectricityProfile profile, {
    http.Client? client,
  }) async {
    final endpoint = profile.apiEndpoint.trim();
    final uri = Uri.tryParse(endpoint);
    if (uri == null || !uri.hasScheme) {
      throw const ECampusException('自定义接口地址格式无效，请以 http:// 或 https:// 开头');
    }

    final httpClient = client ?? http.Client();
    final owns = client == null;
    try {
      final headers = <String, String>{
        'User-Agent': 'ZUTClass/3.1 (Android)',
        'Accept': 'application/json, text/plain, */*',
      };
      if (profile.authHeader.trim().isNotEmpty) {
        final rawHeader = profile.authHeader.trim();
        final colon = rawHeader.indexOf(':');
        if (colon > 0) {
          headers[rawHeader.substring(0, colon).trim()] =
              rawHeader.substring(colon + 1).trim();
        } else {
          headers['Authorization'] = rawHeader;
        }
      }

      final payload = profile.customPayload.trim();
      final http.Response response;
      if (payload.isNotEmpty) {
        if (payload.startsWith('{')) {
          headers['Content-Type'] = 'application/json; charset=utf-8';
        } else {
          headers['Content-Type'] =
              'application/x-www-form-urlencoded; charset=UTF-8';
        }
        response = await httpClient
            .post(uri, headers: headers, body: payload)
            .timeout(const Duration(seconds: 15));
      } else {
        response = await httpClient
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 15));
      }

      if (response.statusCode >= 400) {
        throw ECampusException('自定义电费接口返回状态码 ${response.statusCode}');
      }

      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      final parsed = extractKwhFromResponse(body);
      if (parsed == null) {
        throw const ECampusException('未能从自定义接口响应中解析出剩余电量数值');
      }
      return ElectricityFetchResult(
        kwh: parsed,
        source: profile.channelName,
      );
    } on ECampusException {
      rethrow;
    } on TimeoutException {
      throw const ECampusException('请求自定义电费接口超时，请检查网络');
    } on SocketException {
      throw const ECampusException('无法连接自定义电费接口，请检查网络');
    } finally {
      if (owns) httpClient.close();
    }
  }

  /// Parses offline Chinese OCR text from a 易校园 / 完美校园 dorm electricity
  /// screenshot, filtering out clock times, dates, and preset recharge amounts.
  static ElectricityOcrResult parseElectricityOcrText(String rawText) {
    final cleaned = rawText.replaceAll('\r', '\n').trim();
    if (cleaned.isEmpty) return const ElectricityOcrResult();

    final lines = cleaned
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    double? value;
    var unit = '度';

    // 1. Explicit kWh / degree patterns (same line or adjacent next line)
    final degSameLine = RegExp(
      r'(?:剩余电量|可用电量|当前电量|剩余度数|电量余额|购电余量|剩余电费)?[^\d\n]{0,6}(-?\d+(?:\.\d{1,3})?)\s*(?:度|kwh|kw·h|千瓦时)',
      caseSensitive: false,
    );
    for (final line in lines) {
      final m = degSameLine.firstMatch(line);
      if (m != null) {
        final v = double.tryParse(m.group(1)!);
        if (v != null && v >= 0 && v < 10000) {
          value = v;
          unit = '度';
          break;
        }
      }
    }

    // 2. Multi-line layout: "剩余电量" / "剩余电费" / "当前余额" followed by number on next 1-2 lines
    if (value == null) {
      final labelRe = RegExp(
        r'(?:剩余电量|可用电量|当前电量|剩余度数|剩余电费|电费余额|账户余额|当前余额|可用余额)',
      );
      final numOnlyRe = RegExp(r'^[¥￥]?\s*(-?\d+(?:\.\d{1,3})?)\s*(度|元|kwh)?$', caseSensitive: false);
      for (var i = 0; i < lines.length; i++) {
        if (!labelRe.hasMatch(lines[i])) continue;
        // Same line after label
        final after = lines[i].replaceFirst(labelRe, '');
        final inlineNum = RegExp(r'(-?\d+(?:\.\d{1,3})?)').firstMatch(after);
        if (inlineNum != null) {
          final v = double.tryParse(inlineNum.group(1)!);
          if (v != null && v >= 0 && v < 10000) {
            value = v;
            unit = lines[i].contains('元') || lines[i].contains('余额') || lines[i].contains('电费')
                ? (lines[i].contains('度') ? '度' : '元')
                : '度';
            break;
          }
        }
        // Check next 1..2 lines
        for (var j = i + 1; j <= i + 2 && j < lines.length; j++) {
          final m = numOnlyRe.firstMatch(lines[j]);
          if (m != null) {
            final v = double.tryParse(m.group(1)!);
            if (v != null && v >= 0 && v < 10000) {
              value = v;
              final u = (m.group(2) ?? '').toLowerCase();
              if (u == '元' || (u.isEmpty && (lines[i].contains('电费') || lines[i].contains('余额')))) {
                unit = '元';
              }
              break;
            }
          }
        }
        if (value != null) break;
      }
    }

    // 3. Fallback: decimal number (e.g. 42.68) ignoring preset recharge amounts & timestamps
    if (value == null) {
      const presetRecharges = {10, 20, 30, 50, 100, 200, 300, 500};
      for (final line in lines) {
        if (RegExp(r'\d{1,2}:\d{2}|20\d{2}[-/年]|%').hasMatch(line)) continue;
        final m = RegExp(r'(?:^|[^\d])(\d+\.\d{1,2})(?:[^\d]|$)').firstMatch(line);
        if (m != null) {
          final v = double.tryParse(m.group(1)!);
          final isPreset =
              v != null &&
              v == v.roundToDouble() &&
              presetRecharges.contains(v.toInt());
          if (v != null && v >= 0 && v < 5000 && !isPreset) {
            value = v;
            if (line.contains('元') || line.contains('¥') || line.contains('￥')) {
              unit = '元';
            }
            break;
          }
        }
      }
    }

    // 4. Detect dorm building / room hint
    var roomHint = '';
    final roomRe = RegExp(
      r'(?:[南北东西中]苑|[龙湖中原航空港]+校区)?[^\s，。,]{0,8}(?:号楼|号公寓|公寓|宿舍|组团|栋)[\s\-·]*[A-Za-z]?\d{3,4}',
    );
    final rm = roomRe.firstMatch(cleaned);
    if (rm != null) {
      roomHint = rm.group(0)!.replaceAll(RegExp(r'\s+'), ' ').trim();
    }

    // 5. Detect meter type hint
    var meterHint = '';
    if (cleaned.contains('空调')) {
      meterHint = '空调电';
    } else if (cleaned.contains('照明')) {
      meterHint = '照明电';
    }

    return ElectricityOcrResult(
      kwh: value,
      roomHint: roomHint,
      meterHint: meterHint,
      unit: unit,
      rawText: cleaned,
    );
  }

  /// Extracts kWh from common 易校园/完美校园/新开普 JSON or HTML responses.
  static double? extractKwhFromResponse(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return null;

    // 1. HTML attribute style: left-degree="42.5"
    final attrMatch = RegExp(r'left-degree="([0-9]+(?:\.[0-9]+)?)"').firstMatch(
      trimmed,
    );
    if (attrMatch != null) {
      return double.tryParse(attrMatch.group(1)!);
    }

    // 2. JSON payload search
    try {
      final decoded = jsonDecode(trimmed);
      final found = _findNumericKey(decoded);
      if (found != null) return found;
    } catch (_) {}

    // 3. Chinese text fallback: 剩余电量 35.6 度
    final textMatch = RegExp(
      r'(?:剩余电量|剩余|余额|电量)[^\d]{0,8}(\d+(?:\.\d+)?)',
    ).firstMatch(trimmed);
    if (textMatch != null) {
      return double.tryParse(textMatch.group(1)!);
    }

    return null;
  }

  static const _candidateKeys = [
    'surplus',
    'leftdegree',
    'degree',
    'kwh',
    'quantity',
    'remaining',
    'remain',
    'electricity',
    'amount',
    'balance',
    'oddfare',
  ];

  static double? _findNumericKey(dynamic node) {
    if (node is Map) {
      for (final entry in node.entries) {
        final key = '${entry.key}'.toLowerCase().replaceAll('_', '');
        if (_candidateKeys.any(key.contains)) {
          final parsed = _parseDouble(entry.value);
          if (parsed != null) return parsed;
        }
      }
      for (final value in node.values) {
        final nested = _findNumericKey(value);
        if (nested != null) return nested;
      }
    } else if (node is List) {
      for (final item in node) {
        final nested = _findNumericKey(item);
        if (nested != null) return nested;
      }
    }
    return null;
  }

  static String _pickStr(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = map[k];
      if (v != null && '$v'.trim().isNotEmpty && '$v' != 'null') {
        return '$v'.trim();
      }
    }
    return '';
  }

  static int? _parseInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  static double? _parseDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) {
      final cleaned = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(v);
      if (cleaned != null) return double.tryParse(cleaned.group(0)!);
    }
    return null;
  }
}
