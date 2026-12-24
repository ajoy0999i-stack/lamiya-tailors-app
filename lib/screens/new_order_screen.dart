import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../core/bn_format.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/order_model.dart';
import '../widgets/custom_item_dialog.dart';
import '../widgets/urgent_fee_dialog.dart';
import 'measurement_screen.dart';

class NewOrderScreen extends StatefulWidget {
  final List<OrderItem>? initialItems;
  final Map<String, GarmentMeasurement>? initialMeasurements;
  final String? initialCustomerName;
  final String? initialCustomerPhone;
  final VoidCallback? onOrderSaved;

  const NewOrderScreen({
    super.key,
    this.initialItems,
    this.initialMeasurements,
    this.initialCustomerName,
    this.initialCustomerPhone,
    this.onOrderSaved,
  });

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  final List<OrderItem> _cart = [];
  ServiceCategory _activeTab = ServiceCategory.tailoring;

  @override
  void initState() {
    super.initState();
    if (widget.initialItems != null) {
      _cart.addAll(widget.initialItems!);
    }
  }

  double get _subtotal => _cart.fold(0.0, (sum, item) => sum + item.lineTotal);
  int get _totalLines => _cart.length;

  OrderItem? _findInCart(String presetId) {
    final idx = _cart.indexWhere((e) => e.presetId == presetId);
    if (idx == -1) return null;
    return _cart[idx];
  }

  void _setPresetQty(PresetItem preset, double qty) {
    HapticFeedback.selectionClick();
    setState(() {
      final idx = _cart.indexWhere((e) => e.presetId == preset.id);
      if (qty <= 0) {
        if (idx != -1) _cart.removeAt(idx);
      } else {
        final item = OrderItem(
          presetId: preset.id,
          title: preset.title,
          category: preset.category == ServiceCategory.tailoring ? 'tailoring' : 'retail',
          unitPrice: preset.price,
          quantity: qty,
          unitLabel: preset.unitLabel,
          step: preset.step,
        );
        if (idx == -1) {
          _cart.add(item);
        } else {
          _cart[idx] = item;
        }
      }
    });
  }

  Future<void> _handlePresetTap(PresetItem preset) async {
    if (preset.isVariablePrice) {
      final existing = _findInCart(preset.id);
      final chosen = await showUrgentFeeDialog(
        context,
        currentAmount: existing?.unitPrice,
      );
      if (chosen == null) return;
      HapticFeedback.selectionClick();
      setState(() {
        final idx = _cart.indexWhere((e) => e.presetId == preset.id);
        if (chosen <= 0) {
          if (idx != -1) _cart.removeAt(idx);
        } else {
          final item = OrderItem(
            presetId: preset.id,
            title: preset.title,
            category: 'tailoring',
            unitPrice: chosen,
            quantity: 1,
            unitLabel: preset.unitLabel,
          );
          if (idx == -1) {
            _cart.add(item);
          } else {
            _cart[idx] = item;
          }
        }
      });
      return;
    }

    final existing = _findInCart(preset.id);
    if (existing == null) {
      _setPresetQty(preset, 1.0);
    } else {
      _setPresetQty(preset, existing.quantity + preset.step);
    }
  }

  void _stepCartItem(OrderItem item, double delta) {
    HapticFeedback.selectionClick();
    setState(() {
      final idx = _cart.indexWhere((e) => e.presetId == item.presetId);
      if (idx == -1) return;
      final nextQty = _cart[idx].quantity + delta;
      if (nextQty <= 0.01) {
        _cart.removeAt(idx);
      } else {
        _cart[idx] = _cart[idx].copyWith(quantity: nextQty);
      }
    });
  }

  Future<void> _addCustomItem() async {
    final item = await showCustomItemDialog(context);
    if (item == null) return;
    HapticFeedback.selectionClick();
    setState(() => _cart.add(item));
  }

  Set<String> _suggestedGarments() {
    final set = <String>{};
    final allPresets = [...AppPresets.tailoringServices, ...AppPresets.retailItems];
    for (final item in _cart) {
      final match = allPresets.where((p) => p.id == item.presetId);
      if (match.isNotEmpty) {
        set.addAll(match.first.linkedGarments);
      }
    }
    return set;
  }

  Future<void> _goNext() async {
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('প্রথমে অন্তত একটি সার্ভিস বা কাপড় নির্বাচন করুন।'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    final savedOrder = await Navigator.push<OrderRecord>(
      context,
      MaterialPageRoute(
        builder: (_) => MeasurementScreen(
          items: List<OrderItem>.from(_cart),
          suggestedGarments: _suggestedGarments(),
          initialMeasurements: widget.initialMeasurements,
          initialCustomerName: widget.initialCustomerName,
          initialCustomerPhone: widget.initialCustomerPhone,
        ),
      ),
    );
    if (savedOrder != null && mounted) {
      widget.onOrderSaved?.call();
      Navigator.pop(context, savedOrder);
    }
  }

  @override
  Widget build(BuildContext context) {
    final presets = _activeTab == ServiceCategory.tailoring
        ? AppPresets.tailoringServices
        : AppPresets.retailItems;

    final customItems = _cart.where((e) => e.presetId.startsWith('custom_')).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('নতুন অর্ডার ও কাপড়'),
        actions: [
          if (_cart.isNotEmpty)
            TextButton.icon(
              onPressed: () => setState(() => _cart.clear()),
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text(
                'মুছুন',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Big segmented tabs: Tailoring Services vs Retail Sales
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: _CategoryTabButton(
                    label: 'সেলাই সার্ভিস',
                    icon: Icons.content_cut_rounded,
                    selected: _activeTab == ServiceCategory.tailoring,
                    activeColor: Colors.white,
                    activeTextColor: AppColors.primaryDark,
                    onTap: () => setState(() => _activeTab = ServiceCategory.tailoring),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CategoryTabButton(
                    label: 'কাপড় ও বিক্রয়',
                    icon: Icons.shopping_bag_rounded,
                    selected: _activeTab == ServiceCategory.retail,
                    activeColor: const Color(0xFFFFE4E6),
                    activeTextColor: AppColors.retail,
                    onTap: () => setState(() => _activeTab = ServiceCategory.retail),
                  ),
                ),
              ],
            ),
          ),

          // Preset cards list
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              children: [
                // Quick instruction strip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: _activeTab == ServiceCategory.tailoring
                        ? AppColors.primaryLight
                        : AppColors.retailLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.touch_app_rounded,
                        size: 20,
                        color: _activeTab == ServiceCategory.tailoring
                            ? AppColors.primary
                            : AppColors.retail,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _activeTab == ServiceCategory.tailoring
                              ? 'সেলাই কাজে ট্যাপ করলেই অর্ডারে যুক্ত হবে'
                              : 'কাপড় ও রেডিমেড আইটেমে ট্যাপ করুন (গজ কাপড়ে ০.৫ গজ বাড়বে)',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: _activeTab == ServiceCategory.tailoring
                                ? AppColors.primaryDark
                                : AppColors.retail,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                ...presets.map((preset) {
                  final inCart = _findInCart(preset.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _PresetTile(
                      preset: preset,
                      cartItem: inCart,
                      onTap: () => _handlePresetTap(preset),
                      onStep: (delta) {
                        if (inCart != null) _stepCartItem(inCart, delta);
                      },
                      onQuickQty: (qty) => _setPresetQty(preset, qty),
                    ),
                  );
                }),

                // Any custom items added
                if (customItems.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 6, bottom: 8),
                    child: Text(
                      'অন্যান্য যুক্ত আইটেম',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                    ),
                  ),
                  ...customItems.map((item) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                          subtitle: Text(
                            '${BnFormat.formatQty(item.quantity)} ${item.unitLabel} × ${BnFormat.formatTaka(item.unitPrice)} = ${BnFormat.formatTaka(item.lineTotal)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_rounded, color: AppColors.danger),
                            onPressed: () => setState(() => _cart.remove(item)),
                          ),
                        ),
                      )),
                ],

                // Custom item button
                const SizedBox(height: 4),
                OutlinedButton.icon(
                  onPressed: _addCustomItem,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 24),
                  label: const Text('অন্য কোনো আইটেম / চার্জ যোগ করুন'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 54),
                    backgroundColor: Colors.white,
                  ),
                ),

                // Cart summary preview if items exist
                if (_cart.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.primary, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'নির্বাচিত তালিকা',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                        ),
                        const Divider(height: 12),
                        ..._cart.map(
                          (item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.title} (${BnFormat.formatQty(item.quantity)} ${item.unitLabel})',
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                Text(
                                  BnFormat.formatTaka(item.lineTotal),
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Sticky bottom bar
          Container(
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
                  blurRadius: 14,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'মোট (${BnFormat.toBanglaDigits(_totalLines)} আইটেম)',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        BnFormat.formatTaka(_subtotal),
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                          height: 1.05,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 6,
                  child: ElevatedButton.icon(
                    onPressed: _goNext,
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 24),
                    label: const Text(
                      'মাপ ও কাস্টমার',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 58),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final Color activeTextColor;
  final VoidCallback onTap;

  const _CategoryTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.activeTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? activeColor : Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: selected ? null : Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: selected ? activeTextColor : Colors.white),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: selected ? activeTextColor : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetTile extends StatelessWidget {
  final PresetItem preset;
  final OrderItem? cartItem;
  final VoidCallback onTap;
  final void Function(double delta) onStep;
  final void Function(double qty) onQuickQty;

  const _PresetTile({
    required this.preset,
    required this.cartItem,
    required this.onTap,
    required this.onStep,
    required this.onQuickQty,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = cartItem != null;
    final isRetail = preset.category == ServiceCategory.retail;
    final isUrgent = preset.isVariablePrice;

    final accentColor = isUrgent
        ? AppColors.gold
        : isRetail
            ? AppColors.retail
            : AppColors.primary;
    final selectedBg = isUrgent
        ? AppColors.goldBg
        : isRetail
            ? AppColors.retailLight
            : AppColors.primaryLight;

    return Material(
      color: isSelected ? selectedBg : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? accentColor : AppColors.border,
              width: isSelected ? 2.5 : 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: isSelected ? accentColor : selectedBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      preset.icon,
                      size: 28,
                      color: isSelected ? Colors.white : accentColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          preset.title,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          preset.subtitle,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Price pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isUrgent
                          ? (isSelected ? BnFormat.formatTaka(cartItem!.unitPrice) : '১০০-২৫০৳')
                          : '${BnFormat.formatTaka(preset.price)}${preset.unitLabel == 'গজ' ? '/গজ' : ''}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),

              // If selected (non-urgent), show giant +/- stepper
              if (isSelected && !isUrgent) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    _QtyBtn(
                      icon: Icons.remove_rounded,
                      color: accentColor,
                      onTap: () => onStep(-preset.step),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '${BnFormat.formatQty(cartItem!.quantity)} ${preset.unitLabel}  =  ${BnFormat.formatTaka(cartItem!.lineTotal)}',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                      ),
                    ),
                    _QtyBtn(
                      icon: Icons.add_rounded,
                      color: accentColor,
                      onTap: () => onStep(preset.step),
                    ),
                  ],
                ),
              ],

              // Quick yard chips for লিলেন গজ কাপড়
              if (preset.quickQtyOptions.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: preset.quickQtyOptions.map((qty) {
                    final active = cartItem != null && (cartItem!.quantity - qty).abs() < 0.01;
                    return InkWell(
                      onTap: () => onQuickQty(qty),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: active ? accentColor : AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: active ? accentColor : AppColors.borderStrong,
                          ),
                        ),
                        child: Text(
                          '${BnFormat.formatQty(qty)} গজ',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QtyBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 48,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color, width: 2),
          ),
          child: Icon(icon, color: color, size: 26),
        ),
      ),
    );
  }
}
