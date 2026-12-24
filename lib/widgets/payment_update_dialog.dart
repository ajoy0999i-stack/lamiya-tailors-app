import 'package:material_ui/material_ui.dart';
import '../core/bn_format.dart';
import '../core/theme.dart';
import '../models/order_model.dart';

/// Opens a dialog to record a balance payment or edit total advance on an existing order.
/// Returns the new total advance amount, or `null` if cancelled.
Future<double?> showPaymentUpdateDialog(BuildContext context, OrderRecord order) {
  return showDialog<double>(
    context: context,
    builder: (ctx) => _PaymentUpdateDialog(order: order),
  );
}

class _PaymentUpdateDialog extends StatefulWidget {
  final OrderRecord order;
  const _PaymentUpdateDialog({required this.order});

  @override
  State<_PaymentUpdateDialog> createState() => _PaymentUpdateDialogState();
}

class _PaymentUpdateDialogState extends State<_PaymentUpdateDialog> {
  late final TextEditingController _addCtrl;

  @override
  void initState() {
    super.initState();
    _addCtrl = TextEditingController(
      text: widget.order.dueAmount > 0 ? widget.order.dueAmount.round().toString() : '0',
    );
  }

  @override
  void dispose() {
    _addCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final due = widget.order.dueAmount;
    return AlertDialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'বাকি টাকা জমা নিন',
        style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _row('মোট বিল', BnFormat.formatTaka(widget.order.totalAmount), AppColors.textPrimary),
                const SizedBox(height: 6),
                _row('আগের জমা', BnFormat.formatTaka(widget.order.advanceAmount), AppColors.primary),
                const Divider(height: 16),
                _row('বর্তমান বকেয়া', BnFormat.formatTaka(due), due > 0 ? AppColors.danger : AppColors.statusDelivered),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (due > 0)
                ActionChip(
                  label: Text(
                    'সম্পূর্ণ বকেয়া (${BnFormat.formatTaka(due)})',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                  backgroundColor: AppColors.primaryLight,
                  side: const BorderSide(color: AppColors.primary),
                  onPressed: () {
                    setState(() => _addCtrl.text = due.round().toString());
                  },
                ),
              for (final preset in [100, 200, 500])
                if (preset < due)
                  ActionChip(
                    label: Text(
                      '+${BnFormat.formatTaka(preset)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    backgroundColor: Colors.white,
                    onPressed: () {
                      setState(() => _addCtrl.text = preset.toString());
                    },
                  ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addCtrl,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            decoration: const InputDecoration(
              labelText: 'এখন জমা নেওয়া হচ্ছে (টাকা)',
              prefixText: '৳ ',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('বাতিল', style: TextStyle(fontSize: 17)),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(minimumSize: const Size(140, 50)),
          onPressed: () {
            final addAmt = double.tryParse(BnFormat.toEnglishDigits(_addCtrl.text.trim())) ?? 0;
            if (addAmt <= 0) {
              Navigator.pop(context);
              return;
            }
            final updatedAdv = (widget.order.advanceAmount + addAmt).clamp(0.0, widget.order.totalAmount);
            Navigator.pop(context, updatedAdv);
          },
          icon: const Icon(Icons.check_rounded),
          label: const Text('জমা দিন', style: TextStyle(fontSize: 17)),
        ),
      ],
    );
  }

  Widget _row(String label, String value, Color valColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: valColor)),
      ],
    );
  }
}
