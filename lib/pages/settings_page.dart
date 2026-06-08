import 'package:flutter/material.dart';
import '../services/api.dart';
import '../services/app_state.dart';
import '../services/expiry_service.dart';
import 'activity_page.dart';

class SettingsPage extends StatefulWidget {
  final VoidCallback onLogout;
  final void Function(Color) onThemeChange;
  final Color currentSeed;

  const SettingsPage({
    super.key,
    required this.onLogout,
    required this.onThemeChange,
    required this.currentSeed,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _nameCtrl = TextEditingController();
  final _apiKeyCtrl = TextEditingController();
  bool _saving = false;
  bool _savingKey = false;
  String _nickname = ApiClient.userName;
  int _expiryDays = 3;

  @override
  void initState() {
    super.initState();
    _loadExpiryDays();
  }

  Future<void> _loadExpiryDays() async {
    final d = await ExpiryService.getDays();
    if (mounted) setState(() => _expiryDays = d);
  }

  final _themeColors = [
    const Color(0xFFF97316),
    const Color(0xFF3B82F6),
    const Color(0xFF10B981),
    const Color(0xFF8B5CF6),
    const Color(0xFFEF4444),
    const Color(0xFFF59E0B),
    const Color(0xFFEC4899),
    const Color(0xFF6366F1),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveNickname() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _showMsg('昵称不能为空');
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiClient.put('/api/user/profile', {'name': name});
      ApiClient.setUserName(name);
      setState(() => _nickname = name);
      _showMsg('昵称已更新');
    } catch (e) {
      _showMsg('保存失败: $e');
    }
    setState(() => _saving = false);
  }

  Future<void> _saveApiKey() async {
    final key = _apiKeyCtrl.text.trim();
    setState(() => _savingKey = true);
    try {
      await ApiClient.setApiKey(key);
      _showMsg(key.isEmpty ? '已清空，将使用共享 Key' : '已保存');
    } catch (e) {
      _showMsg('保存失败: $e');
    }
    setState(() => _savingKey = false);
  }

  void _showMsg(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 头像昵称区
          Center(
            child: Column(
              children: [
                NameAvatar(name: _nickname, size: 72),
                const SizedBox(height: 12),
                Text(
                  _nickname.isNotEmpty ? _nickname : '未设置昵称',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '智能管家用户',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 昵称编辑
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('修改昵称', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            hintText: '输入新昵称',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        height: 40,
                        child: FilledButton(
                          onPressed: _saving ? null : _saveNickname,
                          child: _saving
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('保存'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 自定义 API Key
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('自定义 AI Key', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('填你自己的 DeepSeek API Key，不占用共享额度', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _apiKeyCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(
                            hintText: 'sk-...',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        height: 40,
                        child: FilledButton(
                          onPressed: _savingKey ? null : _saveApiKey,
                          child: _savingKey
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('保存'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 主题色彩
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('主题色彩', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _themeColors.map((c) {
                      final isSelected = widget.currentSeed.value == c.value;
                      return GestureDetector(
                        onTap: () => widget.onThemeChange(c),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(color: theme.colorScheme.onSurface, width: 3)
                                : Border.all(color: Colors.grey.shade300),
                            boxShadow: isSelected
                                ? [BoxShadow(color: c.withOpacity(0.4), blurRadius: 8, spreadRadius: 1)]
                                : null,
                          ),
                          child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 过期提醒天数
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('过期提醒天数', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text('$_expiryDays 天', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('距离过期多少天内显示提醒', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
                  Slider(
                    value: _expiryDays.toDouble(),
                    min: 3,
                    max: 30,
                    divisions: 27,
                    label: '$_expiryDays 天',
                    onChanged: (v) => setState(() => _expiryDays = v.round()),
                    onChangeEnd: (v) {
                      ExpiryService.setDays(v.round());
                      inventoryNotifier.notify();
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text('3 天', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      Text('30 天', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 操作日志
          Card(
            child: ListTile(
              leading: const Icon(Icons.history),
              title: const Text('操作日志'),
              subtitle: const Text('查看物品的添加、修改、删除记录'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityPage()));
              },
            ),
          ),

          const SizedBox(height: 16),

          // 关于
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('智能管家'),
                  subtitle: const Text('AI 物品管理与安全助手'),
                ),
                ListTile(
                  leading: const Icon(Icons.tag),
                  title: const Text('版本'),
                  subtitle: const Text('1.0.0'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.description_outlined, color: theme.colorScheme.onSurfaceVariant),
                  title: Text('管理食物、药品、日用品', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
                  subtitle: Text('记录保质期 · AI 分析冲突 · 到期提醒', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // 退出登录
          OutlinedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('确定退出？'),
                  content: const Text('退出后需要重新登录'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        widget.onLogout();
                      },
                      child: const Text('退出', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text('退出登录'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
        ],
      ),
    );
  }
}
