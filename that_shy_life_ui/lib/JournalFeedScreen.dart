import 'package:flutter/material.dart';
import 'package:that_shy_life_ui/LoginScreen.dart';
import 'package:that_shy_life_ui/SettingsScreen.dart';
import 'package:that_shy_life_ui/app_theme.dart';

import 'JournalDetailScreen.dart';
import 'JournalEntry.dart';
import 'JournalService.dart';
import 'NewEntryScreen.dart';
import 'SocialBatteryScreen.dart';

/// The main journal feed screen, showing all of the user's entries
/// in a scrollable list.
///
/// Redirects to [LoginScreen] automatically if the stored session
/// has expired (see [initState]).
class JournalFeedScreen extends StatefulWidget {
  const JournalFeedScreen({super.key});

  @override
  State<JournalFeedScreen> createState() => _JournalFeedScreenState();
}

class _JournalFeedScreenState extends State<JournalFeedScreen> {
  //final JournalService _journalService = JournalService();
  late Future<List<JournalEntry>> _future;

  /// Kicks off the initial entries fetch
  ///
  /// if the fetch falls with [SessionExpiredException], clears the
  /// navigation stack and redirects to [LoginScreen] instead of letting
  /// the error surface in the [FutureBuilder].
  @override
  void initState() {
    super.initState();
    _future = JournalService.fetchEntries().catchError((error){
      if (error is SessionExpiredException) {
        WidgetsBinding.instance.addPostFrameCallback((_){
          if (mounted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
            );
          }
      });
    }
    throw error; // rethrowing so FutureBuilder still resolves to an error state
  });
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          'That Shy Life',
          style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.5),
        ),
        centerTitle: true,
        backgroundColor: AppTheme.background,
        elevation: 1,
        scrolledUnderElevation: 0,

        leading: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              color: AppTheme.primary,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
            ),

            IconButton(
              icon: const Icon(Icons.battery_charging_full_rounded),
              color: AppTheme.primary,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SocialBatteryScreen(),
                  ),
                );
              },
            ),
          ],
        ),
        leadingWidth: 96,

        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            color: AppTheme.primary,
            onPressed: () {
              JournalService.deleteToken();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _future = JournalService.fetchEntries();
          });
          await _future;
        },

        child: Center(
          child: FutureBuilder<List<JournalEntry>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const CircularProgressIndicator();
              }
              if (snapshot.hasError) {
                return Text("Error: ${snapshot.error}");
              }
              final entries = snapshot.data ?? [];
              print('Entries count: ${entries.length}');
              return Container(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return _buildJournalCard(context, entry);
                  },
                ),
              );
            },
          ),
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const NewEntryScreen()),
          );
          if (result == true) {
            setState(() {
              _future = JournalService.fetchEntries();
            });
          }
        },
        icon: const Icon(Icons.edit_note),
        label: const Text('New Reflection'),
      ),
    );
  }
}

/// Builds a simple tappable card summarizing [entry], showing its
/// title, formatted date, and content preview. Tapping navigates to
/// [JournalDetailScreen]
Widget _buildJournalCard(BuildContext context, JournalEntry entry) {
  //Helper for a readable date display
  String formattedDate = "Unknown Date";
  if (entry.createdAt != null) {
    final DateTime date = entry.createdAt;
    final months = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];
    formattedDate = "${months[date.month - 1]} ${date.day}, ${date.year}";
  }
  return Padding(
    padding: const EdgeInsets.only(top: 16.0),
    child: Card(
      color: AppTheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppTheme.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => JournalDetailScreen(entry: entry),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      entry.microEntry ?? "Untitled Reflection",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formattedDate,
                    style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                entry.content ?? "No content recorded",
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: AppTheme.textDark,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
