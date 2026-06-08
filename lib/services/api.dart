import 'dart:convert';
import 'package:http/http.dart' as http;

const String baseUrl = 'http://localhost:3000';

class ApiClient {
  static String _token = '';
  static String _userName = '';

  static void setToken(String t) => _token = t;
  static String get token => _token;
  static void setUserName(String n) => _userName = n;
  static String get userName => _userName;

  static Future<Map<String, String>> _headers() async {
    final h = <String, String>{'Content-Type': 'application/json'};
    if (_token.isNotEmpty) h['Authorization'] = 'Bearer $_token';
    return h;
  }

  static Future<dynamic> get(String path, {Map<String, String>? params}) async {
    var uri = Uri.parse('$baseUrl$path');
    if (params != null) uri = uri.replace(queryParameters: params);
    final res = await http.get(uri, headers: await _headers());
    if (res.statusCode >= 400) throw Exception(_error(res));
    final decoded = jsonDecode(res.body);
    return decoded is List ? decoded : [decoded];
  }

  static Future<dynamic> post(String path, Map<String, dynamic> data) async {
    final res = await http.post(Uri.parse('$baseUrl$path'), headers: await _headers(), body: jsonEncode(data));
    if (res.statusCode >= 400) throw Exception(_error(res));
    return jsonDecode(res.body);
  }

  static Future<dynamic> put(String path, Map<String, dynamic> data) async {
    final res = await http.put(Uri.parse('$baseUrl$path'), headers: await _headers(), body: jsonEncode(data));
    if (res.statusCode >= 400) throw Exception(_error(res));
    return jsonDecode(res.body);
  }

  static Future<void> del(String path) async {
    final res = await http.delete(Uri.parse('$baseUrl$path'), headers: await _headers());
    if (res.statusCode >= 400) throw Exception(_error(res));
  }

  static String _error(http.Response res) {
    try { return jsonDecode(res.body)['error'] ?? '请求失败'; }
    catch (_) { return '服务器错误'; }
  }

  // ====== 物品 API ======
  static Future<List<dynamic>> getIngredients({String? type, String? category}) async {
    return await get('/api/ingredients', params: {
      if (type != null) 'type': type,
      if (category != null && category != '全部') 'category': category,
    });
  }

  static Future<dynamic> createIngredient(Map<String, dynamic> data) => post('/api/ingredients', data);
  static Future<dynamic> updateIngredient(String id, Map<String, dynamic> data) => put('/api/ingredients/$id', data);
  static Future<void> deleteIngredient(String id) => del('/api/ingredients/$id');

  // ====== 过期检查 ======
  static Future<List<dynamic>> getExpiring({int days = 3}) async =>
      await get('/api/ingredients/expiring', params: {'days': '$days'});

  // ====== 每日推荐 ======
  static Future<dynamic> getDailyRecipe() async {
    final res = await http.get(Uri.parse('$baseUrl/api/recipes/daily'), headers: await _headers());
    if (res.statusCode >= 400) throw Exception(_error(res));
    return jsonDecode(res.body);
  }

  // ====== 操作日志 ======
  static Future<List<dynamic>> getActivity({int limit = 50}) async =>
      await get('/api/activity', params: {'limit': '$limit'});

  // ====== API Key ======
  static Future<void> setApiKey(String key) => put('/api/user/api-key', {'apiKey': key});

  // ====== 冲突分析 ======
  static Future<dynamic> checkConflict(String itemType) => post('/api/items/conflict-check', {'itemType': itemType});

  // ====== 菜谱 ======
  static Future<dynamic> generateRecipes(List<String> ids) => post('/api/recipes/generate', {'ingredientIds': ids});
  static Future<List<dynamic>> getRecipes() async => await get('/api/recipes');
  static Future<dynamic> saveRecipe(Map<String, dynamic> data) => post('/api/recipes', data);
  static Future<void> deleteRecipe(String id) => del('/api/recipes/$id');

  // ====== 购物清单 ======
  static Future<List<dynamic>> getShopping() async => await get('/api/shopping');
  static Future<dynamic> addShopping(String name, {double? quantity, String? unit}) => post('/api/shopping', {'name': name, 'quantity': quantity, 'unit': unit});
  static Future<void> toggleShopping(String id, bool purchased) => put('/api/shopping/$id', {'isPurchased': purchased});
  static Future<void> deleteShopping(String id) => del('/api/shopping/$id');
}
