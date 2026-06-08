import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'pages/auth.dart';
import 'pages/home.dart';
import 'pages/settings_page.dart';
import 'pages/food.dart';
import 'pages/medicine.dart';
import 'pages/other.dart';
import 'services/api.dart';
import 'services/app_state.dart';
import 'services/expiry_service.dart';

void main() => runApp(const SmartStewardApp());

class SmartStewardApp extends StatefulWidget {
  const SmartStewardApp({super.key});
  @override
  State<SmartStewardApp> createState() => _SmartStewardAppState();
}

class _SmartStewardAppState extends State<SmartStewardApp> {
  bool _loggedIn = false;
  bool _checking = true;
  Color _seedColor = const Color(0xFFF97316);

  @override
  void initState() {
    super.initState();
    _loadThemeColor();
    _tryAutoLogin();
  }

  Future<void> _tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final name = prefs.getString('userName');
    if (token != null && token.isNotEmpty) {
      ApiClient.setToken(token);
      ApiClient.setUserName(name ?? '');
      // 快速验证 token 是否有效
      try {
        await ApiClient.getIngredients(type: 'food');
        if (mounted) setState(() { _loggedIn = true; _checking = false; });
        return;
      } catch (_) {}
    }
    if (mounted) setState(() => _checking = false);
  }

  Future<void> _loadThemeColor() async {
    final prefs = await SharedPreferences.getInstance();
    final c = prefs.getInt('seedColor');
    if (c != null && mounted) {
      setState(() => _seedColor = Color(c));
    }
  }

  void _onLoginSuccess() => setState(() => _loggedIn = true);

  void _onLogout() {
    ApiClient.setToken('');
    ApiClient.setUserName('');
    SharedPreferences.getInstance().then((p) {
      p.remove('token');
      p.remove('userName');
    });
    setState(() => _loggedIn = false);
  }

  void _onThemeChange(Color c) {
    SharedPreferences.getInstance().then((p) => p.setInt('seedColor', c.value));
    setState(() => _seedColor = c);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '智能管家',
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh'),
      supportedLocales: const [Locale('zh')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorSchemeSeed: _seedColor,
        useMaterial3: true,
        brightness: Brightness.light,
        fontFamilyFallback: const ['Microsoft YaHei', 'SimHei', 'Noto Sans SC'],
      ),
      home: _checking
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _loggedIn
              ? MainShell(
              onLogout: _onLogout,
              themeSeed: _seedColor,
              onThemeChange: _onThemeChange,
            )
          : AuthPage(onLoginSuccess: _onLoginSuccess),
    );
  }
}

class MainShell extends StatefulWidget {
  final VoidCallback onLogout;
  final Color themeSeed;
  final void Function(Color) onThemeChange;

  const MainShell({
    super.key,
    required this.onLogout,
    required this.themeSeed,
    required this.onThemeChange,
  });

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ExpiryService.checkOnStartup(context);
    });
  }

  void switchTo(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomePage(onCategoryTap: (i) => switchTo(i)),
          const FoodPage(),
          const MedicinePage(),
          const OtherPage(),
          SettingsPage(
            onLogout: widget.onLogout,
            onThemeChange: widget.onThemeChange,
            currentSeed: widget.themeSeed,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: '首页'),
          NavigationDestination(icon: Icon(Icons.restaurant_rounded), label: '食物'),
          NavigationDestination(icon: Icon(Icons.medication_rounded), label: '药品'),
          NavigationDestination(icon: Icon(Icons.inventory_2_rounded), label: '日用品'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: '我的'),
        ],
      ),
    );
  }
}
