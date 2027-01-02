import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

///Dictation Only: the actual audio is never stored, the platform recognizer turns
///speech into text and we hand that text back through [startListening].
class SpeechService {
  final SpeechToText _speech = SpeechToText();
  bool _available = false;

  /// Called with the plugin's status strings ("listening", "notListening",
  /// "done"). This is set before calling [initialize]
  void Function(String status)? onStatus;

  ///Called with a short error message. This is set before calling [initialize]
  void Function(String message)? onError;

  /// True once [initialize] has succeeded on the device or browser
  bool get isAvailable => _available;
  bool get isListening => _speech.isListening;

  /// Prepares the recognizer and asks for the mic permission if needed.
  ///
  /// Returns false when speech recognition cannot be used.
  Future<bool> initialize() async {
    if (_available) return true;
    try {
      _available = await _speech.initialize(
        onStatus: (status) => onStatus?.call(status),
        onError: (SpeechRecognitionError e){
        onError?.call(e.errorMsg);
}
      );
    } catch (_) {
      _available = false;
    }
    return _available;
  }

  /// Starts listening and streams results to [onResult].
  ///
  /// IMPORTANT: 'words' is the whole phrase recognized so far in the listening
  /// session, not just the newest word. It keeps getting revised until 'isFinal' is
  /// true. Caller must replace the previous dictated chunk each time and never
  /// append to it , or the text will be duplicated.
  Future<void> startListening({
    required void Function(String words, bool isFinal) onResult,
    String? localeId,
  }) async {
    if (!_available) return;
    await _speech.listen(
      onResult: (SpeechRecognitionResult result){
            onResult(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
        localeId: localeId,
        listenFor: const Duration(minutes: 2),
        pauseFor: const Duration(seconds: 5),
      ),
    );
  }

  /// Stops listening but still delivers the final result for what was said
  Future<void> stop() => _speech.stop();

  /// Stops listening and throws away the in-progress result
  Future<void> cancel() => _speech.cancel();
}
