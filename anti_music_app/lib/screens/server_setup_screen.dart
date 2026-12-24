// ANTI MUSIC — Cross-platform music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/player_service.dart';
import '../services/subsonic_client.dart';
import '../widgets/animated_artwork_background.dart';

class ServerSetupScreen extends StatefulWidget {
  final PlayerService player;
  final VoidCallback? onConnected;

  const ServerSetupScreen({
    super.key,
    required this.player,
    this.onConnected,
  });

  @override
  State<ServerSetupScreen> createState() => _ServerSetupScreenState();
}

class _ServerSetupScreenState extends State<ServerSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _urlCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _obscure = true;
  bool _testing = false;
  bool _showServerForm = false;
  String? _status;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.player.serverConfig;
    if (existing != null && !existing.useDemoMode && !existing.useLocalMode) {
      _urlCtrl.text = existing.url;
      _userCtrl.text = existing.username;
      _showServerForm = true;
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _connectServer() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _testing = true;
      _status = null;
      _isError = false;
    });

    final cfg = ServerConfig(
      url: _urlCtrl.text.trim(),
      username: _userCtrl.text.trim(),
      password: _passCtrl.text,
    );
    final client = SubsonicClient(cfg);
    try {
      final serverInfo = await client.ping();
      await widget.player.setServer(cfg);
      if (mounted) {
        setState(() {
          _status = 'Connected to $serverInfo';
          _isError = false;
          _testing = false;
        });
        widget.onConnected?.call();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = '$e';
          _isError = true;
          _testing = false;
        });
      }
    } finally {
      client.dispose();
    }
  }

  Future<void> _useLocal() async {
    await widget.player.setServer(ServerConfig.local);
    widget.onConnected?.call();
  }

  Future<void> _useDemo() async {
    await widget.player.setServer(ServerConfig.demo);
    widget.onConnected?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09090D),
      body: AnimatedArtworkBackground(
        palette: const [
          Color(0xFFFA2D48),
          Color(0xFF6366F1),
          Color(0xFF09090D),
        ],
        animate: !widget.player.settings.reduceMotion,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: const Color(0xFF14141C).withValues(alpha: 0.86),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFA2D48), Color(0xFF9333EA)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.graphic_eq_rounded,
                            size: 36,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'ANTI MUSIC',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Play local audio files & YouTube embeds on Android & Windows — no server required.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.68),
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFA2D48),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        onPressed: _testing ? null : _useLocal,
                        icon: const Icon(Icons.folder_open_rounded),
                        label: const Text(
                          'Open Local Music & YouTube',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        onPressed: _testing ? null : _useDemo,
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: const Text('Explore Demo Library'),
                      ),
                      const SizedBox(height: 18),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () =>
                            setState(() => _showServerForm = !_showServerForm),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.dns_rounded,
                                size: 16,
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Optional: Connect Navidrome / OpenSubsonic',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.72),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                _showServerForm
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                size: 18,
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_showServerForm) ...[
                        const SizedBox(height: 12),
                        Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _urlCtrl,
                                keyboardType: TextInputType.url,
                                decoration: const InputDecoration(
                                  labelText: 'Server URL',
                                  hintText: 'https://music.example.com',
                                  prefixIcon: Icon(Icons.dns_rounded),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Enter your server URL'
                                        : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _userCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Username',
                                  prefixIcon: Icon(Icons.person_rounded),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Enter your username'
                                        : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passCtrl,
                                obscureText: _obscure,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_rounded),
                                  suffixIcon: IconButton(
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_rounded
                                          : Icons.visibility_off_rounded,
                                    ),
                                  ),
                                ),
                                validator: (v) => (v == null || v.isEmpty)
                                    ? 'Enter your password'
                                    : null,
                              ),
                              if (_status != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: (_isError
                                            ? const Color(0xFFEF4444)
                                            : const Color(0xFF22C55E))
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    _status!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _isError
                                          ? const Color(0xFFFCA5A5)
                                          : const Color(0xFF86EFAC),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                ),
                                onPressed: _testing ? null : _connectServer,
                                child: _testing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Connect Server'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
