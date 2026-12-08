import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/providers/music_provider.dart';
import '../../data/providers/qobuz/qobuz_provider.dart';

class QobuzLoginDialog extends StatefulWidget {
  const QobuzLoginDialog({super.key, required this.provider});

  final QobuzMusicProvider provider;

  static Future<AuthCheckResult?> show(
    BuildContext context,
    QobuzMusicProvider provider,
  ) {
    return showDialog<AuthCheckResult>(
      context: context,
      builder: (_) => QobuzLoginDialog(provider: provider),
    );
  }

  @override
  State<QobuzLoginDialog> createState() => _QobuzLoginDialogState();
}

class _QobuzLoginDialogState extends State<QobuzLoginDialog> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _hidePass = true;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await widget.provider.loginWithCredentials(
      _emailCtrl.text,
      _passCtrl.text,
    );
    if (!mounted) return;
    if (result.isValid) {
      Navigator.of(context).pop(result);
    } else {
      setState(() {
        _loading = false;
        _error = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return AlertDialog(
      title: const Text('Вход в Qobuz'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Пароль не сохраняется — приложение запросит и сохранит только user_auth_token.',
              style: TextStyle(color: t.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Qobuz'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _passCtrl,
              obscureText: _hidePass,
              onSubmitted: (_) => _loading ? null : _submit(),
              decoration: InputDecoration(
                labelText: 'Пароль',
                suffixIcon: IconButton(
                  icon: Icon(_hidePass ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _hidePass = !_hidePass),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: t.danger, fontSize: 12)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Войти'),
        ),
      ],
    );
  }
}
