import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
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

/// Sign up form. UI only in Step 2 (no real account is created).
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    setState(() => _showTermsError = !_acceptedTerms);
    if (!valid || !_acceptedTerms) return;

    setState(() => _loading = true);
    final error = await context
        .read<AuthService>()
        .signUp(_name.text, _email.text, _password.text);
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      showToast(error);
      return;
    }
    // Back to the first route: AuthGate now shows Home
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.welcome, (_) => false);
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
                    title: t('Create account'),
                    subtitle: t('Save your trips and preferences.'),
                  ),
                  Gap(AppSpacing.xl),
                  AppTextField(
                    label: t('Full name'),
                    hint: 'Goyush Garayev',
                    controller: _name,
                    validator: Validators.name,
                    textInputAction: TextInputAction.next,
                  ),
                  Gap(AppSpacing.lg),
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
                    hint: t('At least 6 characters'),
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
                  Gap(AppSpacing.md),
                  // Terms checkbox
                  InkWell(
                    onTap: () => setState(() {
                      _acceptedTerms = !_acceptedTerms;
                      if (_acceptedTerms) _showTermsError = false;
                    }),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _acceptedTerms,
                          activeColor: AppColors.primary,
                          visualDensity: VisualDensity.compact,
                          onChanged: (v) => setState(() {
                            _acceptedTerms = v ?? false;
                            if (_acceptedTerms) _showTermsError = false;
                          }),
                        ),
                        Expanded(
                          child: Text(t('I agree to the Terms and Privacy Policy'),
                              style: AppTextStyles.bodyMuted),
                        ),
                      ],
                    ),
                  ),
                  if (_showTermsError)
                    Padding(
                      padding: EdgeInsets.only(left: AppSpacing.md),
                      child: Text(t('Please accept the terms'),
                          style: AppTextStyles.small
                              .copyWith(color: AppColors.error)),
                    ),
                  Gap(AppSpacing.lg),
                  PrimaryButton(
                    label: _loading ? t('Creating account...') : t('Create account'),
                    onPressed: _loading ? null : _submit,
                  ),
                  Gap(AppSpacing.lg),
                  OrDivider(),
                  Gap(AppSpacing.lg),
                  SocialButtons(),
                  Gap(AppSpacing.lg),
                  Center(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(t('Already have an account? '),
                            style: AppTextStyles.bodyMuted),
                        GestureDetector(
                          onTap: () => Navigator.pushReplacementNamed(
                              context, AppRoutes.logIn),
                          child:
                              Text(t('Log in'), style: AppTextStyles.link),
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
