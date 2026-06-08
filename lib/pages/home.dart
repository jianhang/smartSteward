import 'package:flutter/material.dart';
import '../services/api.dart';
import '../services/app_state.dart';
import '../services/expiry_service.dart';
import 'cook.dart';
import 'shopping.dart';
import 'chart.dart';
import 'recipes_page.dart';

class HomePage extends StatefulWidget {
  final void Function(int) onCategoryTap;
  const HomePage({super.key, required this.onCategoryTap});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int food = 0, medicine = 0, other = 0;
  int expiring = 0, expired = 0;
  bool loading = true;
  dynamic _dailyRecipe;

  @override
  void initState() {
    super.initState();
    _load();
    inventoryNotifier.addListener(_onInventoryChange);
  }

  @override
  void dispose() {
    inventoryNotifier.removeListener(_onInventoryChange);
    super.dispose();
  }

  void _onInventoryChange() => _load();

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final results = await Future.wait([
        ApiClient.getIngredients(type: 'food'),
        ApiClient.getIngredients(type: 'medicine'),
        ApiClient.getIngredients(type: 'other'),
      ]);
      if (!mounted) return;
      final all = [...results[0], ...results[1], ...results[2]];
      final days = await ExpiryService.getDays();
      int near = 0, out = 0;
      for (final i in all) {
        final d = _daysUntilExpiry(i['expiryDate']);
        if (d == null) continue;
        if (d < 0) { out++; }
        else if (d <= days) { near++; }
      }
      setState(() {
        food = results[0].length;
        medicine = results[1].length;
        other = results[2].length;
        expiring = near;
        expired = out;
        loading = false;
      });
      _loadDaily();
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadDaily() async {
    try {
      final res = await ApiClient.getDailyRecipe();
      if (mounted && res != null) {
        setState(() => _dailyRecipe = res['recipe']);
      }
    } catch (_) {}
  }

  int? _daysUntilExpiry(dynamic raw) {
    if (raw == null) return null;
    try {
      return DateTime.parse(raw.toString()).difference(DateTime.now()).inDays;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('智能管家'),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: NameAvatar(name: ApiClient.userName, size: 32),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 过期提醒
                  if (expired > 0 || expiring > 0) ...[
                    _buildAlertBanner(theme),
                    const SizedBox(height: 12),
                  ],

                  // 今日推荐
                  if (_dailyRecipe != null)
                    _buildDailyCard(theme),

                  // 分类卡片
                  Row(
                    children: [
                      Expanded(
                        child: _CategoryCard(
                          icon: Icons.restaurant_rounded,
                          label: '食物',
                          count: food,
                          color: Colors.orange,
                          onTap: () => widget.onCategoryTap(1),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _CategoryCard(
                          icon: Icons.medication_rounded,
                          label: '药品',
                          count: medicine,
                          color: Colors.blue,
                          onTap: () => widget.onCategoryTap(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _CategoryCard(
                          icon: Icons.inventory_2_rounded,
                          label: '日用品',
                          count: other,
                          color: Colors.purple,
                          onTap: () => widget.onCategoryTap(3),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  Text(
                    '快捷功能',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.ramen_dining,
                          label: 'AI 做饭',
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const CookPage()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.shopping_cart_outlined,
                          label: '购物清单',
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const ShoppingPage()),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.analytics_outlined,
                          label: '数据统计',
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const ChartPage()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.menu_book_outlined,
                          label: '我的菜谱',
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const RecipesPage()),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildDailyCard(ThemeData theme) {
    if (_dailyRecipe == null) return const SizedBox();
    return Card(
      color: theme.colorScheme.tertiaryContainer.withOpacity(0.4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, size: 18, color: theme.colorScheme.tertiary),
                const SizedBox(width: 6),
                Text('今日推荐', style: TextStyle(color: theme.colorScheme.tertiary, fontWeight: FontWeight.bold, fontSize: 14)),
                const Spacer(),
                Text('${_dailyRecipe['totalTime'] ?? 0}分钟', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            Text(_dailyRecipe['title'] ?? '', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            if (_dailyRecipe['description'] != null && _dailyRecipe['description'].toString().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(_dailyRecipe['description'] ?? '', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAlertBanner(ThemeData theme) {
    final messages = <Widget>[];
    if (expired > 0) {
      messages.add(
        ListTile(
          leading: Icon(Icons.cancel, color: theme.colorScheme.error),
          title: Text(
            '$expired 件物品已过期',
            style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w600),
          ),
          subtitle: const Text('请及时清理'),
          contentPadding: EdgeInsets.zero,
        ),
      );
    }
    if (expiring > 0) {
      messages.add(
        ListTile(
          leading: Icon(Icons.warning_amber_rounded, color: Colors.amber.shade700),
          title: Text(
            '$expiring 件物品即将过期',
            style: TextStyle(color: Colors.amber.shade800, fontWeight: FontWeight.w600),
          ),
          subtitle: const Text('请尽快使用'),
          contentPadding: EdgeInsets.zero,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.notifications_active_rounded, color: theme.colorScheme.error, size: 20),
            const SizedBox(width: 6),
            Text('过期提醒', style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.error)),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          color: theme.colorScheme.errorContainer.withOpacity(0.3),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(children: messages),
          ),
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 12),
              Text(
                '$count',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 8),
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
