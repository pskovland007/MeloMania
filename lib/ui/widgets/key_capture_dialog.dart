import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class KeyCaptureDialog extends StatefulWidget {
  const KeyCaptureDialog({super.key, required this.playerLabel});

  final String playerLabel;

  static Future<String?> show(BuildContext context, String playerLabel) {
    return showDialog<String>(
      context: context,
      builder: (_) => KeyCaptureDialog(playerLabel: playerLabel),
    );
  }

  @override
  State<KeyCaptureDialog> createState() => _KeyCaptureDialogState();
}

class _KeyCaptureDialogState extends State<KeyCaptureDialog> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          final label = event.logicalKey.keyLabel.trim();
          if (label.isNotEmpty) {
            Navigator.of(context).pop(label.toUpperCase());
          }
        }
      },
      child: AlertDialog(
        title: Text('Клавиша: ${widget.playerLabel}'),
        content: const Text('Нажмите любую клавишу на клавиатуре...'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
        ],
      ),
    );
  }
}
