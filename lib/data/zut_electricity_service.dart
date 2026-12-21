import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/models/electricity_model.dart';

class ElectricityFetchResult {
  const ElectricityFetchResult({
    required this.kwh,
    required this.source,
  });

  final double kwh;
  final String source;
}

/// Supports direct HTTP syncing from user-configured 易校园 / 完美校园 / campus
/// electricity JSON or HTML endpoints without bundling hardcoded private tokens.
class ZutElectricityService {
  const ZutElectricityService._();

  static Future<ElectricityFetchResult> fetchFromProfile(
    ElectricityProfile profile, {
    http.Client? client,
  }) async {
    final endpoint = profile.apiEndpoint.trim();
    if (endpoint.isEmpty) {
      throw const FormatException('尚未配置电费查询接口，请先在下方设置接口地址或直接手动录入当前电量');
    }
    final uri = Uri.tryParse(endpoint);
    if (uri == null || !uri.hasScheme) {
      throw const FormatException('接口地址格式无效，请以 http:// 或 https:// 开头');
    }

    final httpClient = client ?? http.Client();
    final owns = client == null;
    try {
      final headers = <String, String>{
        'User-Agent': 'ZUTClass/1.0 (Android)',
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
        throw Exception('电费服务返回状态码 ${response.statusCode}');
      }

      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      final parsed = extractKwhFromResponse(body);
      if (parsed == null) {
        throw const FormatException('未能从接口响应中解析出剩余电量数值');
      }
      return ElectricityFetchResult(
        kwh: parsed,
        source: profile.channelName,
      );
    } finally {
      if (owns) httpClient.close();
    }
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
    'balance',
    'oddfare',
  ];

  static double? _findNumericKey(dynamic node) {
    if (node is Map) {
      for (final entry in node.entries) {
        final key = '${entry.key}'.toLowerCase().replaceAll('_', '');
        if (_candidateKeys.any(key.contains)) {
          final value = entry.value;
          if (value is num) return value.toDouble();
          if (value is String) {
            final cleaned = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(value);
            if (cleaned != null) return double.tryParse(cleaned.group(0)!);
          }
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
}
