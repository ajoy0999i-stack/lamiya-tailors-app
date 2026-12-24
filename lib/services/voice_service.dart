import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceService {
  static final VoiceService instance = VoiceService._internal();
  VoiceService._internal();

  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;
  String? _preferredLocaleId;

  bool get isListening => _speech.isListening;
  String? get activeLocaleId => _preferredLocaleId;

  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String errorMessage)? onError,
  }) async {
    if (_initialized && _speech.isAvailable) {
      return true;
    }

    try {
      final available = await _speech.initialize(
        onStatus: onStatus,
        onError: (err) {
          onError?.call(_friendlyBanglaError(err.errorMsg));
        },
        debugLogging: kDebugMode,
      );
      _initialized = available;

      if (available) {
        final locales = await _speech.locales();
        _preferredLocaleId = _pickBengaliLocale(locales);
      }
      return available;
    } catch (e) {
      onError?.call('ভয়েস ইনপুট চালু করা যায়নি। মাইক্রোফোন পারমিশন দিন।');
      return false;
    }
  }

  String _pickBengaliLocale(List<LocaleName> locales) {
    final ids = locales.map((l) => l.localeId).toList();
    // Prefer Bangladesh Bengali first, then India Bengali, then any Bengali
    for (final candidate in ['bn_BD', 'bn-BD', 'bn_IN', 'bn-IN']) {
      final match = ids.firstWhere(
        (id) => id.toLowerCase() == candidate.toLowerCase(),
        orElse: () => '',
      );
      if (match.isNotEmpty) return match;
    }
    final anyBn = ids.firstWhere(
      (id) => id.toLowerCase().startsWith('bn'),
      orElse: () => '',
    );
    if (anyBn.isNotEmpty) return anyBn;
    return 'bn_BD';
  }

  Future<bool> startListening({
    required void Function(String recognizedText, bool isFinal) onResult,
    void Function(String status)? onStatus,
    void Function(String errorMessage)? onError,
  }) async {
    final ready = await initialize(onStatus: onStatus, onError: onError);
    if (!ready) {
      onError?.call(
        'এই ফোনে ভয়েস রিকগনিশন পাওয়া যায়নি। গুগল ভয়েস টাইপিং চালু আছে কিনা দেখুন।',
      );
      return false;
    }

    if (_speech.isListening) {
      await stopListening();
    }

    try {
      await _speech.listen(
        onResult: (result) {
          onResult(result.recognizedWords, result.finalResult);
        },
        listenOptions: SpeechListenOptions(
          localeId: _preferredLocaleId ?? 'bn_BD',
          listenFor: const Duration(seconds: 15),
          pauseFor: const Duration(seconds: 3),
          cancelOnError: true,
          partialResults: true,
        ),
      );
      return true;
    } catch (e) {
      onError?.call('শোনা শুরু করা যায়নি। আবার চেষ্টা করুন।');
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {}
  }

  String _friendlyBanglaError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('permission')) {
      return 'মাইক্রোফোন ব্যবহারের অনুমতি দিন।';
    }
    if (lower.contains('network')) {
      return 'ভয়েস বাংলায় বুঝতে ইন্টারনেট বা অফলাইন বাংলা ভয়েস প্যাক দরকার।';
    }
    if (lower.contains('no_match') || lower.contains('no match')) {
      return 'কথা পরিষ্কার শোনা যায়নি, আবার বলুন।';
    }
    if (lower.contains('timeout')) {
      return 'কোনো কথা শোনা যায়নি, আবার ট্যাপ করে বলুন।';
    }
    return 'ভয়েস ইনপুট সমস্যা হয়েছে। আবার চেষ্টা করুন।';
  }
}
