import 'package:material_ui/material_ui.dart';

class ShopInfo {
  static const String name = 'লামিয়া টেইলার্স';
  static const String nameEn = 'Lamiya Tailors';
  static const String tagline = 'মহিলা ও আধুনিক পোশাক তৈরির বিশ্বস্ত প্রতিষ্ঠান';
  static const String address = '৪ নং রোড, ১০ নং সেক্টর, উত্তরা, ঢাকা';
  static const String phone = '01610311473';
  static const String phoneDisplay = '০১৬১০-৩১১৪৭৩';
  static const String facebookUrl = 'https://facebook.com/marjia.akter.5437';
  static const String facebookDisplay = 'facebook.com/marjia.akter.5437';
  static const int defaultStartingChallan = 1001;
}

enum ServiceCategory { tailoring, retail }

class PresetItem {
  final String id;
  final String title;
  final String subtitle;
  final double price;
  final String unitLabel; // 'টি', 'সেট', 'গজ', 'জোড়া'
  final double step; // 1.0 normally, 0.5 for yard fabric
  final ServiceCategory category;
  final IconData icon;
  final List<String> linkedGarments;
  final bool isVariablePrice;
  final List<double> variablePriceOptions;
  final List<double> quickQtyOptions;

  const PresetItem({
    required this.id,
    required this.title,
    this.subtitle = '',
    required this.price,
    required this.unitLabel,
    this.step = 1.0,
    required this.category,
    required this.icon,
    this.linkedGarments = const [],
    this.isVariablePrice = false,
    this.variablePriceOptions = const [],
    this.quickQtyOptions = const [],
  });
}

class AppPresets {
  static const List<PresetItem> tailoringServices = [
    PresetItem(
      id: 'normal_three_piece',
      title: 'নরমাল থ্রি পিস সেলাই',
      subtitle: 'জামা ও সালোয়ার সেলাই',
      price: 300,
      unitLabel: 'সেট',
      category: ServiceCategory.tailoring,
      icon: Icons.checkroom_rounded,
      linkedGarments: ['jama', 'salwar'],
    ),
    PresetItem(
      id: 'normal_blouse',
      title: 'নরমাল ব্লাউজ সেলাই',
      subtitle: 'সাধারণ ডিজাইনের ব্লাউজ',
      price: 300,
      unitLabel: 'টি',
      category: ServiceCategory.tailoring,
      icon: Icons.dry_cleaning_rounded,
      linkedGarments: ['blouse'],
    ),
    PresetItem(
      id: 'normal_piping_three_piece',
      title: 'নরমাল পাইপিন থ্রি পিস',
      subtitle: 'পাইপিন সহ থ্রি পিস সেলাই',
      price: 400,
      unitLabel: 'সেট',
      category: ServiceCategory.tailoring,
      icon: Icons.style_rounded,
      linkedGarments: ['jama', 'salwar'],
    ),
    PresetItem(
      id: 'cut_piping_three_piece',
      title: 'কাট পাইপিন থ্রি পিস সেলাই',
      subtitle: 'কাট পাইপিন ডিজাইনসহ',
      price: 500,
      unitLabel: 'সেট',
      category: ServiceCategory.tailoring,
      icon: Icons.auto_awesome_rounded,
      linkedGarments: ['jama', 'salwar'],
    ),
    PresetItem(
      id: 'double_part_georgette',
      title: 'ডাবল পার্ট জর্জেট জামা',
      subtitle: 'লাইনিংসহ ডাবল পার্ট কাজ',
      price: 600,
      unitLabel: 'টি',
      category: ServiceCategory.tailoring,
      icon: Icons.layers_rounded,
      linkedGarments: ['jama'],
    ),
    PresetItem(
      id: 'minor_repair',
      title: 'ছোটখাটো মেরামত ও সেলাই',
      subtitle: 'অল্টার, ফিট করা বা সেলাই',
      price: 100,
      unitLabel: 'কাজ',
      category: ServiceCategory.tailoring,
      icon: Icons.content_cut_rounded,
      linkedGarments: [],
    ),
    PresetItem(
      id: 'urgent_fee',
      title: 'জরুরি ফি',
      subtitle: '১০০ - ২৫০৳ (দ্রুত ডেলিভারি)',
      price: 100,
      unitLabel: 'অর্ডার',
      category: ServiceCategory.tailoring,
      icon: Icons.bolt_rounded,
      isVariablePrice: true,
      variablePriceOptions: [100, 150, 200, 250],
      linkedGarments: [],
    ),
  ];

  static const List<PresetItem> retailItems = [
    PresetItem(
      id: 'linen_fabric',
      title: 'লিলেন গজ কাপড়',
      subtitle: 'প্রতি গজ ১১০৳ (আধা গজ সহ)',
      price: 110,
      unitLabel: 'গজ',
      step: 0.5,
      category: ServiceCategory.retail,
      icon: Icons.straighten_rounded,
      quickQtyOptions: [1, 1.5, 2, 2.5, 3, 3.5, 4, 5],
    ),
    PresetItem(
      id: 'zamzam_batik_three_piece',
      title: 'জমজম/বাটিক থ্রি পিস',
      subtitle: 'রেডিমেড আনস্টিচড থ্রি পিস',
      price: 650,
      unitLabel: 'সেট',
      category: ServiceCategory.retail,
      icon: Icons.shopping_bag_rounded,
      linkedGarments: ['jama', 'salwar'],
    ),
    PresetItem(
      id: 'borka_abaya',
      title: 'বোরকা ও আবায়া',
      subtitle: 'প্রিমিয়াম বোরকা / আবায়া',
      price: 1200,
      unitLabel: 'টি',
      category: ServiceCategory.retail,
      icon: Icons.accessibility_new_rounded,
      linkedGarments: ['burka'],
    ),
  ];
}

class MeasurementFieldDef {
  final String key;
  final String label;
  final int minInch;
  final int maxInch;
  final double defaultInch;

  const MeasurementFieldDef({
    required this.key,
    required this.label,
    required this.minInch,
    required this.maxInch,
    required this.defaultInch,
  });
}

class GarmentTemplate {
  final String id;
  final String label;
  final IconData icon;
  final List<MeasurementFieldDef> fields;
  final List<String> styleChips;

  const GarmentTemplate({
    required this.id,
    required this.label,
    required this.icon,
    required this.fields,
    required this.styleChips,
  });
}

class MeasurementTemplates {
  static const List<GarmentTemplate> all = [
    GarmentTemplate(
      id: 'jama',
      label: 'জামা',
      icon: Icons.checkroom_rounded,
      fields: [
        MeasurementFieldDef(key: 'length', label: 'লম্বা', minInch: 32, maxInch: 50, defaultInch: 42),
        MeasurementFieldDef(key: 'chest', label: 'বুক', minInch: 28, maxInch: 52, defaultInch: 36),
        MeasurementFieldDef(key: 'waist', label: 'কোমর', minInch: 24, maxInch: 48, defaultInch: 32),
        MeasurementFieldDef(key: 'hip', label: 'হিপ', minInch: 30, maxInch: 56, defaultInch: 40),
        MeasurementFieldDef(key: 'shoulder', label: 'পুট/কাঁধ', minInch: 11, maxInch: 20, defaultInch: 14),
        MeasurementFieldDef(key: 'front_neck', label: 'সামনের গলা', minInch: 3, maxInch: 10, defaultInch: 6),
        MeasurementFieldDef(key: 'back_neck', label: 'পিছনের গলা', minInch: 2, maxInch: 10, defaultInch: 4),
        MeasurementFieldDef(key: 'sleeve_length', label: 'হাতার লম্বা', minInch: 4, maxInch: 26, defaultInch: 17),
        MeasurementFieldDef(key: 'sleeve_round', label: 'হাতার মুহুরী', minInch: 7, maxInch: 18, defaultInch: 10),
        MeasurementFieldDef(key: 'gher', label: 'ঘের', minInch: 18, maxInch: 40, defaultInch: 24),
        MeasurementFieldDef(key: 'side_slit', label: 'ফাড়া', minInch: 12, maxInch: 26, defaultInch: 19),
      ],
      styleChips: [
        'গোল গলা',
        'ভি গলা',
        'বোট নেক',
        'কলার',
        'হাফ হাতা',
        'থ্রি কোয়ার্টার',
        'ফুল হাতা',
        'পাইপিন',
        'চেইন',
        'বাটন',
        'লাইনিং',
        'বেল্ট',
        'ফিতা',
      ],
    ),
    GarmentTemplate(
      id: 'blouse',
      label: 'ব্লাউজ',
      icon: Icons.dry_cleaning_rounded,
      fields: [
        MeasurementFieldDef(key: 'length', label: 'লম্বা', minInch: 11, maxInch: 20, defaultInch: 14),
        MeasurementFieldDef(key: 'chest', label: 'বুক', minInch: 28, maxInch: 50, defaultInch: 36),
        MeasurementFieldDef(key: 'waist', label: 'কোমর', minInch: 24, maxInch: 46, defaultInch: 30),
        MeasurementFieldDef(key: 'shoulder', label: 'পুট/কাঁধ', minInch: 11, maxInch: 19, defaultInch: 14),
        MeasurementFieldDef(key: 'front_neck', label: 'সামনের গলা', minInch: 3, maxInch: 10, defaultInch: 6),
        MeasurementFieldDef(key: 'back_neck', label: 'পিছনের গলা', minInch: 3, maxInch: 12, defaultInch: 8),
        MeasurementFieldDef(key: 'sleeve_length', label: 'হাতার লম্বা', minInch: 3, maxInch: 24, defaultInch: 10),
        MeasurementFieldDef(key: 'sleeve_round', label: 'হাতার মুহুরী', minInch: 8, maxInch: 18, defaultInch: 11),
        MeasurementFieldDef(key: 'armhole', label: 'আর্মহোল', minInch: 12, maxInch: 22, defaultInch: 16),
      ],
      styleChips: [
        'সামনে হুক',
        'পিছনে হুক',
        'চেইন',
        'প্যাড সহ',
        'লাইনিং',
        'ফিতা',
        'পাইপিন',
        'ডিপ গলা',
        'বোট নেক',
        'মেগা হাতা',
      ],
    ),
    GarmentTemplate(
      id: 'salwar',
      label: 'সালোয়ার',
      icon: Icons.straighten_rounded,
      fields: [
        MeasurementFieldDef(key: 'length', label: 'লম্বা', minInch: 30, maxInch: 46, defaultInch: 38),
        MeasurementFieldDef(key: 'waist', label: 'কোমর', minInch: 24, maxInch: 52, defaultInch: 36),
        MeasurementFieldDef(key: 'hip', label: 'হিপ', minInch: 32, maxInch: 60, defaultInch: 42),
        MeasurementFieldDef(key: 'high', label: 'হাই/আসন', minInch: 10, maxInch: 20, defaultInch: 14),
        MeasurementFieldDef(key: 'bottom', label: 'পায়ের মুহুরী', minInch: 9, maxInch: 28, defaultInch: 14),
        MeasurementFieldDef(key: 'gher', label: 'ঘের', minInch: 18, maxInch: 44, defaultInch: 26),
      ],
      styleChips: [
        'নরমাল সালোয়ার',
        'প্লাজো',
        'চোস্ত',
        'সেমি পাটিয়ালা',
        'প্যান্ট কাট',
        'ইলাস্টিক',
        'ফিতা',
        'সাইড পকেট',
        'নিচে ফাড়া',
      ],
    ),
    GarmentTemplate(
      id: 'petticoat',
      label: 'পেটিকোট',
      icon: Icons.checkroom_outlined,
      fields: [
        MeasurementFieldDef(key: 'length', label: 'লম্বা', minInch: 30, maxInch: 46, defaultInch: 38),
        MeasurementFieldDef(key: 'waist', label: 'কোমর', minInch: 24, maxInch: 54, defaultInch: 34),
        MeasurementFieldDef(key: 'hip', label: 'হিপ', minInch: 32, maxInch: 58, defaultInch: 42),
        MeasurementFieldDef(key: 'gher', label: 'ঘের', minInch: 24, maxInch: 60, defaultInch: 40),
      ],
      styleChips: [
        '৬ ছাট',
        '৪ ছাট',
        'ফিশ কাট',
        'ফিতা',
        'ইলাস্টিক',
        'নরমাল',
      ],
    ),
    GarmentTemplate(
      id: 'burka',
      label: 'বোরকা',
      icon: Icons.accessibility_new_rounded,
      fields: [
        MeasurementFieldDef(key: 'length', label: 'লম্বা', minInch: 46, maxInch: 64, defaultInch: 54),
        MeasurementFieldDef(key: 'chest', label: 'বুক', minInch: 32, maxInch: 56, defaultInch: 40),
        MeasurementFieldDef(key: 'waist', label: 'কোমর', minInch: 28, maxInch: 52, defaultInch: 36),
        MeasurementFieldDef(key: 'hip', label: 'হিপ', minInch: 34, maxInch: 60, defaultInch: 44),
        MeasurementFieldDef(key: 'shoulder', label: 'পুট/কাঁধ', minInch: 12, maxInch: 20, defaultInch: 15),
        MeasurementFieldDef(key: 'sleeve_length', label: 'হাতার লম্বা', minInch: 16, maxInch: 28, defaultInch: 22),
        MeasurementFieldDef(key: 'sleeve_round', label: 'হাতার মুহুরী', minInch: 7, maxInch: 18, defaultInch: 10),
        MeasurementFieldDef(key: 'gher', label: 'ঘের', minInch: 30, maxInch: 80, defaultInch: 52),
      ],
      styleChips: [
        'সামনে চেইন',
        'টিপ বোতাম',
        'পকেট সহ',
        'বেল্ট',
        'কফ হাতা',
        'রাবার হাতা',
        'অ্যাম্ব্রেলা ঘের',
        'আবায়া কাট',
        'হিজাব সহ',
      ],
    ),
  ];

  static GarmentTemplate byId(String id) {
    return all.firstWhere(
      (g) => g.id == id,
      orElse: () => all.first,
    );
  }
}
