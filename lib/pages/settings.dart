import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: ListTile(leading: const Icon(Icons.info_outline), title: const Text('智能管家'), subtitle: const Text('v1.0 · AI 物品安全助手'))),
        Card(child: ListTile(leading: const Icon(Icons.checklist_outlined), title: const Text('功能介绍'), subtitle: const Text('管理食物、药品、日用品库存\n跟踪保质期 · AI 分析冲突'))),
      ]),
    );
  }
}
