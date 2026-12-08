import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/providers/music_provider.dart';
import 'themed_background.dart';

class ProviderTokenCard extends StatefulWidget {
  const ProviderTokenCard({
    super.key,
    required this.title,
    required this.hintText,
    required this.brandColor,
    required this.enabled,
    required this.onToggleEnabled,
    required this.controller,
    required this.checking,
    required this.result,
    required this.onChanged,
    required this.onVerify,
    this.extraAction,
  });

  final String title;
  final String hintText;
  final Color brandColor;
  final bool enabled;
  final ValueChanged<bool> onToggleEnabled;
  final TextEditingController controller;
  final bool checking;
  final AuthCheckResult? result;
  final ValueChanged<String> onChanged;
  final VoidCallback onVerify;
  final Widget? extraAction;

  @override
  State<ProviderTokenCard> createState() => _ProviderTokenCardState();
}

class _ProviderTokenCardState extends State<ProviderTokenCard> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final res = widget.result;

    return ThemedCard(
      highlightBorder: widget.enabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: widget.brandColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.title,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Switch(
                value: widget.enabled,
                activeTrackColor: widget.brandColor.withValues(alpha: 0.45),
                thumbColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected) ? widget.brandColor : null,
                ),
                onChanged: widget.onToggleEnabled,
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: widget.controller,
            obscureText: _obscure,
            onChanged: widget.onChanged,
            decoration: InputDecoration(
              hintText: widget.hintText,
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.tonal(
                onPressed: widget.checking ? null : widget.onVerify,
                child: widget.checking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Проверить'),
              ),
              if (widget.extraAction != null) widget.extraAction!,
            ],
          ),
          const SizedBox(height: 8),
          if (res == null)
            Text(
              widget.enabled ? 'Источник включён' : 'Источник выключен',
              style: TextStyle(color: t.textSecondary, fontSize: 12),
            )
          else
            Row(
              children: [
                Icon(
                  res.isValid ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                  color: res.isValid ? t.success : t.danger,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    res.message,
                    style: TextStyle(
                      color: res.isValid ? t.success : t.danger,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
