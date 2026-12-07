import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../core/updater/release_info.dart';
import '../../core/updater/update_installer.dart';

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key, required this.release});

  final ReleaseInfo release;

  static Future<void> show(BuildContext context, ReleaseInfo release) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(release: release),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  final _installer = UpdateInstaller();
  bool _downloading = false;
  double _progress = 0.0;
  String? _error;

  Future<void> _startUpdate() async {
    setState(() {
      _downloading = true;
      _progress = 0.0;
      _error = null;
    });
    try {
      await _installer.downloadAndInstall(
        widget.release,
        onProgress: (value) {
          if (!mounted) return;
          setState(() => _progress = value);
        },
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = e.toString().replaceFirst('Bad state: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final notes = widget.release.notes.isEmpty
        ? 'Улучшения стабильности и новые функции.'
        : widget.release.notes;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.system_update_rounded, color: t.accentPrimary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Обновление v${widget.release.version}',
              style: TextStyle(color: t.textPrimary, fontSize: 18),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Текущая версия: v${AppConfig.appVersion}  →  Новая: v${widget.release.version}',
              style: TextStyle(color: t.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 180),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.bgPrimary.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: t.cardBorder),
              ),
              child: SingleChildScrollView(
                child: Text(
                  notes,
                  style: TextStyle(color: t.textPrimary, fontSize: 13, height: 1.4),
                ),
              ),
            ),
            if (_downloading) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                color: t.accentPrimary,
                backgroundColor: t.cardBorder,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 6),
              Text(
                'Загрузка: ${(_progress * 100).round()}%',
                style: TextStyle(color: t.textSecondary, fontSize: 12),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: t.danger, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (!_downloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Позже'),
          ),
        FilledButton(
          onPressed: _downloading ? null : _startUpdate,
          style: FilledButton.styleFrom(backgroundColor: t.accentPrimary),
          child: Text(
            _downloading ? 'Скачивание...' : 'Установить',
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
