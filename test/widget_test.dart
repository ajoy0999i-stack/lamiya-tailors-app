import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lamiya_tailors/core/bn_format.dart';
import 'package:lamiya_tailors/core/constants.dart';
import 'package:lamiya_tailors/core/theme.dart';
import 'package:lamiya_tailors/models/order_model.dart';
import 'package:lamiya_tailors/widgets/challan_receipt_card.dart';

void main() {
  group('BnFormat utilities', () {
    test('converts digits to Bengali and back', () {
      expect(BnFormat.toBanglaDigits(1001), '১০০১');
      expect(BnFormat.toEnglishDigits('০১৬১০৩১১৪৭৩'), '01610311473');
    });

    test('formats Taka with Bengali digits and symbol', () {
      expect(BnFormat.formatTaka(300), '৩০০৳');
      expect(BnFormat.formatTaka(1200), '১,২০০৳');
      expect(BnFormat.formatTaka(0), '০৳');
    });

    test('formats tailoring inch fractions properly', () {
      expect(BnFormat.formatInch(38), '৩৮');
      expect(BnFormat.formatInch(38.25), '৩৮¼');
      expect(BnFormat.formatInch(38.5), '৩৮½');
      expect(BnFormat.formatInch(38.75), '৩৮¾');
    });

    test('normalizes BD phone numbers for WhatsApp', () {
      expect(BnFormat.toWhatsAppPhone('01610311473'), '8801610311473');
      expect(BnFormat.toWhatsAppPhone('০১৬১০-৩১১৪৭৩'), '8801610311473');
      expect(BnFormat.toWhatsAppPhone('+8801610311473'), '8801610311473');
    });
  });

  group('Shop presets match required prices', () {
    test('tailoring service presets exist with exact prices', () {
      final byId = {for (final p in AppPresets.tailoringServices) p.id: p};
      expect(byId['normal_three_piece']?.price, 300);
      expect(byId['normal_blouse']?.price, 300);
      expect(byId['normal_piping_three_piece']?.price, 400);
      expect(byId['cut_piping_three_piece']?.price, 500);
      expect(byId['double_part_georgette']?.price, 600);
      expect(byId['minor_repair']?.price, 100);
      expect(byId['urgent_fee']?.variablePriceOptions, [100, 150, 200, 250]);
    });

    test('retail presets exist with exact prices', () {
      final byId = {for (final p in AppPresets.retailItems) p.id: p};
      expect(byId['linen_fabric']?.price, 110);
      expect(byId['linen_fabric']?.step, 0.5);
      expect(byId['zamzam_batik_three_piece']?.price, 650);
      expect(byId['borka_abaya']?.price, 1200);
    });

    test('all 5 garment measurement templates exist', () {
      final ids = MeasurementTemplates.all.map((g) => g.id).toSet();
      expect(ids, {'jama', 'blouse', 'salwar', 'petticoat', 'burka'});
    });
  });

  group('ChallanReceiptCard rendering', () {
    testWidgets('renders shop details, totals, and measurements in Bengali', (tester) async {
      final sampleOrder = OrderRecord(
        id: 1,
        challanNo: 1001,
        customerName: 'নুসরাত জাহান',
        customerPhone: '01711223344',
        normalizedPhone: '01711223344',
        orderDate: DateTime(2026, 12, 24),
        deliveryDate: DateTime(2026, 12, 27),
        items: const [
          OrderItem(
            presetId: 'normal_three_piece',
            title: 'নরমাল থ্রি পিস সেলাই',
            category: 'tailoring',
            unitPrice: 300,
            quantity: 1,
            unitLabel: 'সেট',
          ),
          OrderItem(
            presetId: 'linen_fabric',
            title: 'লিলেন গজ কাপড়',
            category: 'retail',
            unitPrice: 110,
            quantity: 2.5,
            unitLabel: 'গজ',
            step: 0.5,
          ),
        ],
        measurements: const {
          'jama': GarmentMeasurement(
            garmentId: 'jama',
            values: {'length': 42.5, 'chest': 36},
            styleTags: ['গোল গলা', 'পাইপিন'],
          ),
        },
        totalAmount: 575,
        advanceAmount: 300,
        dueAmount: 275,
        createdAt: DateTime(2026, 12, 24),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ChallanReceiptCard(order: sampleOrder),
            ),
          ),
        ),
      );

      expect(find.text('লামিয়া টেইলার্স'), findsOneWidget);
      expect(find.text('চালান নং: ১০০১'), findsOneWidget);
      expect(find.text('নুসরাত জাহান'), findsOneWidget);
      expect(find.text('নরমাল থ্রি পিস সেলাই'), findsOneWidget);
      expect(find.text('লিলেন গজ কাপড়'), findsOneWidget);
      expect(find.text('বকেয়া আছে'), findsOneWidget);
      expect(find.text('৫৭৫৳'), findsOneWidget);
      expect(find.text('২৭৫৳'), findsOneWidget);
    });
  });
}
