import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/utils/keyboard.dart';
import 'package:skoolzstar/core/widgets/accent_title.dart';
import 'package:skoolzstar/core/widgets/app_form_field.dart';
import 'package:skoolzstar/core/widgets/primary_button.dart';
import 'package:skoolzstar/features/auth/cubit/code_login_cubit.dart';
import 'package:skoolzstar/features/auth/cubit/code_login_state.dart';

/// Second step of email sign-in: type the 6-digit code, or ask for another.
class CodeLoginForm extends StatefulWidget {
  const CodeLoginForm({super.key});

  @override
  State<CodeLoginForm> createState() => _CodeLoginFormState();
}

class _CodeLoginFormState extends State<CodeLoginForm> {
  static const _codeLength = 6;

  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.dismissKeyboard();
    context.read<CodeLoginCubit>().verify(_code.text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CodeLoginCubit, CodeLoginState>(
      listenWhen: (a, b) => a.codesSent != b.codesSent,
      listener: (_, _) => _code.clear(),
      builder: (context, state) {
        final cubit = context.read<CodeLoginCubit>();
        final canResend = !state.isBusy && state.resendIn == 0;
        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AccentTitle(
                'Check your ',
                'email.',
                style: AppTextStyles.displayLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              // Never confirms that the account exists.
              Text(
                'If an account exists for ${state.email ?? 'this email'}, we '
                'sent a 6-digit sign-in code. It expires in 10 minutes.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppFormField(
                label: 'Sign-in code',
                child: TextFormField(
                  controller: _code,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(_codeLength),
                  ],
                  onFieldSubmitted: (_) => _submit(),
                  validator: (v) => (v?.length ?? 0) == _codeLength
                      ? null
                      : 'Enter the 6-digit code',
                  style: AppTextStyles.titleLarge.copyWith(letterSpacing: 6),
                  decoration: const InputDecoration(hintText: '000000'),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              PrimaryButton(
                label: 'Sign in',
                isLoading: state.busy == CodeLoginBusy.verifying,
                onPressed: state.busy == CodeLoginBusy.requesting
                    ? null
                    : _submit,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: canResend ? cubit.resend : null,
                child: Text(
                  state.busy == CodeLoginBusy.requesting
                      ? 'Sending…'
                      : state.resendIn > 0
                      ? 'Resend code in ${state.resendIn}s'
                      : 'Resend code',
                  textAlign: TextAlign.center,
                ),
              ),
              TextButton(
                onPressed: state.isBusy ? null : cubit.back,
                child: const Text(
                  'Back to password sign-in',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
