import 'package:speech_to_text_/speech_recognition_error.dart';
import 'package:speech_to_text_/speech_recognition_result.dart';
import 'package:speech_to_text_/speech_to_text.dart';

///Dictation Only: the actual audio is never stored, the platform recognizer turns
///speech into text and we hand that text back through [startListening].
class Speechservice {}

Future<bool> initialize() async{}

Future<void> startListening({})