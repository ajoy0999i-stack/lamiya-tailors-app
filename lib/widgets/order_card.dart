import 'package:material_ui/material_ui.dart';
import '../core/bn_format.dart';
import '../core/theme.dart';
import '../models/order_model.dart';

class OrderCard extends StatelessWidget {
  final OrderRecord order;
  final VoidCallback onTap;
  final VoidCallback? onCall;

  const OrderCard({
    super.key,
    required this.order,
    required this.onTap,
    this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    final isTodayDelivery =
        BnFormat.isSameDay(order.deliveryDate, DateTime.now()) &&
        order.status != OrderStatus.delivered;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Challan No + Status badge
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'চালান #${BnFormat.formatChallanNo(order.challanNo)}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  if (isTodayDelivery) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.retailLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'আজ ডেলিভারি',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.retail,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: order.status.bgColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: order.status.color.withValues(alpha: 0.45)),
                    ),
                    child: Text(
                      order.status.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: order.status.color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Customer name + Phone + quick call button
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.customerName.isEmpty ? 'সাধারণ কাস্টমার' : order.customerName,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (order.customerPhone.isNotEmpty)
                          Text(
                            order.customerPhone,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (onCall != null && order.customerPhone.isNotEmpty)
                    IconButton(
                      onPressed: onCall,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primaryLight,
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(46, 46),
                      ),
                      icon: const Icon(Icons.call_rounded, size: 22),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              // Brief item summary
              Text(
                order.items.map((e) => e.title).join(', '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14.5, color: AppColors.textMuted),
              ),
              const Divider(height: 16),
              // Bottom row: Delivery date + Total / Due
              Row(
                children: [
                  const Icon(Icons.event_rounded, size: 18, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    'ডেলিভারি: ${BnFormat.formatDateShort(order.deliveryDate)}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'মোট: ${BnFormat.formatTaka(order.totalAmount)}',
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        order.isPaid
                            ? 'পরিশোধিত'
                            : 'বকেয়া: ${BnFormat.formatTaka(order.dueAmount)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: order.isPaid ? AppColors.statusDelivered : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
