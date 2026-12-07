import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

/// Tên nhà máy đang điều khiển. Qua cloud: gateway trả tên theo Gateway Key.
/// Kết nối nội bộ (hoặc gateway chưa cập nhật): lấy tên bản đồ đã chọn trong Cài đặt.
class FactoryInfo {
  static final ValueNotifier<String?> name = ValueNotifier(null);
  static const invalidKey = 'Gateway key không hợp lệ';

  static const _namePref = 'factory_name';
  static const _identPref = 'factory_name_ident';
  static int _generation = 0;

  static Future<void> refresh() async {
    final generation = ++_generation;
    final prefs = await SharedPreferences.getInstance();
    final base = await ApiService.baseUrl;
    final key = await ApiService.gatewayKey;
    final ident = '$base|${key ?? ''}';
    // Tên đã lưu chỉ dùng lại khi vẫn đúng máy chủ + key đó
    name.value = prefs.getString(_identPref) == ident ? prefs.getString(_namePref) : null;

    String? result;
    try {
      if (key != null) {
        final r = await http.get(Uri.parse('$base/_gateway/factory-info'),
            headers: {'X-Gateway-Key': key}).timeout(const Duration(seconds: 8));
        if (r.statusCode == 200) {
          result = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['name']?.toString();
        } else if (r.statusCode == 403) {
          if (generation != _generation) return;
          await prefs.remove(_namePref);
          name.value = invalidKey;
          return;
        }
      }
      result ??= await _selectedMapName(prefs);
    } catch (_) {
      return; // mất mạng: giữ tên đã lưu
    }
    if (generation != _generation) return;
    name.value = result;
    if (result == null) {
      await prefs.remove(_namePref);
    } else {
      await prefs.setString(_namePref, result);
      await prefs.setString(_identPref, ident);
    }
  }

  static Future<String?> _selectedMapName(SharedPreferences prefs) async {
    final mapId = prefs.getString('selected_map_id');
    if (mapId == null || mapId.isEmpty) return null;
    for (final m in await ApiService.getMaps()) {
      if ((m['id'] ?? m['map_id'])?.toString() == mapId) return m['name']?.toString();
    }
    return null;
  }
}
