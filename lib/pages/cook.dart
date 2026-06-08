import 'package:flutter/material.dart';
import '../services/api.dart';

class CookPage extends StatefulWidget {
  const CookPage({super.key});

  @override
  State<CookPage> createState() => _CookPageState();
}

class _CookPageState extends State<CookPage> {
  List<dynamic> _ingredients = [];
  Set<String> _selected = {};
  bool _loading = true, _generating = false;
  List<dynamic> _recipes = [];
  List<String> _usedIngredientNames = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await ApiClient.getIngredients(type: 'food');
      final ids = d.map((i) => '${i['id']}').toSet();
      setState(() {
        _ingredients = d;
        _selected = ids;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _generate() async {
    if (_selected.isEmpty) {
      _showMsg('请选择食材');
      return;
    }
    setState(() {
      _generating = true;
      _recipes = [];
    });
    try {
      final r = await ApiClient.generateRecipes(_selected.toList());
      setState(() {
        _recipes = List.from(r['recipes'] ?? []);
        _usedIngredientNames = List<String>.from(r['ingredients'] ?? []);
        _generating = false;
      });
    } catch (e) {
      _showMsg('$e'.replaceAll('Exception: ', ''));
      setState(() => _generating = false);
    }
  }

  Future<void> _adopt(dynamic recipe) async {
    try {
      await ApiClient.saveRecipe({
        'title': recipe['title'] ?? '',
        'description': recipe['description'] ?? '',
        'ingredients': recipe['ingredients'] is List ? recipe['ingredients'] : [],
        'steps': recipe['steps'] is List ? recipe['steps'] : [],
        'totalTime': recipe['totalTime'] ?? recipe['cookTime'] ?? 30,
        'difficulty': recipe['difficulty'] ?? '中等',
        'calories': recipe['calories'],
        'tags': recipe['tags'] ?? [],
      });
      setState(() => _recipes.remove(recipe));
      _showMsg('已保存到我的菜谱');
    } catch (e) {
      _showMsg('保存失败: $e'.replaceAll('Exception: ', ''));
    }
  }

  void _showMsg(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext ctx) {
    final theme = Theme.of(ctx);
    return Scaffold(
      appBar: AppBar(title: const Text('AI 做饭'), centerTitle: false),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 选择食材
                Text('选择食材 (${_selected.length}/${_ingredients.length})',
                    style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => setState(() => _selected = _ingredients.map((i) => '${i['id']}').toSet()),
                      child: const Text('全选'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _selected = {}),
                      child: const Text('清空'),
                    ),
                  ],
                ),
                if (_ingredients.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('还没有食物，请先去食物管理添加')),
                  )
                else
                  ..._ingredients.map((i) => CheckboxListTile(
                        title: Text('${i['name']} (${i['quantity']}${i['unit']})'),
                        subtitle: Text(_formatExpiry(i['expiryDate'])),
                        value: _selected.contains('${i['id']}'),
                        onChanged: (v) => setState(() => v!
                            ? _selected.add('${i['id']}')
                            : _selected.remove('${i['id']}')),
                        dense: true,
                      )),

                const SizedBox(height: 16),

                // 生成按钮
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _generating ? null : _generate,
                    icon: _generating
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(_generating ? 'AI 正在生成菜谱...' : '用这 ${_selected.length} 种食材做饭'),
                  ),
                ),

                // 生成结果
                if (_recipes.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  if (_usedIngredientNames.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('使用食材：${_usedIngredientNames.join('、')}',
                          style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
                    ),
                  ..._recipes.map((r) => _RecipeCard(
                        recipe: r,
                        onAdopt: () => _adopt(r),
                      )),
                ],

                if (_recipes.isEmpty && !_generating && !_loading)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.ramen_dining, size: 64, color: Colors.grey),
                          SizedBox(height: 12),
                          Text('选择食材后点击按钮生成菜谱', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  String _formatExpiry(dynamic raw) {
    if (raw == null) return '';
    try {
      final d = DateTime.parse(raw.toString()).difference(DateTime.now()).inDays;
      if (d < 0) return '已过期 ${-d}天';
      if (d == 0) return '今天过期';
      return '${d}天后过期';
    } catch (_) {
      return '';
    }
  }
}

class _RecipeCard extends StatefulWidget {
  final dynamic recipe;
  final VoidCallback onAdopt;

  const _RecipeCard({
    required this.recipe,
    required this.onAdopt,
  });

  @override
  State<_RecipeCard> createState() => _RecipeCardState();
}

class _RecipeCardState extends State<_RecipeCard> {
  bool _expanded = false;

  String _get(dynamic v) => v?.toString() ?? '';

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final theme = Theme.of(context);
    final title = _get(r['title']);
    final desc = _get(r['description']);
    final totalTime = r['totalTime'] ?? r['cookTime'] ?? 0;
    final calories = r['calories'];
    final difficulty = _get(r['difficulty']);
    final tags = r['tags'] is List ? List<String>.from(r['tags']) : <String>[];
    final steps = r['steps'] is List ? List.from(r['steps']) : <dynamic>[];
    final ingredients = r['ingredients'] is List ? List.from(r['ingredients']) : <dynamic>[];
    final disclaimer = _get(r['disclaimer']);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题行
            Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(desc, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
            ],

            // 标签行
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (totalTime > 0)
                  _tag('${totalTime}分钟', Icons.timer_outlined, theme),
                if (calories != null)
                  _tag('${calories}千卡', Icons.local_fire_department_outlined, theme),
                if (difficulty.isNotEmpty)
                  _tag(difficulty, Icons.signal_cellular_alt, theme),
                ...tags.map((t) => _tag(t, Icons.label_outline, theme)),
              ],
            ),

            // 食材
            if (ingredients.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('食材：', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
              Text(
                ingredients.map((i) => '${i['name']}${i['amount'] ?? ''}${i['unit'] ?? ''}').join('、'),
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13),
              ),
            ],

            // 展开步骤
            if (steps.isNotEmpty) ...[
              const SizedBox(height: 8),
              InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Row(
                  children: [
                    Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    Text(
                      '烹饪步骤 (${steps.length}步)',
                      style: TextStyle(color: theme.colorScheme.primary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (_expanded)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    children: List.generate(steps.length, (idx) {
                      final step = steps[idx];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Text('${idx + 1}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                step is String ? step : (step['description']?.toString() ?? '$step'),
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
            ],

            // 免责声明
            if (disclaimer.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('⚠️ $disclaimer', style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
            ],

            const SizedBox(height: 12),

            // 操作按钮
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: widget.onAdopt,
                  icon: const Icon(Icons.bookmark_add, size: 18),
                  label: const Text('采用'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tag(String text, IconData icon, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: theme.colorScheme.onSecondaryContainer),
          const SizedBox(width: 3),
          Text(text, style: TextStyle(fontSize: 11, color: theme.colorScheme.onSecondaryContainer)),
        ],
      ),
    );
  }
}
