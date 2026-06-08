import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

class ExpiryService {
  static bool _checkedThisSession = false;

  static const _defaultDays = 3;
  static const _minDays = 3;
  static const _maxDays = 30;

  static Future<int> getDays() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getInt('expiry_days') ?? _defaultDays;
    return v.clamp(_minDays, _maxDays);
  }

  static Future<void> setDays(int days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('expiry_days', days.clamp(_minDays, _maxDays));
  }

  static Future<void> checkOnStartup(BuildContext context) async {
    if (_checkedThisSession) return;
    _checkedThisSession = true;

    // 今天已经看过就不再弹
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now();
    final last = prefs.getString('expiry_last_dismiss');
    final todayStr = '${today.year}-${today.month}-${today.day}';
    if (last == todayStr) return;

    try {
      final days = await getDays();
      final expiring = await ApiClient.getExpiring(days: days);
      final all = await ApiClient.getIngredients();
      final now = DateTime.now();
      final expired = all.where((i) {
        try { return DateTime.parse(i['expiryDate']).isBefore(now); }
        catch (_) { return false; }
      }).toList();

      if (expiring.isEmpty && expired.isEmpty) return;

      await Future.delayed(const Duration(milliseconds: 500));
      if (!context.mounted) return;

      if (context.mounted) {
        _showDialog(context, expired.length, expiring.length, expiring, expired, days, () async {
          await prefs.setString('expiry_last_dismiss', todayStr);
        });
      }
    } catch (_) {}
  }

  static void _showDialog(
    BuildContext context,
    int expiredCount,
    int expiringCount,
    List<dynamic> expiring,
    List<dynamic> expired,
    int days,
    VoidCallback onSkipToday,
  ) {
    final theme = Theme.of(context);
    bool skipToday = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setInner) => AlertDialog(
          title: Row(children: [
            Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error),
            const SizedBox(width: 8),
            const Text('过期提醒'),
          ]),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (expiredCount > 0)
                  Container(
                    width: double.infinity, padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.red.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
                    child: Text('⚠️ $expiredCount 件物品已过期，请及时清理', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600)),
                  ),
                if (expiredCount > 0 && expiringCount > 0) const SizedBox(height: 10),
                if (expiringCount > 0)
                  Container(
                    width: double.infinity, padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.orange.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
                    child: Text('⏰ $expiringCount 件物品 $days 天内过期', style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.w600)),
                  ),
                const SizedBox(height: 12),
                ...expiring.take(3).map((i) => ListTile(
                  dense: true, contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.circle, size: 8, color: Colors.orange.shade400),
                  title: Text('${i['name']}', style: const TextStyle(fontSize: 13)),
                  subtitle: Text(_formatDate(i['expiryDate']), style: const TextStyle(fontSize: 11)),
                )),
                ...expired.take(3).map((i) => ListTile(
                  dense: true, contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.circle, size: 8, color: Colors.red),
                  title: Text('${i['name']}', style: const TextStyle(fontSize: 13, color: Colors.red)),
                  subtitle: const Text('已过期', style: TextStyle(fontSize: 11, color: Colors.red)),
                )),
              ],
            ),
          ),
          actions: [
            Row(
              children: [
                Checkbox(
                  value: skipToday,
                  onChanged: (v) => setInner(() => skipToday = v ?? false),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                GestureDetector(
                  onTap: () => setInner(() => skipToday = !skipToday),
                  child: const Text('今天不再提示', style: TextStyle(fontSize: 12)),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    if (skipToday) onSkipToday();
                    Navigator.pop(ctx);
                  },
                  child: const Text('知道了'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(dynamic raw) {
    if (raw == null) return '';
    try {
      final d = DateTime.parse(raw.toString());
      final days = d.difference(DateTime.now()).inDays;
      if (days < 0) return '已过期 ${-days} 天';
      if (days == 0) return '今天过期';
      return '${days} 天后过期';
    } catch (_) { return ''; }
  }
}
