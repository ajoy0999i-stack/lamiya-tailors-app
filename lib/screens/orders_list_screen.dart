import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../core/bn_format.dart';
import '../core/theme.dart';
import '../data/database_helper.dart';
import '../models/order_model.dart';
import '../services/receipt_share_service.dart';
import '../services/voice_service.dart';
import '../widgets/order_card.dart';
import 'receipt_screen.dart';

class OrdersListScreen extends StatefulWidget {
  final String initialFilter;
  final int refreshToken;

  const OrdersListScreen({
    super.key,
    this.initialFilter = 'all',
    this.refreshToken = 0,
  });

  @override
  State<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends State<OrdersListScreen> {
  final _searchCtrl = TextEditingController();
  late String _activeFilter;
  List<OrderRecord> _orders = [];
  bool _loading = true;
  bool _listening = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _activeFilter = widget.initialFilter;
    _fetchOrders();
  }

  @override
  void didUpdateWidget(covariant OrdersListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _fetchOrders();
    }
    if (oldWidget.initialFilter != widget.initialFilter) {
      _activeFilter = widget.initialFilter;
      _fetchOrders();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchOrders() async {
    final list = await DatabaseHelper.instance.searchOrders(
      query: _searchCtrl.text,
      filter: _activeFilter,
    );
    if (!mounted) return;
    setState(() {
      _orders = list;
      _loading = false;
    });
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), _fetchOrders);
  }

  Future<void> _toggleVoiceSearch() async {
    if (_listening) {
      await VoiceService.instance.stopListening();
      setState(() => _listening = false);
      return;
    }
    setState(() => _listening = true);
    await VoiceService.instance.startListening(
      onResult: (words, isFinal) {
        if (!mounted) return;
        _searchCtrl.text = words;
        _fetchOrders();
        if (isFinal) setState(() => _listening = false);
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _listening = false);
        }
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() => _listening = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const filters = [
      ('all', 'সব চালান'),
      ('today_delivery', 'আজ ডেলিভারি'),
      ('pending', 'চলমান'),
      ('ready', 'রেডি'),
      ('due', 'বকেয়া আছে'),
      ('delivered', 'ডেলিভারি'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('চালান তালিকা (${BnFormat.toBanglaDigits(_orders.length)})'),
      ),
      body: Column(
        children: [
          // Search box with instant lookup + voice button
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'ফোন নম্বর, নাম বা চালান নং খুঁজুন...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 26, color: AppColors.primary),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                _fetchOrders();
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: _listening ? AppColors.danger : const Color(0xFFFDE68A),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: _toggleVoiceSearch,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 54,
                      height: 54,
                      alignment: Alignment.center,
                      child: Icon(
                        _listening ? Icons.stop_rounded : Icons.mic_rounded,
                        color: _listening ? Colors.white : AppColors.textPrimary,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Filter chips row
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              itemCount: filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final f = filters[i];
                final active = _activeFilter == f.$1;
                return ChoiceChip(
                  label: Text(
                    f.$2,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  showCheckmark: false,
                  selected: active,
                  selectedColor: AppColors.primary,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: active ? AppColors.primary : AppColors.borderStrong,
                  ),
                  onSelected: (_) {
                    setState(() => _activeFilter = f.$1);
                    _fetchOrders();
                  },
                );
              },
            ),
          ),

          // Orders list
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _orders.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.receipt_long_outlined,
                                size: 70,
                                color: AppColors.borderStrong,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _searchCtrl.text.trim().isNotEmpty
                                    ? 'এই নামে বা নম্বরে কোনো চালান পাওয়া যায়নি'
                                    : 'কোনো চালান সংরক্ষিত নেই',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'নতুন চালান তৈরি করলে এখানে তাৎক্ষণিক খুঁজতে পারবেন।',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 15, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchOrders,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                          itemCount: _orders.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (ctx, i) {
                            final order = _orders[i];
                            return OrderCard(
                              order: order,
                              onCall: () => ReceiptShareService.callPhone(order.customerPhone),
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ReceiptScreen(order: order),
                                  ),
                                );
                                _fetchOrders();
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
