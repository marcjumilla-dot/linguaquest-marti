import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Offline-first Text-to-Speech abstraction using the OS native speech engine.
abstract class TtsService {
  Future<void> configure({required String locale, required double speechRate});
  Future<void> speak(String text, {bool slow = false});
  Future<void> stop();
}

class NativeTtsService implements TtsService {
  NativeTtsService() : _tts = FlutterTts();

  final FlutterTts _tts;
  String _locale = 'en-GB';
  double _baseRate = 0.48;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    await _tts.setLanguage(_locale);
    await _tts.setSpeechRate(_baseRate);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  @override
  Future<void> configure({
    required String locale,
    required double speechRate,
  }) async {
    _locale = locale;
    _baseRate = speechRate.clamp(0.30, 0.65);
    _initialized = true;
    await _tts.setLanguage(_locale);
    await _tts.setSpeechRate(_baseRate);
  }

  @override
  Future<void> speak(String text, {bool slow = false}) async {
    await _ensureInitialized();
    await _tts.stop();
    await _tts.setLanguage(_locale);
    final rate = slow ? (_baseRate * 0.72).clamp(0.25, 0.42) : _baseRate;
    await _tts.setSpeechRate(rate);
    await _tts.speak(text);
  }

  @override
  Future<void> stop() => _tts.stop();
}

/// Speech-to-Text abstraction preferring on-device recognition (cost 0 €,
/// privacy-preserving) with graceful fallback when microphone or on-device
/// recognition is unavailable.
abstract class SttService {
  Future<bool> initialize();
  bool get isAvailable;
  bool get isListening;
  Future<void> startListening({
    required String localeId,
    required void Function(String recognizedWords, bool isFinal) onResult,
  });
  Future<void> stopListening();
}

class NativeSttService implements SttService {
  NativeSttService() : _stt = SpeechToText();

  final SpeechToText _stt;
  bool _available = false;

  @override
  bool get isAvailable => _available;

  @override
  bool get isListening => _stt.isListening;

  @override
  Future<bool> initialize() async {
    try {
      _available = await _stt.initialize();
    } catch (_) {
      _available = false;
    }
    return _available;
  }

  @override
  Future<void> startListening({
    required String localeId,
    required void Function(String recognizedWords, bool isFinal) onResult,
  }) async {
    if (!_available) {
      final ok = await initialize();
      if (!ok) return;
    }
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        localeId: localeId.replaceAll('-', '_'),
        onDevice: true,
        partialResults: true,
        listenMode: ListenMode.confirmation,
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 3),
      ),
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
    );
  }

  @override
  Future<void> stopListening() async {
    if (_stt.isListening) {
      await _stt.stop();
    }
  }
}
