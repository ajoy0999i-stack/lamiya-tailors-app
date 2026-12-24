import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/bn_format.dart';
import '../core/constants.dart';
import '../models/order_model.dart';

class ReceiptShareService {
  static String buildSummaryText(OrderRecord order) {
    final buf = StringBuffer();
    buf.writeln('✂️ *${ShopInfo.name}*');
    buf.writeln(ShopInfo.address);
    buf.writeln('ফোন: ${ShopInfo.phoneDisplay}');
    buf.writeln('━━━━━━━━━━━━━━━━━━');
    buf.writeln('চালান নং: ${BnFormat.formatChallanNo(order.challanNo)}');
    buf.writeln('কাস্টমার: ${order.customerName}');
    if (order.customerPhone.isNotEmpty) {
      buf.writeln('মোবাইল: ${order.customerPhone}');
    }
    buf.writeln('অর্ডার তারিখ: ${BnFormat.formatDateShort(order.orderDate)}');
    buf.writeln('ডেলিভারি তারিখ: ${BnFormat.formatDateShort(order.deliveryDate)}');
    buf.writeln('━━━━━━━━━━━━━━━━━━');
    for (final item in order.items) {
      buf.writeln(
        '• ${item.title} (${BnFormat.formatQty(item.quantity)} ${item.unitLabel}) — ${BnFormat.formatTaka(item.lineTotal)}',
      );
    }
    buf.writeln('━━━━━━━━━━━━━━━━━━');
    buf.writeln('মোট বিল: ${BnFormat.formatTaka(order.totalAmount)}');
    buf.writeln('অগ্রিম জমা: ${BnFormat.formatTaka(order.advanceAmount)}');
    buf.writeln(
      order.isPaid
          ? 'অবস্থা: সম্পূর্ণ পরিশোধিত ✅'
          : 'বকেয়া: ${BnFormat.formatTaka(order.dueAmount)}',
    );
    buf.writeln('━━━━━━━━━━━━━━━━━━');
    buf.writeln('আমাদের সাথে থাকার জন্য ধন্যবাদ!');
    return buf.toString();
  }

  /// Renders a RepaintBoundary widget to a crisp high-res PNG file.
  static Future<File?> captureWidgetToPng(
    GlobalKey boundaryKey, {
    required int challanNo,
  }) async {
    try {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return null;

      final bytes = byteData.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, 'lamiya_challan_$challanNo.png'));
      await file.writeAsBytes(bytes, flush: true);
      return file;
    } catch (_) {
      return null;
    }
  }

  /// Shares the rendered Challan PNG image via Android share sheet (choose WhatsApp directly).
  static Future<bool> shareReceiptImage({
    required GlobalKey boundaryKey,
    required OrderRecord order,
  }) async {
    final file = await captureWidgetToPng(boundaryKey, challanNo: order.challanNo);
    if (file == null) return false;

    final text = buildSummaryText(order);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: text,
        subject: '${ShopInfo.name} - চালান নং ${BnFormat.formatChallanNo(order.challanNo)}',
      ),
    );
    return true;
  }

  /// Opens WhatsApp chat directly with the customer's number and pre-filled receipt summary text.
  static Future<bool> openWhatsAppChat(OrderRecord order) async {
    final waPhone = BnFormat.toWhatsAppPhone(order.customerPhone);
    final text = Uri.encodeComponent(buildSummaryText(order));
    final uri = waPhone.length >= 11
        ? Uri.parse('https://wa.me/$waPhone?text=$text')
        : Uri.parse('https://wa.me/?text=$text');
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> callPhone(String phone) async {
    final clean = BnFormat.normalizePhone(phone);
    if (clean.isEmpty) return false;
    final uri = Uri(scheme: 'tel', path: clean);
    try {
      return await launchUrl(uri);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openFacebook() async {
    final uri = Uri.parse(ShopInfo.facebookUrl);
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<void> shareBackupFile(File file) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        text: '${ShopInfo.name} — অফলাইন ব্যাকআপ ফাইল',
      ),
    );
  }
}
