import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/api.dart';
import '../services/expiry_service.dart';

class ChartPage extends StatefulWidget {
  const ChartPage({super.key});

  @override
  State<ChartPage> createState() => _ChartPageState();
}

class _ChartPageState extends State<ChartPage> {
  List<dynamic> _food = [];
  List<dynamic> _med = [];
  List<dynamic> _other = [];
  List<dynamic> _expiring = [];
  bool _loading = true;
  String? _error;
  int _expiringDays = 3;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _expiringDays = await ExpiryService.getDays();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.getIngredients(type: 'food'),
        ApiClient.getIngredients(type: 'medicine'),
        ApiClient.getIngredients(type: 'other'),
      ]);
      if (!mounted) return;
      final all = [...results[0], ...results[1], ...results[2]];
      final now = DateTime.now();
      final days = await ExpiryService.getDays();
      final expiring = all.where((i) {
        final d = _daysUntil(i['expiryDate'], now);
        return d != null && d <= days && d >= 0;
      }).toList();
      setState(() {
        _food = results[0];
        _med = results[1];
        _other = results[2];
        _expiring = expiring;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceAll('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  int? _daysUntil(dynamic raw, DateTime now) {
    if (raw == null) return null;
    try {
      return DateTime.parse(raw.toString()).difference(now).inDays;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('数据统计')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('数据统计')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('重试'),
              ),
            ],
          ),
        ),
      );
    }

    final total = _food.length + _med.length + _other.length;
    final now = DateTime.now();
    final stats = _calcStats(now);

    return Scaffold(
      appBar: AppBar(
        title: const Text('数据统计'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load, tooltip: '刷新'),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: total == 0
            ? ListView(children: [
                const SizedBox(height: 80),
                Center(child: Icon(Icons.inbox_rounded, size: 80, color: theme.colorScheme.outlineVariant)),
                const SizedBox(height: 16),
                Center(child: Text('暂无数据，先去添加物品吧', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 16))),
              ])
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 摘要卡片
                  _buildSummaryCards(theme, stats, total),
                  const SizedBox(height: 20),

                  // 饼图：过期分布
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('过期状态分布', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 220,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _buildPieChart(stats),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 2,
                                  child: _buildPieLegend(stats),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 柱状图：各分类过期分布
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('各分类过期分布', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('红色=已过期  橙色=即将过期  绿色=新鲜', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 220,
                            child: _buildStackedBarChart(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 即将过期列表
                  if (_expiring.isNotEmpty) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.warning_amber_rounded, color: Colors.amber.shade700, size: 20),
                                const SizedBox(width: 6),
                                Text('即将过期 (${_expiring.length} 件)', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.amber.shade800)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ..._expiring.map((i) {
                              final days = _daysUntil(i['expiryDate'], now);
                              final typeIcon = i['type'] == 'food'
                                  ? Icons.restaurant
                                  : i['type'] == 'medicine'
                                      ? Icons.medication
                                      : Icons.inventory_2;
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: (i['type'] == 'food' ? Colors.orange : i['type'] == 'medicine' ? Colors.blue : Colors.purple).withOpacity(0.15),
                                  child: Icon(typeIcon, size: 20),
                                ),
                                title: Text(i['name'] ?? '未知'),
                                subtitle: Text(i['expiryDate']?.toString().substring(0, 10) ?? ''),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: days == 0 ? Colors.red.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    days == 0 ? '今天' : '$days 天后',
                                    style: TextStyle(
                                      color: days == 0 ? Colors.red : Colors.orange,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                dense: true,
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  _StatsResult _calcStats(DateTime now) {
    int expired = 0, soon = 0, fresh = 0;
    for (final list in [_food, _med, _other]) {
      for (final i in list) {
        final d = _daysUntil(i['expiryDate'], now);
        if (d == null) continue;
        if (d < 0) { expired++; }
        else if (d <= _expiringDays) { soon++; }
        else { fresh++; }
      }
    }
    return _StatsResult(expired: expired, soon: soon, fresh: fresh);
  }

  Widget _buildSummaryCards(ThemeData theme, _StatsResult stats, int total) {
    return Row(
      children: [
        _buildStatCard(theme, '总物品', '$total', Icons.inventory_2, Colors.deepOrange),
        const SizedBox(width: 8),
        _buildStatCard(theme, '已过期', '${stats.expired}', Icons.cancel, Colors.red),
        const SizedBox(width: 8),
        _buildStatCard(theme, '将过期', '${stats.soon}', Icons.warning_amber, Colors.amber),
      ],
    );
  }

  Widget _buildStatCard(ThemeData theme, String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: color)),
              Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPieChart(_StatsResult stats) {
    final total = stats.expired + stats.soon + stats.fresh;
    if (total == 0) return const Center(child: Text('暂无数据'));

    return PieChart(
      PieChartData(
        sectionsSpace: 3,
        centerSpaceRadius: 40,
        sections: [
          PieChartSectionData(
            value: stats.expired.toDouble(),
            title: '${stats.expired}',
            color: Colors.red,
            radius: 55,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
          ),
          PieChartSectionData(
            value: stats.soon.toDouble(),
            title: '${stats.soon}',
            color: Colors.orange,
            radius: 55,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
          ),
          PieChartSectionData(
            value: stats.fresh.toDouble(),
            title: '${stats.fresh}',
            color: Colors.green,
            radius: 55,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildPieLegend(_StatsResult stats) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _legendItem(Colors.red, '已过期', stats.expired),
        const SizedBox(height: 12),
        _legendItem(Colors.orange, '即将过期', stats.soon),
        const SizedBox(height: 12),
        _legendItem(Colors.green, '新鲜', stats.fresh),
      ],
    );
  }

  Widget _legendItem(Color color, String label, int count) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 13)),
        const Spacer(),
        Text('$count', style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
      ],
    );
  }

  Widget _buildStackedBarChart() {
    final now = DateTime.now();
    
    _CatBreakdown _count(String type, List<dynamic> items) {
      int expired = 0, soon = 0, fresh = 0;
      for (final i in items) {
        final d = _daysUntil(i['expiryDate'], now);
        if (d == null) continue;
        if (d < 0) expired++;
        else if (d <= _expiringDays) soon++;
        else fresh++;
      }
      return _CatBreakdown(expired: expired, soon: soon, fresh: fresh);
    }

    final food = _count('food', _food);
    final med = _count('med', _med);
    final other = _count('other', _other);

    final maxY = [
      food.expired + food.soon + food.fresh,
      med.expired + med.soon + med.fresh,
      other.expired + other.soon + other.fresh,
    ].reduce((a, b) => a > b ? a : b).toDouble();
    double ceil = ((maxY / 5).ceil() * 5).toDouble();
    if (ceil < 5) ceil = 5.0;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: ceil,
        barGroups: [
          _stackedGroup('食物', food.expired, food.soon, food.fresh, 0),
          _stackedGroup('药品', med.expired, med.soon, med.fresh, 1),
          _stackedGroup('日用品', other.expired, other.soon, other.fresh, 2),
        ],
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: ceil / 5,
          getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade200, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                if (value == 0 || value == ceil) return const SizedBox();
                return Text('${value.toInt()}', style: TextStyle(color: Colors.grey.shade500, fontSize: 11));
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, meta) {
                String text;
                switch (value.toInt()) {
                  case 0: text = '食物'; break;
                  case 1: text = '药品'; break;
                  case 2: text = '日用品'; break;
                  default: text = '';
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final names = ['已过期', '即将过期', '新鲜'];
              return BarTooltipItem(
                '${names[rodIndex]}: ${rod.toY.toInt()} 件',
                const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
              );
            },
          ),
        ),
      ),
    );
  }

  BarChartGroupData _stackedGroup(String label, int expired, int soon, int fresh, int x) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: expired.toDouble(),
          color: Colors.red,
          width: 44,
          borderRadius: fresh + soon > 0 ? BorderRadius.zero : const BorderRadius.vertical(top: Radius.circular(6)),
        ),
        BarChartRodData(
          toY: (expired + soon).toDouble(),
          color: Colors.orange,
          width: 44,
          borderRadius: fresh > 0 ? BorderRadius.zero : (expired > 0 ? BorderRadius.zero : const BorderRadius.vertical(top: Radius.circular(6))),
        ),
        BarChartRodData(
          toY: (expired + soon + fresh).toDouble(),
          color: Colors.green,
          width: 44,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
      ],
    );
  }
}

class _CatBreakdown {
  final int expired, soon, fresh;
  const _CatBreakdown({required this.expired, required this.soon, required this.fresh});
}

class _StatsResult {
  final int expired;
  final int soon;
  final int fresh;
  const _StatsResult({required this.expired, required this.soon, required this.fresh});
}
