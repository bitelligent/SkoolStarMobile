import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skoolzstar/core/utils/keyboard.dart';
import 'package:skoolzstar/core/utils/validators.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/theme/system_ui.dart';
import 'package:skoolzstar/core/widgets/app_form_field.dart';
import 'package:skoolzstar/core/widgets/brand_marks.dart';
import 'package:skoolzstar/core/widgets/primary_button.dart';
import 'package:skoolzstar/core/widgets/accent_title.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/features/auth/cubit/code_login_cubit.dart';
import 'package:skoolzstar/features/auth/cubit/code_login_state.dart';
import 'package:skoolzstar/features/auth/cubit/login_cubit.dart';
import 'package:skoolzstar/features/auth/cubit/login_state.dart';
import 'package:skoolzstar/features/auth/view/code_login_form.dart';
import 'package:skoolzstar/features/branding/brand_context.dart';
import 'package:skoolzstar/features/branding/cubit/brand_cubit.dart';
import 'package:skoolzstar/features/branding/widgets/brand_logo.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (ctx) => LoginCubit(ctx.read<AuthRepository>())),
        BlocProvider(
          create: (ctx) => CodeLoginCubit(ctx.read<AuthRepository>()),
        ),
      ],
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormFieldState<String>>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  /// Navy area below the status bar, and how far the card rides up into it.
  static const _heroBodyHeight = 266.0;
  static const _cardOverlap = 36.0;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit({String? contextKey}) {
    if (!_formKey.currentState!.validate()) return;
    context.dismissKeyboard();
    context.read<LoginCubit>().submit(
      email: _email.text,
      password: _password.text,
      contextKey: contextKey,
    );
  }

  /// Needs only the email, so the empty password is not flagged.
  void _requestCode() {
    if (!_emailKey.currentState!.validate()) return;
    context.dismissKeyboard();
    context.read<CodeLoginCubit>().requestCode(_email.text);
  }

  void _showError(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.viewPaddingOf(context);
    final topInset = insets.top;
    final bottomInset = insets.bottom;
    final heroHeight = topInset + _heroBodyHeight;

    return MultiBlocListener(
      listeners: [
        // Success needs no handling: the router sees the new session and
        // moves the user to the role list, teacher or parent module.
        BlocListener<LoginCubit, LoginState>(
          listener: (_, state) {
            if (state case LoginFailure(:final message)) _showError(message);
          },
        ),
        BlocListener<CodeLoginCubit, CodeLoginState>(
          listenWhen: (a, b) => a.error != b.error,
          listener: (_, state) {
            if (state.error case final message?) _showError(message);
          },
        ),
      ],
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppSystemUi.onDark,
        child: Scaffold(
          backgroundColor: AppColors.background,
          // The hero scrolls with the form, so the card always overlaps its
          // lower edge, whatever the screen height or keyboard state.
          body: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: heroHeight,
                  child: _HeroBackground(
                    padding: EdgeInsets.only(
                      top: topInset,
                      bottom: _cardOverlap,
                    ),
                  ),
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        heroHeight - _cardOverlap,
                        AppSpacing.xl,
                        bottomInset + AppSpacing.xxl,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildCard(),
                          const SizedBox(height: AppSpacing.xl),
                          Text(
                            'Trouble signing in? Contact your school '
                            'administrator.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          // A white-labelled app still credits the platform.
                          if (context.appName != BrandState.defaultAppName) ...[
                            const SizedBox(height: AppSpacing.xxxl),
                            Text(
                              'POWERED BY SKOOLZSTAR',
                              style: AppTextStyles.eyebrow.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    final onCodeStep = context.select(
      (CodeLoginCubit c) => c.state.email != null,
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
        // The only shadow in the design system.
        boxShadow: AppShadows.elevated,
      ),
      // System back leaves the code step instead of the app.
      child: PopScope(
        canPop: !onCodeStep,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.read<CodeLoginCubit>().back();
        },
        child: onCodeStep ? const CodeLoginForm() : _buildPasswordForm(),
      ),
    );
  }

  Widget _buildPasswordForm() {
    final loggingIn = context.select(
      (LoginCubit c) => c.state is LoginLoading,
    );
    final requestingCode = context.select((CodeLoginCubit c) => c.state.isBusy);
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AccentTitle(
              'Welcome ',
              'back.',
              style: AppTextStyles.displayLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Sign in to your ${context.appName} account.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppFormField(
              label: 'Email',
              child: _field(
                key: _emailKey,
                controller: _email,
                hint: 'you@school.com',
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: Validators.email,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppFormField(
              label: 'Password',
              child: _field(
                controller: _password,
                hint: 'Your password',
                obscure: _obscure,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Enter your password' : null,
                suffix: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.iconSubtle,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            PrimaryButton(
              label: 'Sign in',
              isLoading: loggingIn,
              onPressed: requestingCode ? null : _submit,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: loggingIn || requestingCode ? null : _requestCode,
              child: Text(
                requestingCode ? 'Sending code…' : 'Email me a sign-in code',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// `AppTextField` has no validator/autofill support, so the login form uses
  /// a `TextFormField`, styled by the app's input theme.
  Widget _field({
    Key? key,
    required TextEditingController controller,
    required String hint,
    required FormFieldValidator<String> validator,
    TextInputType? keyboardType,
    Iterable<String>? autofillHints,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    bool obscure = false,
    Widget? suffix,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      autofillHints: autofillHints,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      validator: validator,
      style: AppTextStyles.bodyLarge,
      // Fill, borders and hint style come from the app's input theme.
      decoration: InputDecoration(hintText: hint, suffixIcon: suffix),
    );
  }
}

/// Navy header with two faint gold rings and the brand block, centred in
/// the area the card leaves uncovered ([padding]).
class _HeroBackground extends StatelessWidget {
  const _HeroBackground({required this.padding});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final ring = context.brand.onPrimaryAccent.withValues(alpha: 0.22);
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight;
        return DecoratedBox(
          decoration: BoxDecoration(gradient: context.brand.gradient),
          child: ClipRect(
            child: Stack(
              children: [
                Positioned(
                  top: -h * 0.35,
                  left: -h * 0.15,
                  right: -h * 0.15,
                  child: _Ring(size: h * 1.3, color: ring),
                ),
                Positioned(
                  top: h * 0.05,
                  left: -h * 0.6,
                  child: _Ring(size: h * 1.6, color: ring),
                ),
                Padding(
                  padding: padding,
                  child: const Center(child: _Brand()),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: color),
    ),
  );
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final gold = context.brand.onPrimaryAccent;
    return Column(
      children: [
        const BrandLogo(size: 76),
        const SizedBox(height: AppSpacing.xl),
        Text(
          context.appName,
          textAlign: TextAlign.center,
          style: AppTextStyles.displayLarge.copyWith(
            color: Colors.white,
            fontSize: 36,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandStar(size: 10, color: gold),
            const SizedBox(width: AppSpacing.md),
            Text(
              'TEACHERS & PARENTS',
              style: AppTextStyles.eyebrow.copyWith(color: gold, fontSize: 12),
            ),
            const SizedBox(width: AppSpacing.md),
            BrandStar(size: 10, color: gold),
          ],
        ),
      ],
    );
  }
}
