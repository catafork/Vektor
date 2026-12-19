import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Flat bottom question bar with #F4F4F5 input, camera icon, and #141414 Send button.
class PromptComposerBar extends StatefulWidget {
  final VektorController controller;

  const PromptComposerBar({super.key, required this.controller});

  @override
  State<PromptComposerBar> createState() => _PromptComposerBarState();
}

class _PromptComposerBarState extends State<PromptComposerBar>
    with SingleTickerProviderStateMixin {
  final _text = TextEditingController();
  late final AnimationController _pulse;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(_onTextChanged);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.controller.isProcessing) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant PromptComposerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    if (widget.controller.isProcessing) {
      if (!_pulse.isAnimating) {
        _pulse.repeat(reverse: true);
      }
    } else if (_pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  void _onTextChanged() {
    final next = _text.text.trim().isNotEmpty;
    if (next != _hasText) {
      setState(() => _hasText = next);
    }
  }

  @override
  void dispose() {
    _text.removeListener(_onTextChanged);
    _text.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isProcessing = widget.controller.isProcessing;
    _syncPulse();

    return Container(
      decoration: const BoxDecoration(
        color: VektorTheme.background,
        border: Border(top: BorderSide(color: VektorTheme.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
          child: Row(
            children: [
              IconButton(
                icon: Icon(
                  Icons.camera_alt_outlined,
                  color: isProcessing
                      ? VektorTheme.secondaryText.withValues(alpha: 0.4)
                      : VektorTheme.primaryText,
                  size: 21,
                ),
                tooltip: 'Camera',
                onPressed: isProcessing
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        widget.controller.submitImage(ImageSource.camera);
                      },
                constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                padding: EdgeInsets.zero,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  decoration: BoxDecoration(
                    color: VektorTheme.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _text,
                    enabled: !isProcessing,
                    style: VektorTheme.bodyText(size: 15),
                    maxLines: 3,
                    minLines: 1,
                    textInputAction: TextInputAction.send,
                    cursorColor: VektorTheme.vermilion,
                    decoration: InputDecoration(
                      hintText: isProcessing
                          ? widget.controller.statusMessage
                          : 'Type a math or physics problem...',
                      hintStyle: VektorTheme.mutedText(
                        size: 14,
                        color: isProcessing
                            ? VektorTheme.vermilion
                            : VektorTheme.secondaryText,
                      ),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _SendButton(
                enabled: _hasText && !isProcessing,
                isProcessing: isProcessing,
                pulse: _pulse,
                onPressed: _send,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _send() {
    if (widget.controller.isProcessing) return;
    final value = _text.text;
    if (value.trim().isEmpty) return;
    HapticFeedback.lightImpact();
    widget.controller.submitText(value);
    _text.clear();
  }
}

class _SendButton extends StatelessWidget {
  final bool enabled;
  final bool isProcessing;
  final Animation<double> pulse;
  final VoidCallback onPressed;

  const _SendButton({
    required this.enabled,
    required this.isProcessing,
    required this.pulse,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isProcessing ? 'Processing' : 'Send',
      child: SizedBox(
        width: 44,
        height: 44,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled ? onPressed : null,
          child: Center(
            child: AnimatedBuilder(
              animation: pulse,
              builder: (context, child) {
                final bg = isProcessing
                    ? VektorTheme.vermilion.withValues(alpha: 0.65 + 0.35 * pulse.value)
                    : enabled
                        ? VektorTheme.primaryText
                        : VektorTheme.primaryText.withValues(alpha: 0.25);
                return Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: child,
                );
              },
              child: isProcessing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.arrow_upward,
                      color: Colors.white,
                      size: 19,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
