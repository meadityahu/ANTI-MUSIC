// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'package:material_ui/material_ui.dart';

import 'screens/main_shell.dart';
import 'screens/server_setup_screen.dart';
import 'services/player_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.init();
  final player = PlayerService(
    storage: storage,
    initialServer: storage.loadServerConfig(),
    initialSettings: storage.loadSettings(),
  );
  runApp(AntiMusicApp(player: player));
}

class AntiMusicApp extends StatefulWidget {
  final PlayerService player;

  const AntiMusicApp({super.key, required this.player});

  @override
  State<AntiMusicApp> createState() => _AntiMusicAppState();
}

class _AntiMusicAppState extends State<AntiMusicApp> {
  @override
  void initState() {
    super.initState();
    widget.player.addListener(_onState);
  }

  @override
  void dispose() {
    widget.player.removeListener(_onState);
    widget.player.dispose();
    super.dispose();
  }

  void _onState() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFFA2D48),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFFFA2D48),
      surface: const Color(0xFF09090D),
    );

    return MaterialApp(
      title: 'ANTI MUSIC',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFF09090D),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.08),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          floatingLabelBehavior: FloatingLabelBehavior.auto,
          floatingLabelStyle: const TextStyle(
            color: Color(0xFFFA2D48),
            fontWeight: FontWeight.w600,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: Color(0xFFFA2D48),
              width: 1.5,
            ),
          ),
        ),
      ),
      home: widget.player.hasServer
          ? MainShell(player: widget.player)
          : ServerSetupScreen(player: widget.player),
    );
  }
}
