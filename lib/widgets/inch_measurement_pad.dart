import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../core/bn_format.dart';
import '../core/constants.dart';
import '../core/theme.dart';

/// Tap-to-select inch measurement pad modal bottom sheet.
/// Returns the selected measurement in inches, `-1` to clear, or `null` if cancelled.
Future<double?> showInchMeasurementPad(
  BuildContext context, {
  required String garmentLabel,
  required MeasurementFieldDef field,
  double? currentValue,
}) {
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _InchMeasurementPadSheet(
      garmentLabel: garmentLabel,
      field: field,
      currentValue: currentValue,
    ),
  );
}

class _InchMeasurementPadSheet extends StatefulWidget {
  final String garmentLabel;
  final MeasurementFieldDef field;
  final double? currentValue;

  const _InchMeasurementPadSheet({
    required this.garmentLabel,
    required this.field,
    required this.currentValue,
  });

  @override
  State<_InchMeasurementPadSheet> createState() => _InchMeasurementPadSheetState();
}

class _InchMeasurementPadSheetState extends State<_InchMeasurementPadSheet> {
  late int _whole;
  late double _frac; // 0.0, 0.25, 0.5, 0.75

  @override
  void initState() {
    super.initState();
    final initial = widget.currentValue ?? widget.field.defaultInch;
    _whole = initial.floor();
    final rem = initial - _whole;
    if ((rem - 0.25).abs() < 0.08) {
      _frac = 0.25;
    } else if ((rem - 0.5).abs() < 0.08) {
      _frac = 0.5;
    } else if ((rem - 0.75).abs() < 0.08) {
      _frac = 0.75;
    } else {
      _frac = 0.0;
    }
  }

  double get _total => _whole + _frac;

  void _step(double delta) {
    HapticFeedback.selectionClick();
    setState(() {
      final next = (_total + delta).clamp(1.0, 99.75);
      _whole = next.floor();
      final rem = next - _whole;
      if ((rem - 0.25).abs() < 0.08) {
        _frac = 0.25;
      } else if ((rem - 0.5).abs() < 0.08) {
        _frac = 0.5;
      } else if ((rem - 0.75).abs() < 0.08) {
        _frac = 0.75;
      } else {
        _frac = 0.0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final numbers = List<int>.generate(
      widget.field.maxInch - widget.field.minInch + 1,
      (i) => widget.field.minInch + i,
    );

    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 52,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.borderStrong,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.garmentLabel} — ${widget.field.label}',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Text(
                        'ইঞ্চিতে মাপ নির্বাচন করুন (ট্যাপ করুন)',
                        style: TextStyle(
                          fontSize: 14.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.currentValue != null)
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context, -1.0),
                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                    label: const Text(
                      'মুছুন',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 28),
                ),
              ],
            ),
          ),
          // Live giant inch readout + +/- steppers
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  _MiniStepBtn(label: '-১', onTap: () => _step(-1)),
                  const SizedBox(width: 6),
                  _MiniStepBtn(label: '-½', onTap: () => _step(-0.5)),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          BnFormat.formatInch(_total),
                          style: const TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.05,
                          ),
                        ),
                        const Text(
                          'ইঞ্চি',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFD1FAE5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _MiniStepBtn(label: '+½', onTap: () => _step(0.5)),
                  const SizedBox(width: 6),
                  _MiniStepBtn(label: '+১', onTap: () => _step(1)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Fraction quick chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final entry in const [
                  (0.0, 'পূর্ণ (০)'),
                  (0.25, '¼ ইঞ্চি'),
                  (0.5, '½ ইঞ্চি'),
                  (0.75, '¾ ইঞ্চি'),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Material(
                        color: (_frac - entry.$1).abs() < 0.01
                            ? AppColors.goldBg
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _frac = entry.$1);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: (_frac - entry.$1).abs() < 0.01
                                    ? AppColors.goldBorder
                                    : AppColors.border,
                                width: (_frac - entry.$1).abs() < 0.01 ? 2.5 : 1.5,
                              ),
                            ),
                            child: Text(
                              entry.$2,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: (_frac - entry.$1).abs() < 0.01
                                    ? AppColors.gold
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Whole inch tap grid
          Flexible(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.25,
              ),
              itemCount: numbers.length,
              itemBuilder: (ctx, i) {
                final numVal = numbers[i];
                final isSelected = _whole == numVal;
                return Material(
                  color: isSelected ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _whole = numVal);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? AppColors.primaryDark : AppColors.borderStrong,
                          width: isSelected ? 2 : 1.2,
                        ),
                      ),
                      child: Text(
                        BnFormat.toBanglaDigits(numVal),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Confirm button
          Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 14 + bottomPad),
            child: ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.mediumImpact();
                Navigator.pop(context, _total);
              },
              icon: const Icon(Icons.check_circle_rounded, size: 28),
              label: Text(
                '${BnFormat.formatInch(_total)} ইঞ্চি সেট করুন',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStepBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _MiniStepBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 48,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
