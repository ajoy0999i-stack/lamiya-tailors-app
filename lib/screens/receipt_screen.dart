import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../core/bn_format.dart';
import '../core/theme.dart';
import '../data/database_helper.dart';
import '../models/order_model.dart';
import '../services/receipt_share_service.dart';
import '../widgets/big_action_button.dart';
import '../widgets/challan_receipt_card.dart';
import '../widgets/payment_update_dialog.dart';
import 'new_order_screen.dart';

class ReceiptScreen extends StatefulWidget {
  final OrderRecord order;
  final bool isJustCreated;

  const ReceiptScreen({
    super.key,
    required this.order,
    this.isJustCreated = false,
  });

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  final GlobalKey _receiptKey = GlobalKey();
  late OrderRecord _order;
  bool _showMeasurements = true;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
  }

  Future<void> _shareImageToWhatsApp() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final ok = await ReceiptShareService.shareReceiptImage(
        boundaryKey: _receiptKey,
        order: _order,
      );
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('রশিদের ছবি তৈরি করা যায়নি। আবার চেষ্টা করুন।'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _openWhatsAppDirect() async {
    final ok = await ReceiptShareService.openWhatsAppChat(_order);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('হোয়াটসঅ্যাপ খোলা যায়নি। ছবি শেয়ার বাটন ব্যবহার করুন।'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _updateStatus(OrderStatus status) async {
    if (_order.id == null) return;
    HapticFeedback.selectionClick();
    await DatabaseHelper.instance.updateOrderStatus(_order.id!, status);
    if (!mounted) return;
    setState(() => _order = _order.copyWith(status: status));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('অবস্থা পরিবর্তন হয়েছে: ${status.label}'),
        backgroundColor: status.color,
      ),
    );
  }

  Future<void> _collectPayment() async {
    if (_order.id == null) return;
    final newAdv = await showPaymentUpdateDialog(context, _order);
    if (newAdv == null) return;
    final updated = await DatabaseHelper.instance.updatePayment(_order, newAdv);
    if (!mounted) return;
    setState(() => _order = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated.isPaid
              ? 'সম্পূর্ণ বিল পরিশোধিত হয়েছে! ✅'
              : 'জমা আপডেট হয়েছে। বকেয়া: ${BnFormat.formatTaka(updated.dueAmount)}',
        ),
        backgroundColor: AppColors.statusDelivered,
      ),
    );
  }

  Future<void> _confirmDelete() async {
    if (_order.id == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('চালান মুছে ফেলবেন?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text(
          'চালান নং ${BnFormat.formatChallanNo(_order.challanNo)} (${_order.customerName}) স্থায়ীভাবে মুছে যাবে।',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('না', style: TextStyle(fontSize: 17)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(110, 46),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('হ্যাঁ, মুছুন', style: TextStyle(fontSize: 17)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await DatabaseHelper.instance.deleteOrder(_order.id!);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  void _repeatOrderWithSameMeasurements() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NewOrderScreen(
          initialCustomerName: _order.customerName,
          initialCustomerPhone: _order.customerPhone,
          initialMeasurements: _order.measurements,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('চালান নং ${BnFormat.formatChallanNo(_order.challanNo)}'),
        actions: [
          if (_order.customerPhone.isNotEmpty)
            IconButton(
              tooltip: 'কল করুন',
              onPressed: () => ReceiptShareService.callPhone(_order.customerPhone),
              icon: const Icon(Icons.call_rounded),
            ),
          IconButton(
            tooltip: 'মুছে ফেলুন',
            onPressed: _confirmDelete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          if (widget.isJustCreated)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.statusDeliveredBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.statusDelivered, width: 1.5),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: AppColors.statusDelivered, size: 26),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'চালান সফলভাবে সেভ হয়েছে! এখন হোয়াটসঅ্যাপে ছবি পাঠাতে পারেন।',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.statusDelivered,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Primary WhatsApp Share button right on top for zero scrolling
          BigActionButton(
            label: _sharing ? 'ছবি তৈরি হচ্ছে...' : 'হোয়াটসঅ্যাপে রশিদের ছবি পাঠান',
            subtitle: 'ছবি শেয়ার করে WhatsApp বা অন্যান্য অ্যাপে পাঠান',
            icon: Icons.share_rounded,
            backgroundColor: AppColors.whatsapp,
            height: 64,
            onPressed: _sharing ? null : _shareImageToWhatsApp,
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openWhatsAppDirect,
                  icon: const Icon(Icons.chat_rounded, color: AppColors.whatsapp),
                  label: const Text(
                    'সরাসরি WhatsApp',
                    style: TextStyle(color: AppColors.whatsapp),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    side: const BorderSide(color: AppColors.whatsapp, width: 1.8),
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              if (_order.hasMeasurements) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _showMeasurements = !_showMeasurements),
                    icon: Icon(
                      _showMeasurements ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                    ),
                    label: Text(_showMeasurements ? 'মাপ দেখানো হচ্ছে' : 'মাপ লুকানো'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),

          // Printable Digital Challan Receipt wrapped in RepaintBoundary
          RepaintBoundary(
            key: _receiptKey,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(6),
              child: ChallanReceiptCard(
                order: _order,
                showMeasurements: _showMeasurements,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Order status switcher
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'অর্ডারের অবস্থা পরিবর্তন করুন',
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: OrderStatus.values.map((st) {
                      final active = _order.status == st;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Material(
                            color: active ? st.color : st.bgColor,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () => _updateStatus(st),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 50,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: st.color,
                                    width: active ? 2.5 : 1.2,
                                  ),
                                ),
                                child: Text(
                                  st.label,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: active ? Colors.white : st.color,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Due payment collection button
          if (!_order.isPaid)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BigActionButton(
                label: 'বাকি টাকা জমা নিন (${BnFormat.formatTaka(_order.dueAmount)})',
                icon: Icons.payments_rounded,
                backgroundColor: AppColors.gold,
                height: 58,
                onPressed: _collectPayment,
              ),
            ),

          // Repeat order button (saves tons of time for regular customers!)
          OutlinedButton.icon(
            onPressed: _repeatOrderWithSameMeasurements,
            icon: const Icon(Icons.repeat_rounded, size: 24),
            label: const Text('একই মাপে নতুন অর্ডার নিন'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              backgroundColor: Colors.white,
            ),
          ),

          const SizedBox(height: 10),
          BigActionButton(
            label: 'হোমে ফিরে যান',
            icon: Icons.home_rounded,
            backgroundColor: AppColors.primaryLight,
            foregroundColor: AppColors.primaryDark,
            borderColor: AppColors.primary,
            height: 54,
            onPressed: () {
              Navigator.popUntil(context, (route) => route.isFirst);
            },
          ),
        ],
      ),
    );
  }
}
