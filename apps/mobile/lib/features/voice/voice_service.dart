// Future: lib/features/voice/voice_service.dart
// Add to pubspec: speech_to_text: ^6.6.0, flutter_tts: ^4.0.2

/*
class VoiceService {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  Future<void> startListening(Function(String text) onResult) async {
    final available = await _stt.initialize();
    if (!available) return;
    await _stt.listen(
      onResult: (r) { if (r.finalResult) onResult(r.recognizedWords); },
      listenFor: const Duration(seconds: 30),
      cancelOnError: true,
    );
  }

  Future<void> speak(String text) async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.9);
    await _tts.setVolume(1.0);
    await _tts.speak(text);
  }

  Future<void> stop() async {
    await _stt.stop();
    await _tts.stop();
  }
}
// Wire into ChatBloc as alternate input/output — no backend changes needed
*/