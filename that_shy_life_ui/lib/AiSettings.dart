import 'package:shared_preferences/shared_preferences.dart';
/// The user's opt-in for AI features such as title suggestions
///
/// Off by default: nothing is sent to the AI service until the user turns it
/// on in Settings. The choice is stored per device, not per account.

class AiSettings {
  static const String _key = 'ai_suggestions_enabled';
  static bool? _cached;

  static Future<bool> isEnabled() async{
    if(_cached != null) return _cached!;
    final prefs = await SharedPreferences.getInstance();
    _cached = prefs.getBool(_key) ?? false;
    return _cached!;
  }

  static Future<void> setEnabled(bool value) async{
    _cached = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}
