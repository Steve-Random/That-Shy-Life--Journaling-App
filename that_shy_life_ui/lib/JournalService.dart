import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:that_shy_life_ui/LoginScreen.dart';
import 'app_theme.dart';
import 'JournalEntry.dart';
import 'package:flutter/foundation.dart';

/// Thrown when the backend rejects a request due to a missing expired,
/// or invalid JWT (HTTP 401). Callers should catch this and redirect
/// the user to [LoginScreen] rather than showing a generic error.
class SessionExpiredException implements Exception{}

/// Thrown when the backend can;t give AI suggestions right now: the user's
/// daily limit is used up (429), or the AI is not configured or is down (503).
/// [message] is already user friendly, Callers should carry on quietly and let
/// the user type their own title instead of showing an error.
class AiUnavailableException implements Exception{
  final String message;
  AiUnavailableException(this.message);
}

/// Handles all HTTP communication with the Spring Boot backend:
/// authentication (register/login), JWT token storage, and journal
/// entry CRUD operations.
///
/// Token persistence uses [SharedPreferences] with an in-memory cache
/// ([_cachedToken]) as a workaround for a Flutter web race condition
/// where SharedPreferences can return null immediately after a write.
class JournalService {
  static String? _cachedToken;

  /// Resolved at compile time via ' --dart-define=STAGING'; defaults to
  /// production if the flag isn't passed
  static String get baseUrl{
     const bool useStaging = bool.fromEnvironment('STAGING', defaultValue:  false);
      return useStaging
        ?'https://that-shy-life-journaling-app-staging.onrender.com'
          :'https://that-shy-life-journaling-app.onrender.com';
  }

  //Token Storage
  static Future<void> saveToken(String token) async {
    _cachedToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_token', token);
  }

  /// Cache-first lookup -- see class doc for why the in memory cache exists.
  static Future<String?> getToken() async {
    if( _cachedToken != null) return _cachedToken;
    final prefs = await SharedPreferences.getInstance();
    final token = await prefs.getString('jwt_token');
    _cachedToken = token;
    return token;
  }

  /// Clears both the in-memory and the stored token
  static Future<void> deleteToken() async {
    _cachedToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
  }

  /// Permanently deletes the signed-in account and all its entries. Returns false
  /// if the server couldn't delete it and throws [SessionExpiredException] on
  /// Http 401.
  static Future<bool> deleteAccount() async{
    final token = await getToken();
    final response = await http.delete(
      Uri.parse('$baseUrl/api/auth/account'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if(response.statusCode == 204){
      await deleteToken();
      return true;
    }
    if(response.statusCode == 401){
      throw SessionExpiredException();
    }
    return false;
  }

  //Authentication
  /// Returns 'false' on failure rather than throwing (unlike fetchEntries / saveEntry).
  static Future<bool> register(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if(response.statusCode == 200){
      final data = jsonDecode(response.body);
      await saveToken(data['token']);
      return true;
    }
    return false;
  }

  /// Same success/failure contract as [register].
  static Future<bool> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if(response.statusCode == 200){
      final data = jsonDecode(response.body);
      await saveToken(data['token']);
      return true;
    }
    return false;
  }


  //Entries

  //Fetching all entries from Java
  ///Throws [SessionExpiredException] when the stored auth token is missing, expired
  /// or rejected by the backend so callers can redirect to [LoginScreen] instead of
  /// showing a generic error.
static Future<List<JournalEntry>> fetchEntries() async{
    final token = await getToken();
  final response = await http.get(
      Uri.parse('$baseUrl/api/entries'),
    headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
    }
  );
  if(response.statusCode == 200){
    List<dynamic> body = json.decode(response.body);
    return body.map((item) => JournalEntry.fromJson(item)).toList();
  }else if(response.statusCode == 401){
    throw SessionExpiredException();
  }else{
    throw Exception('Failed to load entries');
  }
}

//Sending a new reflection to Java (POST...http.post())
  /// Throws [SessionExpiredException] on HTTP 401 (same pattern as [fetchEntries]).
Future<void> saveEntry(JournalEntry entry) async{
    final token = await getToken();
 final response =  await http.post(
    Uri.parse('$baseUrl/api/entries'),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    },
    body: jsonEncode(entry.toJson()),
  );
  if (response.statusCode == 401){
    throw SessionExpiredException();
  }else if ((response.statusCode != 200) && (response.statusCode != 201)){
    throw Exception("Failed to save entry");
  }
}
/// Asking the AI for title ideas returns the ideas for [content]. Throws
/// [SessionExpiredException] on HTTP 401 and [AiUnavailableException] on 429
/// and 503. The caller is responsible for checking the user's opt-in [AiSettings]
/// first, this method send the text unconditionally.
static Future<List<String>> suggestTitles(String content) async{
    final token = await getToken();
    final response = await http.post(Uri.parse("$baseUrl/api/ai/titles"),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    },
    body: jsonEncode({'content': content}),
  );

    if (response.statusCode == 200){
      final data = jsonDecode(response.body);
      return List<String>.from(data['titles']);
    } else if (response.statusCode == 429){
      throw AiUnavailableException(_errorFrom(response.body, "You've used today's title suggestions. Try again tomorrow"),
      );
    }else{
      throw AiUnavailableException(_errorFrom(response.body, 'Title suggestions are not available right now. You can type your own title.'),
      );
    }
}

/// Reads {"error": "..."} from a backend  reply, failing back if the body isn't
/// JSON (for example an error page from the hosting platform).
static String _errorFrom(String body, String fallback){
    try {
      final data = jsonDecode(body);
      return (data['error'] as String?) ??
  fallback;
    } catch(_){
      return fallback;
    }
}
}