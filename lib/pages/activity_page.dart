import 'package:flutter/material.dart';
import '../services/api.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  List<dynamic> _logs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final l = await ApiClient.getActivity();
      if (mounted) setState(() { _logs = l; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  IconData _icon(String action) {
    switch (action) {
      case 'create': return Icons.add_circle_outline;
      case 'update': return Icons.edit_outlined;
      case 'delete': return Icons.delete_outline;
      default: return Icons.circle;
    }
  }

  Color _color(String action) {
    switch (action) {
      case 'create': return Colors.green;
      case 'update': return Colors.blue;
      case 'delete': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _label(String action) {
    switch (action) {
      case 'create': return '添加了';
      case 'update': return '修改了';
      case 'delete': return '删除了';
      default: return action;
    }
  }

  String _formatTime(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      final now = DateTime.now();
      if (d.day == now.day && d.month == now.month && d.year == now.year) {
        return '今天 ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
      }
      return '${d.month}/${d.day} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext ctx) {
    final theme = Theme.of(ctx);
    return Scaffold(
      appBar: AppBar(title: const Text('操作日志'), centerTitle: false),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _logs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.history, size: 64, color: theme.colorScheme.outlineVariant),
                      const SizedBox(height: 12),
                      Text('暂无操作记录', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _logs.length,
                    itemBuilder: (_, idx) {
                      final log = _logs[idx];
                      final action = log['action'] ?? '';
                      return ListTile(
                        leading: CircleAvatar(
                          radius: 18,
                          backgroundColor: _color(action).withOpacity(0.1),
                          child: Icon(_icon(action), size: 18, color: _color(action)),
                        ),
                        title: RichText(
                          text: TextSpan(
                            style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 14),
                            children: [
                              TextSpan(text: '${log['userName'] ?? ''} ', style: const TextStyle(fontWeight: FontWeight.w600)),
                              TextSpan(text: _label(action)),
                              TextSpan(text: '「${log['targetName'] ?? ''}」', style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        subtitle: Text(_formatTime(log['createdAt'] ?? ''), style: const TextStyle(fontSize: 12)),
                        dense: true,
                      );
                    },
                  ),
                ),
    );
  }
}
