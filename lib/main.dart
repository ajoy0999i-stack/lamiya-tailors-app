import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/new_order_screen.dart';
import 'screens/orders_list_screen.dart';
import 'screens/shop_info_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.primary,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const LamiyaTailorsApp());
}

class LamiyaTailorsApp extends StatelessWidget {
  const LamiyaTailorsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: ShopInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: const MainNavigationShell(),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;
  int _refreshToken = 0;
  String _ordersFilter = 'all';

  void _triggerRefresh() {
    setState(() => _refreshToken++);
  }

  void _openOrdersWithFilter(String filter) {
    setState(() {
      _ordersFilter = filter;
      _currentIndex = 1;
      _refreshToken++;
    });
  }

  Future<void> _openNewOrderModal() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NewOrderScreen(),
      ),
    );
    _triggerRefresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            refreshToken: _refreshToken,
            onOpenNewOrder: _triggerRefresh,
            onOpenOrdersList: _openOrdersWithFilter,
            onOpenShopInfo: () => setState(() {
              _currentIndex = 2;
              _refreshToken++;
            }),
          ),
          OrdersListScreen(
            initialFilter: _ordersFilter,
            refreshToken: _refreshToken,
          ),
          ShopInfoScreen(refreshToken: _refreshToken),
        ],
      ),
      floatingActionButton: _currentIndex == 1
          ? FloatingActionButton.extended(
              onPressed: _openNewOrderModal,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded, size: 28),
              label: const Text(
                'নতুন চালান',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          setState(() {
            _currentIndex = idx;
            _refreshToken++;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'হোম',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'চালান তালিকা',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'হিসাব ও তথ্য',
          ),
        ],
      ),
    );
  }
}
