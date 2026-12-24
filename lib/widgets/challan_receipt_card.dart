import 'package:material_ui/material_ui.dart';
import '../core/bn_format.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/order_model.dart';

/// Authentic printable-style Bengali digital Cash Memo ('চালান রশিদ').
/// Designed to look sharp both on screen and when exported as a PNG image for WhatsApp.
class ChallanReceiptCard extends StatelessWidget {
  final OrderRecord order;
  final bool showMeasurements;

  const ChallanReceiptCard({
    super.key,
    required this.order,
    this.showMeasurements = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary, width: 2.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top emerald branding header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/shop_logo.png',
                    width: 62,
                    height: 62,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 62,
                      height: 62,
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
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        ShopInfo.address,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFE6F4F0),
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.phone_rounded, size: 14, color: Color(0xFFFDE68A)),
                          const SizedBox(width: 4),
                          Text(
                            '${ShopInfo.phoneDisplay}  •  ${ShopInfo.phone}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFDE68A),
                            ),
                          ),
                        ],
                      ),
                      const Text(
                        'FB: ${ShopInfo.facebookDisplay}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFD1FAE5),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Ribbon title: চালান রশিদ
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
            color: AppColors.goldBg,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'চালান নং: ${BnFormat.formatChallanNo(order.challanNo)}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'চালান রশিদ',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Customer & Dates block
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text(
                      'নাম: ',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                    ),
                    Expanded(
                      child: Text(
                        order.customerName.isEmpty ? 'সাধারণ কাস্টমার' : order.customerName,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
                if (order.customerPhone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Text(
                        'মোবাইল: ',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                      ),
                      Text(
                        order.customerPhone,
                        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _DatePill(
                        label: 'অর্ডারের তারিখ',
                        value: BnFormat.formatDateShort(order.orderDate),
                        bgColor: AppColors.background,
                        textColor: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DatePill(
                        label: 'ডেলিভারির তারিখ',
                        value: BnFormat.formatDateShort(order.deliveryDate),
                        bgColor: AppColors.retailLight,
                        textColor: AppColors.retail,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Item table header
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text(
                    'বিবরণ',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'পরিমাণ',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'দর',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'টাকা',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                  ),
                ),
              ],
            ),
          ),

          // Items rows
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border, width: 1),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
            ),
            child: Column(
              children: List.generate(order.items.length, (i) {
                final item = order.items[i];
                final isLast = i == order.items.length - 1;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: i.isEven ? Colors.white : const Color(0xFFFAF9F6),
                    border: isLast
                        ? null
                        : const Border(bottom: BorderSide(color: AppColors.border, width: 0.8)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          '${BnFormat.formatQty(item.quantity)} ${item.unitLabel}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          BnFormat.formatTaka(item.unitPrice, withSymbol: false),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          BnFormat.formatTaka(item.lineTotal, withSymbol: false),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),

          // Totals & Paid/Due stamp
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Stamp badge
                Expanded(
                  flex: 4,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Transform.rotate(
                      angle: -0.07,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: order.isPaid ? AppColors.statusDeliveredBg : AppColors.dangerLight,
                          border: Border.all(
                            color: order.isPaid ? AppColors.statusDelivered : AppColors.danger,
                            width: 2.2,
                          ),
                        ),
                        child: Text(
                          order.isPaid ? 'পরিশোধিত' : 'বকেয়া আছে',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: order.isPaid ? AppColors.statusDelivered : AppColors.danger,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Amounts box
                Expanded(
                  flex: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderStrong, width: 1.2),
                    ),
                    child: Column(
                      children: [
                        _TotalRow(
                          label: 'মোট বিল',
                          value: BnFormat.formatTaka(order.totalAmount),
                          color: AppColors.textPrimary,
                          size: 16.5,
                        ),
                        const SizedBox(height: 3),
                        _TotalRow(
                          label: 'অগ্রিম জমা',
                          value: BnFormat.formatTaka(order.advanceAmount),
                          color: AppColors.primary,
                          size: 16.5,
                        ),
                        const Divider(height: 10, thickness: 1.2),
                        _TotalRow(
                          label: 'বকেয়া',
                          value: BnFormat.formatTaka(order.dueAmount),
                          color: order.isPaid ? AppColors.statusDelivered : AppColors.danger,
                          size: 19,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Optional measurements summary
          if (showMeasurements && order.hasMeasurements) ...[
            Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.straighten_rounded, size: 17, color: AppColors.primary),
                      SizedBox(width: 5),
                      Text(
                        'মাপের বিবরণ (ইঞ্চি)',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ...order.measurements.entries
                      .where((e) => !e.value.isEmpty)
                      .map((entry) {
                    final tpl = MeasurementTemplates.byId(entry.key);
                    final meas = entry.value;
                    final parts = <String>[];
                    for (final f in tpl.fields) {
                      final v = meas.values[f.key];
                      if (v != null) {
                        parts.add('${f.label}: ${BnFormat.formatInch(v)}"');
                      }
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                          children: [
                            TextSpan(
                              text: '${tpl.label}: ',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                            if (parts.isNotEmpty) TextSpan(text: parts.join(' • ')),
                            if (meas.styleTags.isNotEmpty)
                              TextSpan(
                                text: '${parts.isNotEmpty ? '  ' : ''}[${meas.styleTags.join(', ')}]',
                                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.retail),
                              ),
                            if (meas.note.trim().isNotEmpty)
                              TextSpan(
                                text: ' (${meas.note.trim()})',
                                style: const TextStyle(fontStyle: FontStyle.italic),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],

          if (order.note.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'নোট: ${order.note.trim()}',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),

          // Footer note
          Container(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 14),
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(11)),
            ),
            child: const Column(
              children: [
                Text(
                  'ডেলিভারির সময় অনুগ্রহ করে এই রশিদটি দেখান',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'লামিয়া টেইলার্সে আসার জন্য ধন্যবাদ • আবার আসবেন',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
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

class _DatePill extends StatelessWidget {
  final String label;
  final String value;
  final Color bgColor;
  final Color textColor;

  const _DatePill({
    required this.label,
    required this.value,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textColor.withValues(alpha: 0.8)),
          ),
          Text(
            value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textColor),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final double size;

  const _TotalRow({
    required this.label,
    required this.value,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: size - 1, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
        ),
        Text(
          value,
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: color),
        ),
      ],
    );
  }
}
