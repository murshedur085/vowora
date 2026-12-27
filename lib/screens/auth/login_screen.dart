import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/studio_theme.dart';
import '../../core/theme/vowora_theme.dart';
import '../../core/utils/vowora_validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wedding_wizard_provider.dart';
import '../../providers/wedding_ecosystem_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/vowora_access_layout.dart';
import '../../widgets/support_card.dart';
import '../../widgets/vowora_button.dart';
import '../../widgets/vowora_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _rememberMe = false;
  bool _showSupportInfo = false;
  bool _isNavigating = false;
  bool _submittingCredentials = false;
  AuthProvider? _auth;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      _auth = authProvider;
      if (authProvider.savedEmail != null &&
          authProvider.savedEmail!.isNotEmpty) {
        _emailController.text = authProvider.savedEmail!;
        setState(() {
          _rememberMe = authProvider.rememberMe;
        });
      }
      authProvider.addListener(_onAuthChanged);
    });
  }

  void _onAuthChanged() {
    if (!mounted ||
        _isNavigating ||
        _submittingCredentials ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.needsMfaVerification || authProvider.isMfaPending) {
      _isNavigating = true;
      authProvider.removeListener(_onAuthChanged);
      Navigator.pushReplacementNamed(context, AppRoutes.mfaChallenge);
    } else if (authProvider.isAuthenticated) {
      _isNavigating = true;
      authProvider.removeListener(_onAuthChanged);
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    }
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuthChanged);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate() || _isNavigating) return;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final wizardProvider = Provider.of<WeddingWizardProvider>(
      context,
      listen: false,
    );
    final ecoProvider = Provider.of<WeddingEcosystemProvider>(
      context,
      listen: false,
    );

    _submittingCredentials = true;
    final success = await authProvider.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      rememberMe: _rememberMe,
    );
    _submittingCredentials = false;
    if (!mounted || _isNavigating) return;
    if (authProvider.needsMfaVerification || authProvider.isMfaPending) {
      _isNavigating = true;
      authProvider.removeListener(_onAuthChanged);
      Navigator.pushReplacementNamed(context, AppRoutes.mfaChallenge);
    } else if (success && authProvider.isAuthenticated) {
      _isNavigating = true;
      authProvider.removeListener(_onAuthChanged);
      wizardProvider.resetForNewUser();
      ecoProvider.clearSessionData();
      if (authProvider.userProfile != null) {
        await wizardProvider.loadUserWeddingFromSupabase(
          authProvider.userProfile!.id,
          ecoProvider: ecoProvider,
        );
      }
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } else if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authProvider.errorMessage ??
                'Sign in failed. Please check credentials.',
          ),
          backgroundColor: VoworaColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleOAuthLogin(OAuthProvider provider) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final wizardProvider = Provider.of<WeddingWizardProvider>(
      context,
      listen: false,
    );
    final ecoProvider = Provider.of<WeddingEcosystemProvider>(
      context,
      listen: false,
    );
    try {
      await authProvider.loginWithOAuth(provider);
      if (!mounted) return;
      if (authProvider.isAuthenticated) {
        wizardProvider.resetForNewUser();
        ecoProvider.clearSessionData();
        if (authProvider.userProfile != null) {
          await wizardProvider.loadUserWeddingFromSupabase(
            authProvider.userProfile!.id,
            ecoProvider: ecoProvider,
          );
        }
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
    } catch (e) {
      if (!mounted) return;
      _showOAuthInfoDialog(
        provider.name.toUpperCase()[0] + provider.name.substring(1),
        e.toString(),
      );
    }
  }

  void _showOAuthInfoDialog(String providerName, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: StudioTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: StudioTheme.accent.withValues(alpha: 0.3)),
        ),
        title: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: StudioTheme.accent),
            const SizedBox(width: 8),
            Text(
              '$providerName Sign-In',
              style: GoogleFonts.playfairDisplay(
                color: StudioTheme.ink,
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: Text(
          '$providerName sign-in is not configured yet. Please use email and password.',
          style: GoogleFonts.plusJakartaSans(
            color: StudioTheme.ink,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'OK',
              style: GoogleFonts.plusJakartaSans(
                color: StudioTheme.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleGuestLogin() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.continueAsGuest();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return VoworaAccessLayout(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: StudioTheme.card(),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back',
                  style: StudioTheme.heading(StudioTheme.ink),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sign in to continue planning your perfect day.',
                  style: GoogleFonts.plusJakartaSans(
                    color: StudioTheme.muted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),
                VoworaTextField(
                  controller: _emailController,
                  hintText: 'Email address',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: VoworaValidators.validateEmail,
                ),
                const SizedBox(height: 14),
                VoworaTextField(
                  controller: _passwordController,
                  hintText: 'Password',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  validator: VoworaValidators.validateLoginPassword,
                ),
                const SizedBox(height: 14),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _rememberMe,
                  onChanged: (value) =>
                      setState(() => _rememberMe = value ?? false),
                  title: Text(
                    'Remember me',
                    style: StudioTheme.body(StudioTheme.ink, size: 13),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.forgotPassword),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 22),
                VoworaPrimaryButton(
                  text: 'Continue',
                  isLoading: authProvider.isLoading,
                  onPressed: _handleLogin,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Container(height: 1, color: StudioTheme.muted),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'or continue with',
                        style: GoogleFonts.plusJakartaSans(
                          color: StudioTheme.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(height: 1, color: StudioTheme.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                VoworaSocialButton(
                  text: 'Continue with Google',
                  iconWidget: const Icon(
                    Icons.g_mobiledata_rounded,
                    color: StudioTheme.ink,
                    size: 26,
                  ),
                  onPressed: () => _handleOAuthLogin(OAuthProvider.google),
                ),
                const SizedBox(height: 10),
                VoworaSocialButton(
                  text: 'Continue with Apple',
                  iconWidget: const Icon(
                    Icons.apple,
                    color: StudioTheme.ink,
                    size: 22,
                  ),
                  onPressed: () => _handleOAuthLogin(OAuthProvider.apple),
                ),
                const SizedBox(height: 10),
                VoworaSocialButton(
                  text: 'Continue with Facebook',
                  iconWidget: const Icon(
                    Icons.facebook,
                    color: Color(0xFF1877F2),
                    size: 22,
                  ),
                  onPressed: () => _handleOAuthLogin(OAuthProvider.facebook),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      Text(
                        'New to Vowora? ',
                        style: GoogleFonts.plusJakartaSans(
                          color: StudioTheme.muted,
                          fontSize: 13,
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            Navigator.pushNamed(context, AppRoutes.signup),
                        child: Text(
                          'Create an account →',
                          style: GoogleFonts.plusJakartaSans(
                            color: StudioTheme.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                VoworaOutlinedButton(
                  text: 'Continue as Guest',
                  textColor: StudioTheme.accent,
                  borderColor: StudioTheme.border,
                  icon: Icons.person_outline_rounded,
                  showArrow: true,
                  onPressed: _handleGuestLogin,
                ),
                const SizedBox(height: 20),
                Center(
                  child: GestureDetector(
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.termsPrivacy),
                    child: Column(
                      children: [
                        Text(
                          'By continuing, you agree to our',
                          style: GoogleFonts.plusJakartaSans(
                            color: StudioTheme.muted,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          'Terms of Service & Privacy Policy',
                          style: GoogleFonts.plusJakartaSans(
                            color: StudioTheme.accent,
                            fontSize: 11,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: () =>
                setState(() => _showSupportInfo = !_showSupportInfo),
            icon: Icon(
              _showSupportInfo ? Icons.close : Icons.headset_mic_outlined,
              size: 18,
            ),
            label: Text(_showSupportInfo ? 'Hide Support' : 'Need Help?'),
          ),
        ),
        if (_showSupportInfo) ...[
          const SizedBox(height: 8),
          const SupportCard(isDark: false),
        ],
      ],
    );
  }
}
