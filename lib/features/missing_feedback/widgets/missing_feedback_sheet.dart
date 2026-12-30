import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:skoolzstar/core/speech/dictation_controller.dart';
import 'package:skoolzstar/core/speech/dictation_scope.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/utils/keyboard.dart';
import 'package:skoolzstar/core/widgets/app_chip.dart';
import 'package:skoolzstar/core/widgets/app_form_field.dart';
import 'package:skoolzstar/core/widgets/app_sheet.dart';
import 'package:skoolzstar/core/widgets/avatar_circle.dart';
import 'package:skoolzstar/core/widgets/dictation_button.dart';
import 'package:skoolzstar/core/widgets/primary_button.dart';
import 'package:skoolzstar/data/models/missing_feedback.dart';
import 'package:skoolzstar/features/chat/widgets/feedback_guidelines.dart';

/// Sends the feedback; returns an error message, or `null` when it was sent.
typedef SendMissingFeedback =
    Future<String?> Function(String message, {required bool isPositive});

/// "Computer · 28 Dec 2026 · 15:22 – 20:22".
String missingFeedbackSessionLine(MissingFeedback item) => [
  item.sessionLabel,
  DateFormat('d MMM y').format(item.sessionDate),
  if (item.startTime.isNotEmpty && item.endTime.isNotEmpty)
    '${item.startTime} – ${item.endTime}',
].join(' · ');

/// Composer for one missing student. Stays open, with the text kept, until
/// [onSend] succeeds; then resolves to `true`.
Future<bool?> showMissingFeedbackSheet(
  BuildContext context, {
  required MissingFeedback item,
  required SendMissingFeedback onSend,
}) => showAppSheet<bool>(
  context,
  title: 'Send feedback',
  isScrollControlled: true,
  builder: (_) => _Body(item: item, onSend: onSend),
);

class _Body extends StatefulWidget {
  const _Body({required this.item, required this.onSend});

  final MissingFeedback item;
  final SendMissingFeedback onSend;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  /// Server limits for the message.
  static const _min = 2;
  static const _max = 1000;

  final _message = TextEditingController();
  DictationController? _dictation;
  bool _isPositive = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _message.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final engine = DictationScope.maybeOf(context);
    if (_dictation == null && engine != null) {
      _dictation = DictationController(engine: engine, text: _message);
    }
  }

  @override
  void dispose() {
    _message.removeListener(_refresh);
    _dictation?.dispose();
    _message.dispose();
    super.dispose();
  }

  String? get _problem => feedbackProblem(_message.text, minLength: _min);

  Future<void> _send() async {
    if (_sending) return;
    context.dismissKeyboard();
    setState(() {
      _sending = true;
      _error = null;
    });
    // Still listening: take what was heard so far.
    final dictation = _dictation;
    if (dictation != null && dictation.isBusy) {
      await dictation.stopAndSettle();
      if (!mounted) return;
    }
    final error = await widget.onSend(_message.text, isPositive: _isPositive);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _sending = false;
        _error = error;
      });
      return;
    }
    // Swiped away meanwhile: popping again would close the screen below.
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return PopScope(
      canPop: !_sending,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                AvatarCircle(
                  imageUrl: item.studentPhotoUrl,
                  name: item.studentName,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.studentName, style: AppTextStyles.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        missingFeedbackSessionLine(item),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppFormField(
              label: 'Tone',
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  AppChip(
                    label: 'Positive',
                    icon: Icons.thumb_up_rounded,
                    color: AppColors.success,
                    selected: _isPositive,
                    onTap: () => setState(() => _isPositive = true),
                  ),
                  AppChip(
                    label: 'Needs attention',
                    icon: Icons.priority_high_rounded,
                    color: AppColors.warning,
                    selected: !_isPositive,
                    onTap: () => setState(() => _isPositive = false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FeedbackGuidelines(controller: _message, maxLength: _max),
            const SizedBox(height: AppSpacing.sm),
            AppFormField(
              label: 'Message',
              required: true,
              error: _error,
              child: AppTextField(
                controller: _message,
                hint: 'Write a short note for the parent…',
                maxLines: 5,
                enabled: !_sending,
                inputFormatters: [LengthLimitingTextInputFormatter(_max)],
                suffix: _dictation == null
                    ? null
                    : DictationButton(controller: _dictation!),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Send to Parent',
              icon: Icons.send_rounded,
              isLoading: _sending,
              onPressed: _problem == null ? _send : null,
            ),
            AppFormHint(_problem),
          ],
        ),
      ),
    );
  }
}
