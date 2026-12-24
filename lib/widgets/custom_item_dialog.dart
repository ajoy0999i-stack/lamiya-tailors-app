import 'package:material_ui/material_ui.dart';
import '../core/bn_format.dart';
import '../core/theme.dart';
import '../models/order_model.dart';

Future<OrderItem?> showCustomItemDialog(BuildContext context) {
  return showDialog<OrderItem>(
    context: context,
    builder: (ctx) => const _CustomItemDialog(),
  );
}

class _CustomItemDialog extends StatefulWidget {
  const _CustomItemDialog();

  @override
  State<_CustomItemDialog> createState() => _CustomItemDialogState();
}

class _CustomItemDialogState extends State<_CustomItemDialog> {
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  String _category = 'tailoring';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'অন্য আইটেম যোগ করুন',
        style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('সেলাই কাজ')),
                    selected: _category == 'tailoring',
                    onSelected: (_) => setState(() => _category = 'tailoring'),
                    selectedColor: AppColors.primaryLight,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _category == 'tailoring' ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('কাপড় / বিক্রয়')),
                    selected: _category == 'retail',
                    onSelected: (_) => setState(() => _category = 'retail'),
                    selectedColor: AppColors.retailLight,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _category == 'retail' ? AppColors.retail : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'আইটেমের নাম',
                hintText: 'যেমন: লেস/বোতাম/স্কার্ট সেলাই',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'দর (টাকা)',
                      prefixText: '৳ ',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'পরিমাণ'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('বাতিল', style: TextStyle(fontSize: 17)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(110, 48)),
          onPressed: () {
            final name = _nameCtrl.text.trim();
            final price = double.tryParse(BnFormat.toEnglishDigits(_priceCtrl.text.trim())) ?? 0;
            final qty = double.tryParse(BnFormat.toEnglishDigits(_qtyCtrl.text.trim())) ?? 1;
            if (name.isEmpty || price <= 0 || qty <= 0) return;
            Navigator.pop(
              context,
              OrderItem(
                presetId: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                title: name,
                category: _category,
                unitPrice: price,
                quantity: qty,
                unitLabel: _category == 'retail' ? 'টি' : 'টি',
              ),
            );
          },
          child: const Text('যোগ করুন', style: TextStyle(fontSize: 17)),
        ),
      ],
    );
  }
}
