import 'dart:async';

import 'package:flutter/material.dart';
import 'package:skoolzstar/core/speech/dictation_controller.dart';
import 'package:skoolzstar/core/speech/dictation_scope.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/widgets/dictation_button.dart';

/// Inline reply input used at the bottom of an expanded feedback topic.
/// Owns its own `TextEditingController` so each tile has independent
/// draft state and losing focus doesn't blow it away.
class FeedbackComposer extends StatefulWidget {
  const FeedbackComposer({
    required this.onSend,
    required this.enabled,
    this.hint = 'Reply to parent…',
    this.minLength = 1,
    this.maxLength = 1000,
    super.key,
  });

  final Future<bool> Function(String text) onSend;
  final bool enabled;
  final String hint;

  /// Server limits for one message.
  final int minLength;
  final int maxLength;

  @override
  State<FeedbackComposer> createState() => _FeedbackComposerState();
}

class _FeedbackComposerState extends State<FeedbackComposer> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _canSend = false;
  Timer? _revealTimer;

  DictationController? _dictation;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncCanSend);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final engine = DictationScope.maybeOf(context);
    if (_dictation == null && engine != null) {
      _dictation = DictationController(engine: engine, text: _controller)
        ..addListener(_onDictationChanged);
    }
  }

  void _onDictationChanged() {
    if (mounted) setState(() {});
  }

  void _syncCanSend() {
    final can = _controller.text.trim().length >= widget.minLength;
    if (can != _canSend) setState(() => _canSend = can);
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    _dictation
      ?..removeListener(_onDictationChanged)
      ..dispose();
    _controller
      ..removeListener(_syncCanSend)
      ..dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!widget.enabled || !_canSend) return;
    // Sending while still listening: take what was heard so far.
    final dictation = _dictation;
    if (dictation != null && dictation.isBusy) await dictation.stopAndSettle();
    if (!mounted) return;
    final text = _controller.text;
    final ok = await widget.onSend(text);
    if (!mounted) return;
    if (ok) {
      _controller.clear();
      _focus.requestFocus();
      _revealAfterSend();
    }
  }

  /// The sent bubble pushes this field down, behind the keyboard. Scrolls it
  /// back into view once the card has finished growing.
  void _revealAfterSend() {
    _revealTimer?.cancel();
    _revealTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted || !_focus.hasFocus) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final disabled = !widget.enabled;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              enabled: !disabled,
              minLines: 1,
              maxLines: 5,
              maxLength: widget.maxLength,
              buildCounter:
                  (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) => null,
              textInputAction: TextInputAction.newline,
              textCapitalization: TextCapitalization.sentences,
              style: AppTextStyles.bodyMedium,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                // Bare field inside its own container: opt out of the themed
                // fill and outline.
                filled: false,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 10,
                ),
                hintText: _dictation?.isListening ?? false
                    ? 'Listening…'
                    : widget.hint,
                hintStyle: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          ),
          if (_dictation != null && widget.enabled)
            DictationButton(controller: _dictation!),
          _SendButton(
            enabled: widget.enabled && _canSend,
            onTap: _submit,
          ),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(left: 4),
      decoration: BoxDecoration(
        gradient: enabled ? context.brand.gradient : null,
        color: enabled ? null : AppColors.surfaceMuted,
        shape: BoxShape.circle,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: enabled ? onTap : null,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(
              Icons.send_rounded,
              size: 18,
              color: enabled ? Colors.white : AppColors.iconSubtle,
            ),
          ),
        ),
      ),
    );
  }
}
