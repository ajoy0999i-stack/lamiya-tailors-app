import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../core/bn_format.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/order_model.dart';
import '../services/voice_service.dart';
import '../widgets/inch_measurement_pad.dart';
import 'customer_payment_screen.dart';

class MeasurementScreen extends StatefulWidget {
  final List<OrderItem> items;
  final Set<String> suggestedGarments;
  final Map<String, GarmentMeasurement>? initialMeasurements;
  final String? initialCustomerName;
  final String? initialCustomerPhone;
  final bool standaloneMode;

  const MeasurementScreen({
    super.key,
    required this.items,
    this.suggestedGarments = const {},
    this.initialMeasurements,
    this.initialCustomerName,
    this.initialCustomerPhone,
    this.standaloneMode = false,
  });

  @override
  State<MeasurementScreen> createState() => _MeasurementScreenState();
}

class _MeasurementScreenState extends State<MeasurementScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Map<String, GarmentMeasurement> _measurements = {};
  final Map<String, TextEditingController> _noteControllers = {};
  bool _listeningForNote = false;

  @override
  void initState() {
    super.initState();
    for (final g in MeasurementTemplates.all) {
      final existing = widget.initialMeasurements?[g.id];
      _measurements[g.id] = existing != null
          ? GarmentMeasurement(
              garmentId: g.id,
              values: Map<String, double>.from(existing.values),
              styleTags: List<String>.from(existing.styleTags),
              note: existing.note,
            )
          : GarmentMeasurement(garmentId: g.id, values: {}, styleTags: []);
      _noteControllers[g.id] = TextEditingController(text: _measurements[g.id]!.note);
    }

    int initialIndex = 0;
    if (widget.suggestedGarments.isNotEmpty) {
      final idx = MeasurementTemplates.all.indexWhere(
        (g) => widget.suggestedGarments.contains(g.id),
      );
      if (idx != -1) initialIndex = idx;
    }

    _tabController = TabController(
      length: MeasurementTemplates.all.length,
      vsync: this,
      initialIndex: initialIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final c in _noteControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  int _totalFieldsFilled() {
    return _measurements.values.fold(0, (sum, m) => sum + m.values.length);
  }

  Future<void> _openPad(GarmentTemplate garment, MeasurementFieldDef field) async {
    final current = _measurements[garment.id]!;
    final result = await showInchMeasurementPad(
      context,
      garmentLabel: garment.label,
      field: field,
      currentValue: current.values[field.key],
    );
    if (result == null) return;
    setState(() {
      final updatedValues = Map<String, double>.from(current.values);
      if (result < 0) {
        updatedValues.remove(field.key);
      } else {
        updatedValues[field.key] = result;
      }
      _measurements[garment.id] = current.copyWith(values: updatedValues);
    });
  }

  void _toggleStyleTag(String garmentId, String tag) {
    HapticFeedback.selectionClick();
    setState(() {
      final current = _measurements[garmentId]!;
      final tags = List<String>.from(current.styleTags);
      if (tags.contains(tag)) {
        tags.remove(tag);
      } else {
        tags.add(tag);
      }
      _measurements[garmentId] = current.copyWith(styleTags: tags);
    });
  }

  Future<void> _toggleVoiceNote(String garmentId) async {
    if (_listeningForNote) {
      await VoiceService.instance.stopListening();
      setState(() => _listeningForNote = false);
      return;
    }
    setState(() => _listeningForNote = true);
    await VoiceService.instance.startListening(
      onResult: (text, isFinal) {
        if (!mounted) return;
        _noteControllers[garmentId]!.text = text;
        _measurements[garmentId] = _measurements[garmentId]!.copyWith(note: text);
        if (isFinal) {
          setState(() => _listeningForNote = false);
        }
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _listeningForNote = false);
        }
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() => _listeningForNote = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
        );
      },
    );
  }

  void _clearGarment(String garmentId) {
    setState(() {
      _measurements[garmentId] = GarmentMeasurement(garmentId: garmentId, values: {}, styleTags: []);
      _noteControllers[garmentId]!.clear();
    });
  }

  Future<void> _goNext() async {
    // Sync notes from controllers
    final cleaned = <String, GarmentMeasurement>{};
    _measurements.forEach((id, m) {
      final synced = m.copyWith(note: _noteControllers[id]?.text.trim() ?? '');
      if (!synced.isEmpty) cleaned[id] = synced;
    });

    if (widget.standaloneMode) {
      Navigator.pop(context, cleaned);
      return;
    }

    final savedOrder = await Navigator.push<OrderRecord>(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerPaymentScreen(
          items: widget.items,
          measurements: cleaned,
          initialCustomerName: widget.initialCustomerName,
          initialCustomerPhone: widget.initialCustomerPhone,
        ),
      ),
    );
    if (savedOrder != null && mounted) {
      Navigator.pop(context, savedOrder);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filledCount = _totalFieldsFilled();

    return Scaffold(
      appBar: AppBar(
        title: const Text('মাপ খাতা (ইঞ্চি)'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: const Color(0xFFFDE68A),
          indicatorWeight: 4,
          labelColor: Colors.white,
          unselectedLabelColor: const Color(0xFFCDE7DF),
          labelStyle: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
          tabs: MeasurementTemplates.all.map((g) {
            final count = _measurements[g.id]?.values.length ?? 0;
            final isSuggested = widget.suggestedGarments.contains(g.id);
            return Tab(
              height: 52,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(g.label),
                  if (count > 0) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDE68A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        BnFormat.toBanglaDigits(count),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ] else if (isSuggested) ...[
                    const SizedBox(width: 4),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFDE68A),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: MeasurementTemplates.all.map((garment) {
          final meas = _measurements[garment.id]!;
          final hasAny = !meas.isEmpty || _noteControllers[garment.id]!.text.isNotEmpty;

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            children: [
              // Garment banner + clear button
              Row(
                children: [
                  Icon(garment.icon, color: AppColors.primary, size: 28),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${garment.label}-এর মাপ (ঘরে ট্যাপ করুন)',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (hasAny)
                    TextButton.icon(
                      onPressed: () => _clearGarment(garment.id),
                      icon: const Icon(Icons.clear_all_rounded, color: AppColors.danger),
                      label: const Text(
                        'মুছুন',
                        style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // Big tap-to-select measurement chips grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.05,
                ),
                itemCount: garment.fields.length,
                itemBuilder: (ctx, i) {
                  final field = garment.fields[i];
                  final val = meas.values[field.key];
                  final isFilled = val != null;

                  return Material(
                    color: isFilled ? AppColors.primaryLight : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () => _openPad(garment, field),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isFilled ? AppColors.primary : AppColors.borderStrong,
                            width: isFilled ? 2.2 : 1.3,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    field.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: isFilled ? AppColors.primaryDark : AppColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    isFilled ? '${BnFormat.formatInch(val)} ইঞ্চি' : 'ট্যাপ করুন',
                                    style: TextStyle(
                                      fontSize: isFilled ? 20 : 14,
                                      fontWeight: FontWeight.w700,
                                      color: isFilled ? AppColors.primary : AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isFilled ? Icons.edit_rounded : Icons.add_circle_outline_rounded,
                              color: isFilled ? AppColors.primary : AppColors.textMuted,
                              size: 22,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 18),
              // Quick design / style chips
              const Text(
                'ডিজাইন / সেলাইয়ের ধরন (ট্যাপ করে নির্বাচন)',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: garment.styleChips.map((tag) {
                  final selected = meas.styleTags.contains(tag);
                  return FilterChip(
                    label: Text(
                      tag,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    selected: selected,
                    showCheckmark: false,
                    backgroundColor: Colors.white,
                    selectedColor: AppColors.retail,
                    side: BorderSide(
                      color: selected ? AppColors.retail : AppColors.borderStrong,
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    onSelected: (_) => _toggleStyleTag(garment.id, tag),
                  );
                }).toList(),
              ),

              const SizedBox(height: 16),
              // Optional note with voice button
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _noteControllers[garment.id],
                      style: const TextStyle(fontSize: 17),
                      decoration: InputDecoration(
                        labelText: '${garment.label} সম্পর্কে বিশেষ নোট (ঐচ্ছিক)',
                        hintText: 'যেমন: গলা একটু বড়, সাইডে ফিতা',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: _listeningForNote ? AppColors.danger : AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () => _toggleVoiceNote(garment.id),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        child: Icon(
                          _listeningForNote ? Icons.stop_rounded : Icons.mic_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        }).toList(),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          14 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            if (!widget.standaloneMode && filledCount == 0)
              Expanded(
                flex: 3,
                child: OutlinedButton(
                  onPressed: _goNext,
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
                  child: const Text('মাপ ছাড়া যান', style: TextStyle(fontSize: 16)),
                ),
              ),
            if (!widget.standaloneMode && filledCount == 0) const SizedBox(width: 10),
            Expanded(
              flex: 5,
              child: ElevatedButton.icon(
                onPressed: _goNext,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded, size: 24),
                label: Text(
                  widget.standaloneMode
                      ? 'মাপ সংরক্ষণ করুন'
                      : (filledCount > 0
                          ? 'পরবর্তী (${BnFormat.toBanglaDigits(filledCount)}টি মাপ)'
                          : 'কাস্টমার ও পেমেন্ট'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 56)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
