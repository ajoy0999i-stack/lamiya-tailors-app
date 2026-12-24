import 'package:material_ui/material_ui.dart';
import '../core/bn_format.dart';
import '../core/theme.dart';

/// Shows a large-button dialog to pick Urgent Fee (100, 150, 200, 250৳ or custom).
/// Returns selected amount, `0` to remove, or `null` if cancelled.
Future<double?> showUrgentFeeDialog(BuildContext context, {double? currentAmount}) {
  return showDialog<double>(
    context: context,
    builder: (ctx) => _UrgentFeeDialog(currentAmount: currentAmount),
  );
}

class _UrgentFeeDialog extends StatefulWidget {
  final double? currentAmount;
  const _UrgentFeeDialog({this.currentAmount});

  @override
  State<_UrgentFeeDialog> createState() => _UrgentFeeDialogState();
}

class _UrgentFeeDialogState extends State<_UrgentFeeDialog> {
  final _customCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.currentAmount != null && widget.currentAmount! > 0) {
      _customCtrl.text = widget.currentAmount!.round().toString();
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const options = [100.0, 150.0, 200.0, 250.0];

    return AlertDialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.bolt_rounded, color: AppColors.gold, size: 30),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'জরুরি ফি নির্বাচন করুন',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'দ্রুত ডেলিভারির জন্য নিচের যেকোনো ফি ট্যাপ করুন (১০০–২৫০৳):',
            style: TextStyle(fontSize: 15.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.1,
            children: options.map((amt) {
              final selected = widget.currentAmount == amt;
              return Material(
                color: selected ? AppColors.gold : Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () => Navigator.pop(context, amt),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? AppColors.gold : AppColors.goldBorder,
                        width: 2,
                      ),
                    ),
                    child: Text(
                      BnFormat.formatTaka(amt),
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.gold,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _customCtrl,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            decoration: const InputDecoration(
              labelText: 'অন্য পরিমাণ (টাকা)',
              prefixText: '৳ ',
              hintText: 'যেমন: ১৮০',
            ),
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        if (widget.currentAmount != null && widget.currentAmount! > 0)
          TextButton(
            onPressed: () => Navigator.pop(context, 0.0),
            child: const Text(
              'বাদ দিন',
              style: TextStyle(color: AppColors.danger, fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'বাতিল',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(110, 48),
            backgroundColor: AppColors.gold,
          ),
          onPressed: () {
            final parsed = double.tryParse(BnFormat.toEnglishDigits(_customCtrl.text.trim()));
            if (parsed != null && parsed > 0) {
              Navigator.pop(context, parsed);
            } else {
              Navigator.pop(context, 100.0);
            }
          },
          child: const Text('ঠিক আছে', style: TextStyle(fontSize: 17)),
        ),
      ],
    );
  }
}
