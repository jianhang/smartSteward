import 'package:flutter/material.dart';

/// 全局库存变更通知 —— 食物/药品/日用品页面增删改后 +1，首页监听刷新
class InventoryNotifier extends ValueNotifier<int> {
  InventoryNotifier() : super(0);

  void notify() {
    value++;
  }
}

final inventoryNotifier = InventoryNotifier();

/// 昵称头像组件
class NameAvatar extends StatelessWidget {
  final String name;
  final double size;
  const NameAvatar({super.key, required this.name, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final char = name.isNotEmpty ? name.characters.last : '?';
    final theme = Theme.of(context);
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: theme.colorScheme.primaryContainer,
      child: Text(
        char,
        style: TextStyle(
          fontSize: size * 0.45,
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
