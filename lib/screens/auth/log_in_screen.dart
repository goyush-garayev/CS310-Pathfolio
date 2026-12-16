import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/validators.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/common.dart';
import '../../widgets/app_toast.dart';
import '../../l10n/strings.dart';
import 'social_buttons.dart';

/// Log in form. UI only in Step 2.
class LogInScreen extends StatefulWidget {
  const LogInScreen({super.key});

  @override
  State<LogInScreen> createState() => _LogInScreenState();
}

class _LogInScreenState extends State<LogInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final error =
        await context.read<AuthService>().logIn(_email.text, _password.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showToast(error);
      return;
    }
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.welcome, (_) => false);
  }

  Future<void> _forgotPassword() async {
    if (Validators.email(_email.text) != null) {
      showToast(t('Write your email above first, then tap again.'));
      return;
    }
    final error =
        await context.read<AuthService>().resetPassword(_email.text);
    showToast(error ?? t('Reset link sent to {email}', {'email': _email.text.trim()}));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ResponsiveBody(
          child: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TopNav(),
                  Gap(AppSpacing.md),
                  ScreenHeader(
                    title: t('Welcome back'),
                    subtitle: t('Log in to see your saved trips.'),
                  ),
                  Gap(AppSpacing.xl),
                  AppTextField(
                    label: t('Email'),
                    hint: 'name@sabanciuniv.edu',
                    controller: _email,
                    validator: Validators.email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                  ),
                  Gap(AppSpacing.lg),
                  AppTextField(
                    label: t('Password'),
                    controller: _password,
                    validator: Validators.password,
                    obscureText: _hidePassword,
                    suffixIcon: IconButton(
                      icon: Icon(_hidePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _forgotPassword,
                      child: Text(t('Forgot password?'),
                          style: AppTextStyles.link),
                    ),
                  ),
                  Gap(AppSpacing.sm),
                  PrimaryButton(
                    label: _loading ? t('Logging in...') : t('Log in'),
                    onPressed: _loading ? null : _submit,
                  ),
                  Gap(AppSpacing.lg),
                  OrDivider(),
                  Gap(AppSpacing.lg),
                  SocialButtons(),
                  Gap(AppSpacing.xl),
                  Center(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(t('New to PathFolio? '),
                            style: AppTextStyles.bodyMuted),
                        GestureDetector(
                          onTap: () => Navigator.pushReplacementNamed(
                              context, AppRoutes.signUp),
                          child: Text(t('Sign up'),
                              style: AppTextStyles.link),
                        ),
                      ],
                    ),
                  ),
                  Gap(AppSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
