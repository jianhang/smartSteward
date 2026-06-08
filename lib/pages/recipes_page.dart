import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api.dart';

class RecipesPage extends StatefulWidget {
  const RecipesPage({super.key});

  @override
  State<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends State<RecipesPage> {
  List<dynamic> _recipes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await ApiClient.getRecipes();
      setState(() {
        _recipes = d;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _delete(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确定删除？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ApiClient.deleteRecipe(id);
      _load();
    }
  }

  String _get(dynamic v) => v?.toString() ?? '';

  @override
  Widget build(BuildContext ctx) {
    final theme = Theme.of(ctx);
    return Scaffold(
      appBar: AppBar(title: const Text('我的菜谱'), centerTitle: false),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _recipes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.menu_book, size: 64, color: theme.colorScheme.outlineVariant),
                      const SizedBox(height: 12),
                      Text('还没有保存的菜谱', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 16)),
                      const SizedBox(height: 8),
                      Text('去 AI 做饭生成并采用喜欢的菜谱吧', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _recipes.length,
                    itemBuilder: (_, idx) {
                      final r = _recipes[idx];
                      return _SavedRecipeCard(
                        recipe: r,
                        onDelete: () => _delete(r['id']),
                      );
                    },
                  ),
                ),
    );
  }
}

class _SavedRecipeCard extends StatefulWidget {
  final dynamic recipe;
  final VoidCallback onDelete;

  const _SavedRecipeCard({required this.recipe, required this.onDelete});

  @override
  State<_SavedRecipeCard> createState() => _SavedRecipeCardState();
}

class _SavedRecipeCardState extends State<_SavedRecipeCard> {
  bool _expanded = false;

  String _get(dynamic v) => v?.toString() ?? '';

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final theme = Theme.of(context);

    // ingredients/steps/tags 后端存的是 JSON 字符串，可能已解析也可能未解析
    List ingredients = [];
    try {
      final raw = r['ingredients'];
      if (raw is String) {
        ingredients = List.from(_parseJson(raw.toString()));
      } else if (raw is List) {
        ingredients = raw;
      }
    } catch (_) {}

    List steps = [];
    try {
      final raw = r['steps'];
      if (raw is String) {
        steps = List.from(_parseJson(raw.toString()));
      } else if (raw is List) {
        steps = raw;
      }
    } catch (_) {}

    final title = _get(r['title']);
    final desc = _get(r['description']);
    final totalTime = r['totalTime'] ?? 0;
    final difficulty = _get(r['difficulty']);
    final calories = r['calories'];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题行 + 删除
            Row(
              children: [
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                  onPressed: widget.onDelete,
                  tooltip: '删除',
                ),
              ],
            ),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(desc, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
            ],

            // 标签
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 4, children: [
              if (totalTime > 0) _tag('${totalTime}分钟', theme),
              if (calories != null) _tag('${calories}千卡', theme),
              if (difficulty.isNotEmpty) _tag(difficulty, theme),
            ]),

            // 食材
            if (ingredients.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('食材：', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
              Text(
                ingredients.map((i) => '${i['name'] ?? ''}${i['amount'] ?? ''}${i['unit'] ?? ''}').join('、'),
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
                    Icon(_expanded ? Icons.expand_less : Icons.expand_more, size: 20, color: theme.colorScheme.primary),
                    Text('烹饪步骤 (${steps.length}步)', style: TextStyle(color: theme.colorScheme.primary, fontSize: 13)),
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
                                step is String ? step : step['description']?.toString() ?? '$step',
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
          ],
        ),
      ),
    );
  }

  dynamic _parseJson(String s) {
    try {
      final decoded = jsonDecode(s);
      return decoded is List ? decoded : [];
    } catch (_) {
      return [];
    }
  }

  Widget _tag(String text, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, color: theme.colorScheme.onSecondaryContainer)),
    );
  }
}
