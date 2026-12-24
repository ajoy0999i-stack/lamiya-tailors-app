import 'package:material_ui/material_ui.dart';
import '../core/bn_format.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../data/database_helper.dart';
import '../models/order_model.dart';
import '../services/receipt_share_service.dart';
import '../services/voice_service.dart';
import '../widgets/big_action_button.dart';

class ShopInfoScreen extends StatefulWidget {
  final int refreshToken;
  const ShopInfoScreen({super.key, this.refreshToken = 0});

  @override
  State<ShopInfoScreen> createState() => _ShopInfoScreenState();
}

class _ShopInfoScreenState extends State<ShopInfoScreen> {
  ShopStats _stats = const ShopStats();
  int _nextChallan = ShopInfo.defaultStartingChallan;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  @override
  void didUpdateWidget(covariant ShopInfoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _loadInfo();
    }
  }

  Future<void> _loadInfo() async {
    final stats = await DatabaseHelper.instance.getStats();
    final next = await DatabaseHelper.instance.getNextChallanPreview();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _nextChallan = next;
    });
  }

  Future<void> _exportBackup() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final file = await DatabaseHelper.instance.exportBackupJson();
      await ReceiptShareService.shareBackupFile(file);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ব্যাকআপ তৈরি করা যায়নি।'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _editChallanNo() async {
    final ctrl = TextEditingController(text: _nextChallan.toString());
    final res = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('পরবর্তী চালান নম্বর', style: TextStyle(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          decoration: const InputDecoration(
            labelText: 'নতুন চালান শুরু নম্বর',
            hintText: 'যেমন: 1001',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('বাতিল', style: TextStyle(fontSize: 17)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(110, 46)),
            onPressed: () {
              final numVal = int.tryParse(BnFormat.toEnglishDigits(ctrl.text.trim()));
              Navigator.pop(ctx, numVal);
            },
            child: const Text('সেভ', style: TextStyle(fontSize: 17)),
          ),
        ],
      ),
    );
    if (res == null || res <= 0) return;
    await DatabaseHelper.instance.setStartingChallanNo(res);
    _loadInfo();
  }

  Future<void> _testVoice() async {
    final ok = await VoiceService.instance.initialize(
      onError: (msg) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
          );
        }
      },
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'ভয়েস ইনপুট প্রস্তুত! ভাষা: ${VoiceService.instance.activeLocaleId ?? "bn_BD"}'
              : 'ভয়েস ইনপুট চালু করা যায়নি। গুগল ভয়েস ও মাইক্রোফোন অনুমতি দেখুন।',
        ),
        backgroundColor: ok ? AppColors.statusDelivered : AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('হিসাব ও দোকানের তথ্য'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          // Branded Shop Info Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      'assets/images/shop_logo.png',
                      width: 84,
                      height: 84,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 84,
                        height: 84,
                        color: AppColors.primary,
                        child: const Icon(Icons.content_cut_rounded, color: Colors.white, size: 42),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    ShopInfo.name,
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                  ),
                  const Text(
                    ShopInfo.tagline,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                  ),
                  const Divider(height: 22),
                  _InfoRow(
                    icon: Icons.location_on_rounded,
                    label: 'ঠিকানা',
                    value: ShopInfo.address,
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.phone_rounded,
                    label: 'ফোন',
                    value: '${ShopInfo.phoneDisplay} (${ShopInfo.phone})',
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.facebook_rounded,
                    label: 'ফেসবুক',
                    value: ShopInfo.facebookDisplay,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => ReceiptShareService.callPhone(ShopInfo.phone),
                          icon: const Icon(Icons.call_rounded),
                          label: const Text('কল করুন'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: ReceiptShareService.openFacebook,
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: const Text('ফেসবুক পেজ'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Total Business Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'মোট ব্যবসার হিসাব (অফলাইন ডাটাবেস)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Divider(height: 16),
                  _SummaryLine('মোট চালান সংখ্যা', '${BnFormat.toBanglaDigits(_stats.totalOrders)} টি', AppColors.textPrimary),
                  _SummaryLine('মোট বিক্রি', BnFormat.formatTaka(_stats.totalSales), AppColors.primaryDark),
                  _SummaryLine('মোট আদায় (অগ্রিমসহ)', BnFormat.formatTaka(_stats.totalCollected), AppColors.statusDelivered),
                  _SummaryLine('মোট বকেয়া', BnFormat.formatTaka(_stats.totalDue), AppColors.danger),
                  _SummaryLine('অসম্পূর্ণ / বাকি ডেলিভারি', '${BnFormat.toBanglaDigits(_stats.pendingDeliveries)} টি', AppColors.gold),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Tools & Settings
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.confirmation_number_rounded, color: AppColors.primary, size: 28),
                  title: const Text('পরবর্তী চালান নম্বর', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                  subtitle: Text('বর্তমানে: #${BnFormat.formatChallanNo(_nextChallan)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.edit_rounded, color: AppColors.primary),
                  onTap: _editChallanNo,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.mic_rounded, color: AppColors.primary, size: 28),
                  title: const Text('বাংলা ভয়েস ইনপুট পরীক্ষা', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                  subtitle: const Text('মাইক্রোফোন ও বাংলা ভাষা ঠিক আছে কিনা দেখুন'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _testVoice,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          BigActionButton(
            label: _exporting ? 'ব্যাকআপ তৈরি হচ্ছে...' : 'সকল চালানের ব্যাকআপ নিন (JSON)',
            subtitle: 'ড্রাইভ বা হোয়াটসঅ্যাপে নিরাপদে সংরক্ষণ করুন',
            icon: Icons.backup_rounded,
            backgroundColor: AppColors.primary,
            height: 60,
            onPressed: _exporting ? null : _exportBackup,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryLine(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}
