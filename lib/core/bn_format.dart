class BnFormat {
  static const List<String> _enDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  static const List<String> _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  static const List<String> _bnMonths = [
    'জানুয়ারি',
    'ফেব্রুয়ারি',
    'মার্চ',
    'এপ্রিল',
    'মে',
    'জুন',
    'জুলাই',
    'আগস্ট',
    'সেপ্টেম্বর',
    'অক্টোবর',
    'নভেম্বর',
    'ডিসেম্বর',
  ];

  static const List<String> _bnWeekdays = [
    'সোমবার',
    'মঙ্গলবার',
    'বুধবার',
    'বৃহস্পতিবার',
    'শুক্রবার',
    'শনিবার',
    'রবিবার',
  ];

  static String toBanglaDigits(Object input) {
    String s = input.toString();
    for (int i = 0; i < 10; i++) {
      s = s.replaceAll(_enDigits[i], _bnDigits[i]);
    }
    return s;
  }

  static String toEnglishDigits(String input) {
    String s = input;
    for (int i = 0; i < 10; i++) {
      s = s.replaceAll(_bnDigits[i], _enDigits[i]);
    }
    return s;
  }

  /// Normalizes phone numbers for search & storage (strips spaces/dashes and converts Bangla digits to English)
  static String normalizePhone(String raw) {
    final en = toEnglishDigits(raw);
    return en.replaceAll(RegExp(r'[^0-9+]'), '');
  }

  /// Converts local BD phone (016...) to wa.me international format (88016...)
  static String toWhatsAppPhone(String raw) {
    String clean = normalizePhone(raw).replaceAll('+', '');
    if (clean.startsWith('880') && clean.length >= 13) {
      return clean;
    }
    if (clean.startsWith('01') && clean.length == 11) {
      return '88$clean';
    }
    if (clean.startsWith('1') && clean.length == 10) {
      return '880$clean';
    }
    return clean;
  }

  static String formatTaka(num amount, {bool withSymbol = true}) {
    final intValue = amount.round();
    final isNeg = intValue < 0;
    final digits = intValue.abs().toString();
    // South Asian grouping (e.g., 1,20,000) or clean digits
    String formatted;
    if (digits.length <= 3) {
      formatted = digits;
    } else {
      final last3 = digits.substring(digits.length - 3);
      String rest = digits.substring(0, digits.length - 3);
      final chunks = <String>[];
      while (rest.length > 2) {
        chunks.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) chunks.insert(0, rest);
      formatted = '${chunks.join(',')},$last3';
    }
    final bn = toBanglaDigits(formatted);
    final sign = isNeg ? '-' : '';
    return withSymbol ? '$sign$bn৳' : '$sign$bn';
  }

  static String formatQty(double qty) {
    if (qty == qty.roundToDouble()) {
      return toBanglaDigits(qty.toInt());
    }
    final str = qty.toStringAsFixed(1);
    return toBanglaDigits(str);
  }

  /// Converts inch decimals to tailoring-friendly Bengali fractions (e.g. 38.5 -> ৩৮½, 38.25 -> ৩৮¼)
  static String formatInch(double value) {
    final whole = value.floor();
    final frac = value - whole;
    String fracStr = '';
    if ((frac - 0.25).abs() < 0.05) {
      fracStr = '¼';
    } else if ((frac - 0.5).abs() < 0.05) {
      fracStr = '½';
    } else if ((frac - 0.75).abs() < 0.05) {
      fracStr = '¾';
    } else if (frac > 0.05) {
      return toBanglaDigits(value.toStringAsFixed(1));
    }
    return '${toBanglaDigits(whole)}$fracStr';
  }

  static String formatDateShort(DateTime dt) {
    final d = toBanglaDigits(dt.day.toString().padLeft(2, '0'));
    final m = toBanglaDigits(dt.month.toString().padLeft(2, '0'));
    final y = toBanglaDigits(dt.year);
    return '$d/$m/$y';
  }

  static String formatDateBangla(DateTime dt) {
    final d = toBanglaDigits(dt.day);
    final m = _bnMonths[dt.month - 1];
    final y = toBanglaDigits(dt.year);
    return '$d $m $y';
  }

  static String formatWeekday(DateTime dt) {
    return _bnWeekdays[dt.weekday - 1];
  }

  static String dateKey(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static String formatChallanNo(int challanNo) {
    return toBanglaDigits(challanNo);
  }
}
