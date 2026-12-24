import 'package:material_ui/material_ui.dart';
import '../core/bn_format.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../data/database_helper.dart';
import '../models/order_model.dart';
import '../services/receipt_share_service.dart';
import '../widgets/big_action_button.dart';
import '../widgets/order_card.dart';
import 'measurement_screen.dart';
import 'new_order_screen.dart';
import 'receipt_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenNewOrder;
  final void Function(String filter) onOpenOrdersList;
  final VoidCallback onOpenShopInfo;
  final int refreshToken;

  const HomeScreen({
    super.key,
    required this.onOpenNewOrder,
    required this.onOpenOrdersList,
    required this.onOpenShopInfo,
    required this.refreshToken,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ShopStats _stats = const ShopStats();
  List<OrderRecord> _recentOrders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _loadDashboard();
    }
  }

  Future<void> _loadDashboard() async {
    final stats = await DatabaseHelper.instance.getStats();
    final recent = await DatabaseHelper.instance.getRecentOrders(limit: 5);
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _recentOrders = recent;
      _loading = false;
    });
  }

  Future<void> _startNewOrder() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NewOrderScreen(),
      ),
    );
    _loadDashboard();
    widget.onOpenNewOrder();
  }

  Future<void> _openQuickMeasurement() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MeasurementScreen(
          items: [],
          standaloneMode: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: CustomScrollView(
          slivers: [
            // Branded Shop Header
            SliverToBoxAdapter(
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.of(context).padding.top + 16,
                  16,
                  20,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/images/shop_logo.png',
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 60,
                              height: 60,
                              color: AppColors.primaryDark,
                              child: const Icon(Icons.content_cut_rounded, color: Colors.white, size: 32),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                ShopInfo.name,
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                ShopInfo.address,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFFD1FAE5),
                                ),
                              ),
                              const Text(
                                'ফোন: ${ShopInfo.phoneDisplay}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFFDE68A),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'দোকানের তথ্য',
                          onPressed: widget.onOpenShopInfo,
                          icon: const Icon(Icons.storefront_rounded, color: Colors.white, size: 28),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Date + offline indicator badge
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.today_rounded, size: 16, color: Color(0xFFFDE68A)),
                              const SizedBox(width: 5),
                              Text(
                                '${BnFormat.formatWeekday(now)}, ${BnFormat.formatDateBangla(now)}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF064E3B),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFF34D399)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.offline_pin_rounded, size: 16, color: Color(0xFF6EE7B7)),
                              SizedBox(width: 4),
                              Text(
                                'অফলাইন চালু',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFD1FAE5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Giant CTA + KPI Stats + Quick Actions
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Giant Primary Action Button
                  BigActionButton(
                    label: 'নতুন চালান তৈরি করুন',
                    subtitle: 'ট্যাপ করে সেলাই বা কাপড় নির্বাচন করুন ও মাপ নিন',
                    icon: Icons.add_circle_rounded,
                    backgroundColor: AppColors.primary,
                    height: 76,
                    fontSize: 22,
                    onPressed: _startNewOrder,
                  ),
                  const SizedBox(height: 16),

                  // 2x2 High-Contrast KPI Cards
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'আজকের অর্ডার',
                          value: BnFormat.toBanglaDigits(_stats.todayOrders),
                          subValue: BnFormat.formatTaka(_stats.todaySales),
                          icon: Icons.shopping_bag_rounded,
                          color: AppColors.primary,
                          bgColor: AppColors.primaryLight,
                          onTap: () => widget.onOpenOrdersList('all'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          label: 'আজকের ডেলিভারি',
                          value: BnFormat.toBanglaDigits(_stats.todayDeliveries),
                          subValue: 'বাকি মোট: ${BnFormat.toBanglaDigits(_stats.pendingDeliveries)}',
                          icon: Icons.event_available_rounded,
                          color: AppColors.retail,
                          bgColor: AppColors.retailLight,
                          onTap: () => widget.onOpenOrdersList('today_delivery'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'মোট বকেয়া (Due)',
                          value: BnFormat.formatTaka(_stats.totalDue),
                          subValue: 'ট্যাপ করে তালিকা দেখুন',
                          icon: Icons.pending_actions_rounded,
                          color: AppColors.danger,
                          bgColor: AppColors.dangerLight,
                          onTap: () => widget.onOpenOrdersList('due'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          label: 'মোট আদায়',
                          value: BnFormat.formatTaka(_stats.totalCollected),
                          subValue: 'মোট অর্ডার: ${BnFormat.toBanglaDigits(_stats.totalOrders)}',
                          icon: Icons.account_balance_wallet_rounded,
                          color: AppColors.statusDelivered,
                          bgColor: AppColors.statusDeliveredBg,
                          onTap: widget.onOpenShopInfo,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Quick Shortcut Grid
                  Row(
                    children: [
                      Expanded(
                        child: _ShortcutTile(
                          label: 'চালান খুঁজুন',
                          icon: Icons.search_rounded,
                          color: AppColors.primary,
                          onTap: () => widget.onOpenOrdersList('all'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ShortcutTile(
                          label: 'বকেয়া তালিকা',
                          icon: Icons.payments_rounded,
                          color: AppColors.danger,
                          onTap: () => widget.onOpenOrdersList('due'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ShortcutTile(
                          label: 'মাপ খাতা',
                          icon: Icons.straighten_rounded,
                          color: AppColors.gold,
                          onTap: _openQuickMeasurement,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Recent Orders Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'সাম্প্রতিক চালান',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: () => widget.onOpenOrdersList('all'),
                        child: const Text(
                          'সব দেখুন →',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  if (_loading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_recentOrders.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          children: [
                            const Icon(Icons.receipt_long_rounded, size: 52, color: AppColors.primary),
                            const SizedBox(height: 8),
                            const Text(
                              'এখনো কোনো চালান নেই',
                              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'উপরের "নতুন চালান তৈরি করুন" বাটনে ট্যাপ করে প্রথম অর্ডার নিন।',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._recentOrders.map(
                      (order) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: OrderCard(
                          order: order,
                          onCall: () => ReceiptShareService.callPhone(order.customerPhone),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ReceiptScreen(order: order),
                              ),
                            );
                            _loadDashboard();
                          },
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String subValue;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.subValue,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.35), width: 1.6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: color,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subValue,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
