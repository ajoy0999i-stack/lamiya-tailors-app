import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../core/bn_format.dart';
import '../core/theme.dart';
import '../data/database_helper.dart';
import '../models/order_model.dart';
import '../services/voice_service.dart';
import '../widgets/urgent_fee_dialog.dart';
import 'receipt_screen.dart';

class CustomerPaymentScreen extends StatefulWidget {
  final List<OrderItem> items;
  final Map<String, GarmentMeasurement> measurements;
  final String? initialCustomerName;
  final String? initialCustomerPhone;

  const CustomerPaymentScreen({
    super.key,
    required this.items,
    required this.measurements,
    this.initialCustomerName,
    this.initialCustomerPhone,
  });

  @override
  State<CustomerPaymentScreen> createState() => _CustomerPaymentScreenState();
}

class _CustomerPaymentScreenState extends State<CustomerPaymentScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _advanceCtrl = TextEditingController(text: '0');
  final _noteCtrl = TextEditingController();

  late List<OrderItem> _items;
  late Map<String, GarmentMeasurement> _measurements;
  DateTime _orderDate = DateTime.now();
  DateTime _deliveryDate = DateTime.now().add(const Duration(days: 3));

  int _nextChallanPreview = 1001;
  bool _isListening = false;
  String _voiceStatus = '';
  bool _saving = false;
  OrderRecord? _returningCustomerOrder;
  Timer? _phoneLookupTimer;

  @override
  void initState() {
    super.initState();
    _items = List<OrderItem>.from(widget.items);
    _measurements = Map<String, GarmentMeasurement>.from(widget.measurements);
    if (widget.initialCustomerName != null) _nameCtrl.text = widget.initialCustomerName!;
    if (widget.initialCustomerPhone != null) _phoneCtrl.text = widget.initialCustomerPhone!;
    _loadNextChallan();
  }

  @override
  void dispose() {
    _phoneLookupTimer?.cancel();
    VoiceService.instance.stopListening();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _advanceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadNextChallan() async {
    final nextNo = await DatabaseHelper.instance.getNextChallanPreview();
    if (mounted) setState(() => _nextChallanPreview = nextNo);
  }

  double get _totalAmount => _items.fold(0.0, (sum, e) => sum + e.lineTotal);

  double get _advanceAmount {
    final val = double.tryParse(BnFormat.toEnglishDigits(_advanceCtrl.text.trim())) ?? 0;
    return val.clamp(0.0, _totalAmount);
  }

  double get _dueAmount => (_totalAmount - _advanceAmount).clamp(0.0, _totalAmount);

  void _onPhoneChanged(String val) {
    _phoneLookupTimer?.cancel();
    _phoneLookupTimer = Timer(const Duration(milliseconds: 350), () async {
      final norm = BnFormat.normalizePhone(val);
      if (norm.length < 7) {
        if (mounted && _returningCustomerOrder != null) {
          setState(() => _returningCustomerOrder = null);
        }
        return;
      }
      final prev = await DatabaseHelper.instance.findLatestByPhone(norm);
      if (!mounted) return;
      setState(() {
        _returningCustomerOrder = prev;
        if (prev != null && _nameCtrl.text.trim().isEmpty) {
          _nameCtrl.text = prev.customerName;
        }
      });
    });
  }

  Future<void> _toggleVoiceName() async {
    HapticFeedback.mediumImpact();
    if (_isListening) {
      await VoiceService.instance.stopListening();
      setState(() {
        _isListening = false;
        _voiceStatus = '';
      });
      return;
    }

    setState(() {
      _isListening = true;
      _voiceStatus = 'বলুন... কাস্টমারের নাম শুনছি';
    });

    final started = await VoiceService.instance.startListening(
      onResult: (words, isFinal) {
        if (!mounted) return;
        setState(() {
          _nameCtrl.text = words;
          _nameCtrl.selection = TextSelection.fromPosition(
            TextPosition(offset: _nameCtrl.text.length),
          );
          if (isFinal) {
            _isListening = false;
            _voiceStatus = words.isEmpty ? '' : 'নাম লেখা হয়েছে: $words';
          }
        });
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _voiceStatus = msg;
        });
      },
    );

    if (!started && mounted) {
      setState(() => _isListening = false);
    }
  }

  Future<void> _pickDate({required bool isDelivery}) async {
    final initial = isDelivery ? _deliveryDate : _orderDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      helpText: isDelivery ? 'ডেলিভারির তারিখ নির্বাচন' : 'অর্ডারের তারিখ নির্বাচন',
    );
    if (picked == null) return;
    setState(() {
      if (isDelivery) {
        _deliveryDate = picked;
      } else {
        _orderDate = picked;
      }
    });
  }

  Future<void> _manageUrgentFee() async {
    final idx = _items.indexWhere((e) => e.presetId == 'urgent_fee');
    final current = idx != -1 ? _items[idx].unitPrice : null;
    final chosen = await showUrgentFeeDialog(context, currentAmount: current);
    if (chosen == null) return;
    setState(() {
      if (chosen <= 0) {
        if (idx != -1) _items.removeAt(idx);
      } else {
        final item = OrderItem(
          presetId: 'urgent_fee',
          title: 'জরুরি ফি',
          category: 'tailoring',
          unitPrice: chosen,
          quantity: 1,
          unitLabel: 'অর্ডার',
        );
        if (idx != -1) {
          _items[idx] = item;
        } else {
          _items.add(item);
        }
      }
    });
  }

  void _setAdvance(double amount) {
    HapticFeedback.selectionClick();
    final clamped = amount.clamp(0.0, _totalAmount);
    setState(() {
      _advanceCtrl.text = clamped.round().toString();
    });
  }

  Future<void> _saveAndGenerateReceipt() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('কাস্টমারের নাম লিখুন অথবা মাইকে বলুন।'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final draft = OrderRecord(
        challanNo: _nextChallanPreview,
        customerName: name,
        customerPhone: _phoneCtrl.text.trim(),
        normalizedPhone: BnFormat.normalizePhone(_phoneCtrl.text.trim()),
        orderDate: _orderDate,
        deliveryDate: _deliveryDate,
        items: _items,
        measurements: _measurements,
        totalAmount: _totalAmount,
        advanceAmount: _advanceAmount,
        dueAmount: _dueAmount,
        status: OrderStatus.pending,
        note: _noteCtrl.text.trim(),
        createdAt: DateTime.now(),
      );

      final saved = await DatabaseHelper.instance.insertOrder(draft);
      if (!mounted) return;
      HapticFeedback.heavyImpact();

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReceiptScreen(
            order: saved,
            isJustCreated: true,
          ),
        ),
      );
      if (mounted) {
        Navigator.pop(context, saved);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('চালান সেভ করতে সমস্যা হয়েছে। আবার চেষ্টা করুন।'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUrgentFee = _items.any((e) => e.presetId == 'urgent_fee');

    return Scaffold(
      appBar: AppBar(
        title: Text('কাস্টমার ও পেমেন্ট • #${BnFormat.formatChallanNo(_nextChallanPreview)}'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          // Section 1: Customer Name with HUGE Voice Input Button
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'কাস্টমারের নাম',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameCtrl,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'নাম বলুন বা লিখুন',
                            prefixIcon: Icon(Icons.person_rounded, size: 26),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Giant Voice button
                      Material(
                        color: _isListening ? AppColors.danger : AppColors.primary,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: _toggleVoiceName,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 68,
                            height: 60,
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _isListening ? Icons.stop_circle_rounded : Icons.mic_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                                Text(
                                  _isListening ? 'থামুন' : 'বলুন',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    height: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_voiceStatus.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _isListening ? AppColors.dangerLight : AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _isListening ? Icons.graphic_eq_rounded : Icons.info_outline_rounded,
                            size: 18,
                            color: _isListening ? AppColors.danger : AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _voiceStatus,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _isListening ? AppColors.danger : AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'মোবাইল নম্বর (WhatsApp / সার্চের জন্য)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneCtrl,
                    onChanged: _onPhoneChanged,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    decoration: const InputDecoration(
                      hintText: '01XXXXXXXXX',
                      prefixIcon: Icon(Icons.phone_android_rounded, size: 26),
                    ),
                  ),
                  if (_returningCustomerOrder != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.goldBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.goldBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.history_rounded, color: AppColors.gold),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'পুরোনো কাস্টমার: ${_returningCustomerOrder!.customerName} (চালান #${BnFormat.formatChallanNo(_returningCustomerOrder!.challanNo)})',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (_returningCustomerOrder!.hasMeasurements)
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _measurements = Map<String, GarmentMeasurement>.from(
                                    _returningCustomerOrder!.measurements,
                                  );
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('আগের মাপ যুক্ত করা হয়েছে!'),
                                    backgroundColor: AppColors.primary,
                                  ),
                                );
                              },
                              child: const Text(
                                'আগের মাপ নিন',
                                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Section 2: Order Date & Delivery Date quick chips
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _DateTapBox(
                          label: 'অর্ডারের তারিখ',
                          value: BnFormat.formatDateShort(_orderDate),
                          color: AppColors.primary,
                          onTap: () => _pickDate(isDelivery: false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DateTapBox(
                          label: 'ডেলিভারির তারিখ',
                          value: BnFormat.formatDateShort(_deliveryDate),
                          color: AppColors.retail,
                          onTap: () => _pickDate(isDelivery: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'দ্রুত ডেলিভারি তারিখ নির্বাচন:',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final opt in const [
                        (0, 'আজ'),
                        (1, 'আগামীকাল'),
                        (2, '২ দিন'),
                        (3, '৩ দিন'),
                        (5, '৫ দিন'),
                        (7, '৭ দিন'),
                      ])
                        ChoiceChip(
                          label: Text(
                            opt.$2,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: BnFormat.isSameDay(
                                _deliveryDate,
                                DateTime.now().add(Duration(days: opt.$1)),
                              )
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          showCheckmark: false,
                          selected: BnFormat.isSameDay(
                            _deliveryDate,
                            DateTime.now().add(Duration(days: opt.$1)),
                          ),
                          selectedColor: AppColors.retail,
                          backgroundColor: AppColors.background,
                          onSelected: (_) {
                            setState(() {
                              _deliveryDate = DateTime.now().add(Duration(days: opt.$1));
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _manageUrgentFee,
                    icon: const Icon(Icons.bolt_rounded, color: AppColors.gold),
                    label: Text(
                      hasUrgentFee ? 'জরুরি ফি পরিবর্তন / বাদ দিন' : 'জরুরি ফি যোগ করুন (১০০-২৫০৳)',
                      style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.goldBorder, width: 2),
                      backgroundColor: AppColors.goldBg,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Section 3: Total / Advance / Due live payment calculator
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'বিল ও পেমেন্ট হিসাব',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'মোট বিল',
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                        ),
                        Text(
                          BnFormat.formatTaka(_totalAmount),
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _advanceCtrl,
                    onChanged: (_) => setState(() {}),
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.primary),
                    decoration: const InputDecoration(
                      labelText: 'অগ্রিম জমা (টাকা)',
                      prefixText: '৳ ',
                      prefixStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Quick advance buttons
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _QuickPayChip(label: '০৳', onTap: () => _setAdvance(0)),
                      if (_totalAmount >= 200) _QuickPayChip(label: '২০০৳', onTap: () => _setAdvance(200)),
                      if (_totalAmount >= 300) _QuickPayChip(label: '৩০০৳', onTap: () => _setAdvance(300)),
                      if (_totalAmount >= 500) _QuickPayChip(label: '৫০০৳', onTap: () => _setAdvance(500)),
                      _QuickPayChip(
                        label: 'অর্ধেক (${BnFormat.formatTaka(_totalAmount / 2)})',
                        onTap: () => _setAdvance((_totalAmount / 2).roundToDouble()),
                      ),
                      _QuickPayChip(
                        label: 'সম্পূর্ণ পরিশোধ',
                        color: AppColors.statusDelivered,
                        onTap: () => _setAdvance(_totalAmount),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Live DUE box
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: _dueAmount <= 0 ? AppColors.statusDeliveredBg : AppColors.dangerLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _dueAmount <= 0 ? AppColors.statusDelivered : AppColors.danger,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _dueAmount <= 0 ? 'সম্পূর্ণ পরিশোধিত ✅' : 'বকেয়া টাকা (Due)',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _dueAmount <= 0 ? AppColors.statusDelivered : AppColors.danger,
                          ),
                        ),
                        Text(
                          BnFormat.formatTaka(_dueAmount),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: _dueAmount <= 0 ? AppColors.statusDelivered : AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'অতিরিক্ত নোট (ঐচ্ছিক)',
                      hintText: 'যেমন: জরুরি, সন্ধ্যার মধ্যে লাগবে',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          14 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: _saving ? null : _saveAndGenerateReceipt,
          icon: _saving
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                )
              : const Icon(Icons.receipt_long_rounded, size: 28),
          label: Text(
            _saving ? 'সংরক্ষণ হচ্ছে...' : 'চালান রশিদ তৈরি ও সেভ করুন',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 62),
            backgroundColor: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _DateTapBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  const _DateTapBox({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.6), width: 1.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: color),
                    ),
                  ),
                  Icon(Icons.calendar_today_rounded, size: 18, color: color),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickPayChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _QuickPayChip({
    required this.label,
    required this.onTap,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: color),
      ),
      backgroundColor: Colors.white,
      side: BorderSide(color: color, width: 1.4),
      onPressed: onTap,
    );
  }
}
