import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../constants/app_constants.dart';
import '../services/sync_service.dart';

class CloudSyncCard extends StatefulWidget {
  final Future<void> Function() onSyncNow;

  const CloudSyncCard({
    super.key,
    required this.onSyncNow,
  });

  @override
  State<CloudSyncCard> createState() => _CloudSyncCardState();
}

class _CloudSyncCardState extends State<CloudSyncCard> {
  final SyncService _sync = SyncService.instance;
  final _urlController = TextEditingController();
  final _keyController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _showConfig = false;
  bool _isSignUp = false;
  bool _busy = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _loadSavedConfig();
  }

  Future<void> _loadSavedConfig() async {
    final config = await SupabaseConfig.load();
    if (!mounted) return;
    setState(() {
      _urlController.text = config.url;
      _keyController.text = config.anonKey;
      _showConfig = !config.isConfigured;
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    _keyController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _saveConfig() async {
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      await _sync.configureAndInitialize(
        url: _urlController.text,
        anonKey: _keyController.text,
      );
      if (mounted) {
        setState(() {
          _showConfig = false;
          _statusMessage = _sync.lastError ?? 'Supabase connected! You can now sign in.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitEmailAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.length < 6) {
      setState(() => _statusMessage = 'Enter a valid email and password (6+ chars).');
      return;
    }
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      if (_isSignUp) {
        final signedIn = await _sync.signUpWithEmail(email: email, password: password);
        if (signedIn) {
          await widget.onSyncNow();
          if (mounted) setState(() => _statusMessage = 'Account created & synced!');
        } else {
          if (mounted) {
            setState(() => _statusMessage = 'Check your email to confirm your account.');
          }
        }
      } else {
        await _sync.signInWithEmail(email: email, password: password);
        await widget.onSyncNow();
        if (mounted) setState(() => _statusMessage = 'Signed in & synced!');
      }
    } catch (_) {
      if (mounted) setState(() => _statusMessage = _sync.lastError ?? 'Authentication failed.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      await _sync.signInWithGoogle();
    } catch (_) {
      if (mounted) setState(() => _statusMessage = _sync.lastError ?? 'Google sign-in failed.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: _sync,
      builder: (context, _) {
        final user = _sync.currentUser;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppConstants.darkSurfaceAlt : AppConstants.lightSurfaceAlt,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        user != null ? Icons.cloud_done : Icons.cloud_outlined,
                        color: user != null ? AppConstants.primaryForest : Colors.grey,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Cloud Sync (Supabase)',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => setState(() => _showConfig = !_showConfig),
                    child: Text(_showConfig ? 'Hide Key' : 'Server'),
                  ),
                ],
              ),
              const Text(
                'Sync your Pomodoro timer, trees, coins & tasks with the Chrome Extension.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 10),

              if (_showConfig) ...[
                TextField(
                  controller: _urlController,
                  decoration: InputDecoration(
                    labelText: 'Supabase Project URL',
                    hintText: 'https://xxxx.supabase.co',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _keyController,
                  decoration: InputDecoration(
                    labelText: 'Supabase Anon Key',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _busy ? null : _saveConfig,
                    child: const Text('Connect Supabase'),
                  ),
                ),
                const SizedBox(height: 8),
              ],

              if (_sync.isInitialized && user == null) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.login, size: 18),
                    label: const Text('Continue with Google'),
                    onPressed: _busy ? null : _googleSignIn,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _busy ? null : _submitEmailAuth,
                        child: Text(_isSignUp ? 'Sign Up' : 'Sign In'),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _isSignUp = !_isSignUp),
                      child: Text(_isSignUp ? 'Have account?' : 'Create account'),
                    ),
                  ],
                ),
              ],

              if (user != null) ...[
                Text(
                  'Signed in as ${user.email ?? user.id}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                if (_sync.lastSyncedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Last synced at ${_formatTime(_sync.lastSyncedAt!)}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: _sync.isSyncing
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.sync, size: 16),
                        label: Text(_sync.isSyncing ? 'Syncing...' : 'Sync Now'),
                        onPressed: _sync.isSyncing ? null : widget.onSyncNow,
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _busy ? null : _sync.signOut,
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              ],

              if (_statusMessage != null || _sync.lastError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _statusMessage ?? _sync.lastError ?? '',
                  style: TextStyle(
                    fontSize: 11,
                    color: _sync.lastError != null ? AppConstants.errorRed : AppConstants.primaryForest,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
