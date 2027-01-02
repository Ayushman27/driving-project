import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Base API origin. Defaults to the live production site; override via:
///   flutter run --dart-define=API_BASE=https://padmalayadl.vercel.app
const String apiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://padmalaya.online',
);

const String trustedOrigin = String.fromEnvironment(
  'APP_ORIGIN',
  defaultValue: 'https://padmalaya.online',
);

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, this.status);

  @override
  String toString() => message;
}

class ApiClient {
  static final ApiClient instance = ApiClient._();
  ApiClient._();

  static const _cookieKey = 'pad_session_cookie';
  String? _cookie;
  bool _loaded = false;

  Future<void> init() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _cookie = prefs.getString(_cookieKey);
    _loaded = true;
  }

  Future<void> _saveCookie(String? cookie) async {
    _cookie = cookie;
    final prefs = await SharedPreferences.getInstance();
    if (cookie == null || cookie.isEmpty) {
      await prefs.remove(_cookieKey);
    } else {
      await prefs.setString(_cookieKey, cookie);
    }
  }

  Future<void> clearSession() => _saveCookie(null);

  void _captureCookie(Map<String, String> headers) {
    final raw = headers['set-cookie'];
    if (raw == null) return;
    // Match `pad=<hex>` or cleared cookie `pad=;`
    final match = RegExp(r'(?:^|,\s*)pad=([a-f0-9]*)').firstMatch(raw);
    if (match != null) {
      final value = match.group(1) ?? '';
      if (value.isEmpty) {
        unawaited(_saveCookie(null));
      } else {
        unawaited(_saveCookie('pad=$value'));
      }
    }
  }

  Future<dynamic> request(
    String path, {
    String? method,
    Object? body,
    bool background = false,
  }) async {
    await init();
    final httpMethod = method ?? (body != null ? 'POST' : 'GET');
    final uri = Uri.parse('$apiBase/api/$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'X-Padmalaya': '1',
      'X-Background': background ? '1' : '0',
      'Origin': trustedOrigin,
    };
    if (_cookie != null && _cookie!.isNotEmpty) {
      headers['Cookie'] = _cookie!;
    }

    http.Response response;
    final encoded = body != null ? jsonEncode(body) : null;
    try {
      switch (httpMethod.toUpperCase()) {
        case 'GET':
          response = await http.get(uri, headers: headers).timeout(const Duration(seconds: 20));
          break;
        case 'POST':
          response = await http.post(uri, headers: headers, body: encoded).timeout(const Duration(seconds: 20));
          break;
        case 'PATCH':
          response = await http.patch(uri, headers: headers, body: encoded).timeout(const Duration(seconds: 20));
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: headers, body: encoded).timeout(const Duration(seconds: 20));
          break;
        default:
          throw ApiException('Unsupported method: $httpMethod', 400);
      }
    } on TimeoutException {
      throw ApiException('Request timed out. Please try again.', 504);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Unable to reach server. Check your internet connection.', 503);
    }

    _captureCookie(response.headers);

    Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Please try again', response.statusCode);
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg = (json['error'] ?? 'Please try again').toString();
      if (response.statusCode == 401 && msg == 'Sign in again') {
        await clearSession();
      }
      throw ApiException(msg, response.statusCode);
    }
    return json['data'];
  }
}

/// IST (+05:30) formatting helpers matching src/ui.jsx exactly.
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

DateTime _nowIst() => DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

String _two(int n) => n.toString().padLeft(2, '0');

String istClock() {
  final d = _nowIst();
  return '${d.year}-${_two(d.month)}-${_two(d.day)} ${_two(d.hour)}:${_two(d.minute)}';
}

String istToday() => istClock().substring(0, 10);

String addDays(String isoDate, int days) {
  final parts = isoDate.split('-').map(int.parse).toList();
  final dt = DateTime.utc(parts[0], parts[1], parts[2]).add(Duration(days: days));
  return '${dt.year}-${_two(dt.month)}-${_two(dt.day)}';
}

String fmtDate(String? isoDate) {
  if (isoDate == null || isoDate.isEmpty) return '—';
  final parts = isoDate.split(' ').first.split('-');
  if (parts.length != 3) return isoDate;
  final y = parts[0];
  final m = int.tryParse(parts[1]) ?? 1;
  final d = parts[2].padLeft(2, '0');
  return '$d ${_months[(m - 1).clamp(0, 11)]} $y';
}

String fmtTime(String? hhmm) {
  if (hhmm == null || hhmm.isEmpty) return '—';
  final parts = hhmm.split(':');
  if (parts.length < 2) return hhmm;
  final h = int.tryParse(parts[0]) ?? 0;
  final m = parts[1].padLeft(2, '0');
  final period = h >= 12 ? 'PM' : 'AM';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '${_two(h12)}:$m $period';
}

String fmtEntryTime(String? hhmmss) {
  if (hhmmss == null || hhmmss.isEmpty) return '—';
  final parts = hhmmss.split(':');
  if (parts.length < 3) return fmtTime(hhmmss);
  final h = int.tryParse(parts[0]) ?? 0;
  final m = parts[1].padLeft(2, '0');
  final s = parts[2].padLeft(2, '0');
  final period = h >= 12 ? 'PM' : 'AM';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '${_two(h12)}:$m:$s $period';
}

String slotRange(Map<String, dynamic>? slot) {
  if (slot == null) return '—';
  return '${fmtTime(slot['startTime']?.toString())} – ${fmtTime(slot['endTime']?.toString())}';
}

String fmtStamp(String? isoInstant) {
  if (isoInstant == null || isoInstant.isEmpty) return '—';
  final parsed = DateTime.tryParse(isoInstant);
  if (parsed == null) return '—';
  final d = parsed.toUtc().add(const Duration(hours: 5, minutes: 30));
  return '${d.year}-${_two(d.month)}-${_two(d.day)} ${_two(d.hour)}:${_two(d.minute)}:${_two(d.second)}';
}

String fmtInr(num amount) {
  final s = amount.toInt().toString();
  if (s.length <= 3) return s;
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '${groups.join(',')},$last3';
}

String padBillNumber(dynamic id) => id.toString().padLeft(6, '0');

int daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;
