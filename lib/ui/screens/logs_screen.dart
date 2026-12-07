import 'package:flutter/material.dart';
import '../../core/logger/app_logger.dart';
import '../../core/logger/log_exporter.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../widgets/themed_background.dart';

class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key});

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  bool _errorsOnly = false;

  Future<void> _copy() async {
    await LogExporter.copyToClipboard();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Журнал скопирован в буфер обмена')),
    );
  }

  Future<void> _export() async {
    try {
      final path = await LogExporter.exportLogFile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Файл экспортирован: $path')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка экспорта: $e')),
      );
    }
  }

  Color _lineColor(String line, AppThemeTokens t) {
    if (line.contains('[ERROR]')) return t.danger;
    if (line.contains('[WARN]')) return t.warning;
    if (line.contains('[DEBUG]')) return t.textSecondary;
    return t.textPrimary;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final logger = AppLogger.instance;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Журнал логов'),
        actions: [
          IconButton(
            tooltip: 'Скопировать',
            onPressed: _copy,
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            tooltip: 'Экспорт / Поделиться',
            onPressed: _export,
            icon: const Icon(Icons.ios_share_rounded),
          ),
          IconButton(
            tooltip: 'Очистить',
            onPressed: () => logger.clear(),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ThemedBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: logger,
            builder: (context, _) {
              final all = logger.lines;
              final visible = _errorsOnly
                  ? all
                      .where((l) => l.contains('[ERROR]') || l.contains('[WARN]'))
                      .toList()
                  : all;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('Только ошибки и предупреждения'),
                          selected: _errorsOnly,
                          onSelected: (v) => setState(() => _errorsOnly = v),
                        ),
                        const Spacer(),
                        Text(
                          'Строк: ${visible.length}',
                          style: TextStyle(color: t.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: ThemedCard(
                        padding: const EdgeInsets.all(12),
                        child: visible.isEmpty
                            ? Center(
                                child: Text(
                                  'Записей пока нет',
                                  style: TextStyle(color: t.textSecondary),
                                ),
                              )
                            : ListView.builder(
                                reverse: true,
                                itemCount: visible.length,
                                itemBuilder: (_, index) {
                                  final line = visible[visible.length - 1 - index];
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                    child: SelectableText(
                                      line,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12,
                                        color: _lineColor(line, t),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
