import 'package:flutter/material.dart';
import 'package:that_shy_life_ui/JournalEntry.dart';
import 'package:that_shy_life_ui/JournalFeedScreen.dart';
import 'package:that_shy_life_ui/app_theme.dart';

import 'AiSettings.dart';
import 'JournalService.dart';
import 'LoginScreen.dart';
import 'SpeechService.dart';

//For New Entries/New Reflections
/// Screen for composing a new journal entry with a title, free-text
/// content, and a social battery reading (0-100) captured at write time.
class NewEntryScreen extends StatefulWidget {
  const NewEntryScreen({super.key});

  @override
  State<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<NewEntryScreen> {
  int _socialBattery = 50;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final SpeechService _speechService = SpeechService();
  bool _isListening = false;
  String _dictationPrefix = "";
  String _dictationSuffix = "";
  // latest phrase heard, used to detect when the recognizer starts over
  String _lastWords = "";
  // Prevents "done" and an error from both scheduling a restart
  bool _restartPending = false;
  bool _aiEnabled = false;
  bool _loadingTitles = false;
  List<String> _titleSuggestions = [];

  //Color helper
  Color _socialBatteryColor() {
    if (_socialBattery >= 65) return const Color(0xFF7FB5A8);
    if (_socialBattery >= 35) return const Color(0xFFD4A96A);
    return const Color(0xFFB08090);
  }

  @override
  void initState() {
    super.initState();
    _speechService.onStatus = _handleSpeechStatus;
    _speechService.onError = _handleSpeechError;
    _loadAiSetting();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Android ends sessions on its own so "done" triggers a restart.
  void _handleSpeechStatus(String status) {
    if (!mounted) return;
    if (status == 'done') _scheduleRestart();
  }

  /// Silence and busy errors restart quietly. Others turn dictation off.
  void _handleSpeechError(String message) {
    if (!mounted || !_isListening) return;
    const quietErrors = {
      'error_no_match',
      'error_speech_timeout',
      'error_busy',
    };
    if (quietErrors.contains(message)) {
      _scheduleRestart();
      return;
    }
    setState(() => _isListening = false);
    _showSnack('Voice typing hit a problem ($message). You can keep typing.');
  }

  /// Writes the recognized phrase between the text before and after the cursor.
  void _handleDictationResult(String words, bool isFinal) {
    if (words.isEmpty) return;

    // After a pause some recognizers start a new phrase. A sudden shorter result
    // means the previous phrase must be kept
    final newPhrase =
        words.length < _lastWords.length &&
        (words.split(' ').first.toLowerCase() !=
                _lastWords.split(' ').first.toLowerCase() ||
            words.length < _lastWords.length ~/ 2);
    if (newPhrase) {
      _dictationPrefix = '$_dictationPrefix$_lastWords ';
    }
    _lastWords = words;

    final caret = _dictationPrefix.length + words.length;
    _contentController.value = TextEditingValue(
      text: '$_dictationPrefix$words$_dictationSuffix',
      selection: TextSelection.collapsed(offset: caret),
    );
  }

  /// Mic button handler. [_isListening] records that the user wants dictation on,
  /// even while Android is between two sessions.
  Future<void> _toggleDictation() async {
    if (_isListening) {
      // Cleared before stop() so no restart is triggered.
      setState(() => _isListening = false);
      await _speechService.stop();
      return;
    }
    /* Initializing on first tap so the mic permission prompts when the user
    asks for voice and not when the screen opens*/
    final ready = await _speechService.initialize();
    if (!mounted) return;
    if (!ready) {
      _showSnack(
        "Voice typing isn't available here. Check the microphone permission",
      );
      return;
    }
    setState(() => _isListening = true);
    await _startSession();
  }

  /// Starts one listening session at the cursor, or at the end if the field
  /// has never been focused
  Future<void> _startSession() async {
    final text = _contentController.text;
    final selection = _contentController.selection;
    final cursor = selection.isValid ? selection.start : text.length;
    final before = text.substring(0, cursor);
    final after = text.substring(cursor);

    _dictationPrefix =
        (before.isNotEmpty && !before.endsWith(" ") && !before.endsWith("\n"))
        ? '$before '
        : before;
    _dictationSuffix =
        (after.isNotEmpty && !after.startsWith(" ") && !after.startsWith("\n"))
        ? ' $after'
        : after;
    _lastWords = "";

    try {
      await _speechService.startListening(onResult: _handleDictationResult);
    } catch (_) {
      if (mounted) {
        setState(() => _isListening = false);
        _showSnack("Could not start voice typing. You can keep typing.");
      }
    }
  }

  /// Waits briefly so Android can release the mic, then listens again if the user
  /// hasn't tapped stop.
  Future<void> _scheduleRestart() async {
    if (!_isListening || _restartPending) return;
    _restartPending = true;
    await Future.delayed(const Duration(milliseconds: 300));
    _restartPending = false;
    if (!mounted || !_isListening) return;
    await _startSession();
  }

  /// Reads the opt-in each time the screen opens, so a switch flipped in Settings
  /// takes effect on the next new entry
  Future<void> _loadAiSetting() async {
    final enabled = await AiSettings.isEnabled();
    if (mounted) {
      setState(() {
        _aiEnabled = enabled;
      });
    }
  }

  /// Asks the backend for title ideas based o the entry text typed so far.
  /// Failures never block writing: if the AI is unavailable the user just sees
  /// a short message and types their own title. A 401 sends them to
  /// [JournalFeedScreen] same as saving does.
  Future<void> _suggestTitles() async {
    final content = _contentController.text.trim();
    if (content.length < 100) {
      _showSnack("Write a little more first then ask for title ideas");
      return;
    }
    setState(() {
      _loadingTitles = true;
      _titleSuggestions = [];
    });

    try {
      final titles = await JournalService.suggestTitles(content);
      if (mounted) {
        setState(() {
          _titleSuggestions = titles;
        });
      }
    } on AiUnavailableException catch (e) {
      if (mounted) _showSnack(e.message);
    } /*on SessionExpiredException {
      if (mounted){
        Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
                builder: (_) => const JournalFeedScreen()),
            (route) => false,
        );
        }
      }*/ catch (_) {
      if (mounted) {
        _showSnack("Couldn't get title ideas. You can type your own.");
      }
    } finally {
      if (mounted) {
        setState(() {
          _loadingTitles = false;
        });
      }
    }
  }

  void _applyTitle(String title) {
    _titleController.text = title;
    setState(() {
      _titleSuggestions = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('New Reflection'),
        actions: [
          TextButton(
            //TODO: Fix "Note" below .
            /// Validates that title and content are non-empty, then saves the
            /// entry and pops back to [JournalFeedScreen] with 'true' (signals
            /// the feed to refresh).
            ///
            /// On [SessionExpiredException] (401), clears the navigation stack
            /// and redirects to [LoginScreen] via pushAndRemoveUntil -- same
            /// pattern as JournalFeedScreen, so the user can't navigate back
            /// into an expired session.
            ///
            /// Note: if title/content are empty, this silently does nothing --
            /// no error shown to the user. Also: no catch(e) for non-session
            /// errors (e.g. network failure), so those fail silently too.
            /// Both are known gaps, not yet fixed.
            onPressed: () async {
              if ((_titleController.text.isNotEmpty) &&
                  (_contentController.text.isNotEmpty)) {
                final newEntry = JournalEntry(
                  microEntry: _titleController.text,
                  content: _contentController.text,
                  createdAt: DateTime.now(),
                  socialBattery: _socialBattery,
                );
                try {
                  await JournalService().saveEntry(newEntry);
                  if (mounted) Navigator.pop(context, true);
                } on SessionExpiredException {
                  if (mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                }
              }
            },

            child: const Text(
              'Save',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              TextField(
                controller: _titleController,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                  hintText: 'Title',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: AppTheme.textMuted),
                ),
              ),

              if (_aiEnabled)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _loadingTitles ? null : _suggestTitles,
                    icon: _loadingTitles
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_outlined, size: 18),
                    label: Text(
                      _loadingTitles ? 'Thinking...' : 'Suggest Titles',
                    ),
                  ),
                ),

              if (_titleSuggestions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final title in _titleSuggestions)
                        ActionChip(
                          label: Text(title),
                          onPressed: () => _applyTitle(title),
                        ),
                    ],
                  ),
                ),

              const Divider(),

              //Social Battery Label
              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Social Battery',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textMuted,
                            letterSpacing: 0.3,
                          ),
                        ),
                        Text(
                          '$_socialBattery',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _socialBatteryColor(),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 6,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 10,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 20,
                        ),
                        activeTickMarkColor: _socialBatteryColor(),
                        inactiveTickMarkColor: AppTheme.border,
                        thumbColor: AppTheme.surface,
                        overlayColor: _socialBatteryColor().withValues(
                          alpha: 0.15,
                        ),
                      ),
                      child: Slider(
                        value: _socialBattery.toDouble(),
                        min: 0,
                        max: 100,
                        divisions: 100,
                        onChanged: (value) {
                          setState(() {
                            _socialBattery = value.toInt();
                          });
                        },
                      ),
                    ),

                    const SizedBox(height: 4),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Drained',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        Text(
                          'Recharged',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              Expanded(
                child: TextField(
                  controller: _contentController,
                  maxLines: null,
                  style: const TextStyle(fontSize: 18, height: 1.5),
                  decoration: const InputDecoration(
                    hintText: 'What is on your mind?',
                    border: InputBorder.none,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_isListening)
                    Text(
                      "Listening...",
                      style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    ),

                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _toggleDictation,
                    tooltip: _isListening ? 'Stop dictation' : 'Dictate',
                    icon: Icon(
                      _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _speechService.cancel();
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }
}
