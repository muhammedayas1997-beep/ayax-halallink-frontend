import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'feed_screen.dart';

class LoginScreen extends StatefulWidget {
  final String apiBaseUrl;
  final VoidCallback? onRegisterTap;

  const LoginScreen({
    super.key,
    this.apiBaseUrl = const String.fromEnvironment(
      'JALIQ_API_URL',
      defaultValue: 'https://jaliq-backend.onrender.com',
    ),
    this.onRegisterTap,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _loadSavedEmail();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String get _cleanBaseUrl {
    final trimmed = widget.apiBaseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Future<void> _loadSavedEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = (prefs.getString('jaliq_device_email') ?? '').trim();
      if (savedEmail.isNotEmpty && _emailController.text.isEmpty && mounted) {
        setState(() => _emailController.text = savedEmail);
      }
    } catch (_) {}
  }

  Future<void> _persistSession({
    required String email,
    required String token,
    required Map<String, dynamic> data,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> userObj = (data['user'] is Map<String, dynamic>)
        ? Map<String, dynamic>.from(data['user'] as Map<String, dynamic>)
        : <String, dynamic>{};

    final role = (data['role'] ?? userObj['role'] ?? 'user').toString().trim();
    final userId =
        (userObj['id'] ?? userObj['_id'] ?? data['userId'] ?? data['id'] ?? '')
            .toString()
            .trim();
    final fullName = (userObj['fullName'] ??
            userObj['name'] ??
            data['fullName'] ??
            data['name'] ??
            '')
        .toString()
        .trim();
    final gender =
        (userObj['gender'] ?? data['gender'] ?? '').toString().trim();
    final country = (userObj['country'] ?? data['country'] ?? 'Nigeria')
        .toString()
        .trim();
    final avatar = (userObj['avatar'] ??
            userObj['photoUrl'] ??
            data['avatar'] ??
            '')
        .toString()
        .trim();

    final rawPts = userObj['points'] ??
        userObj['pointsBalance'] ??
        data['points'] ??
        data['pointsBalance'];
    final int? parsedPts =
        rawPts is int ? rawPts : int.tryParse(rawPts?.toString() ?? '');

    await prefs.setString('auth_token', token);
    await prefs.setString('jaliq_token', token);
    await prefs.setString('user_role', role.isEmpty ? 'user' : role);
    await prefs.setString('jaliq_device_email', email);

    if (userId.isNotEmpty) {
      await prefs.setString('jaliq_user_id', userId);
    }
    if (fullName.isNotEmpty) {
      await prefs.setString('jaliq_user_name', fullName);
    }
    if (gender.isNotEmpty) {
      await prefs.setString('jaliq_user_gender', gender);
    }
    if (country.isNotEmpty) {
      await prefs.setString('jaliq_user_country', country);
    }
    if (avatar.isNotEmpty) {
      await prefs.setString('jaliq_user_avatar', avatar);
    }
    if (parsedPts != null && parsedPts >= 0) {
      await prefs.setInt('jaliq_points_balance', parsedPts);
      await prefs.setInt('jaliq_live_points', parsedPts);
    }
  }

  Future<void> _loginUser() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;

    setState(() => _isLoading = true);

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final response = await http
          .post(
            Uri.parse('$_cleanBaseUrl/api/auth/login'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 20));

      Map<String, dynamic> data = {};
      if (response.body.isNotEmpty) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            data = decoded;
          }
        } catch (_) {}
      }

      final token =
          (data['token'] ?? data['accessToken'] ?? '').toString().trim();

      if (response.statusCode == 200 && token.isNotEmpty) {
        await _persistSession(email: email, token: token, data: data);

        final role = (data['role'] ??
                (data['user'] is Map ? (data['user'] as Map)['role'] : null) ??
                'user')
            .toString()
            .toLowerCase();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login successful! Welcome back.')),
        );

        if (role == 'admin') {
          Navigator.pushReplacementNamed(context, '/admin_dashboard');
        } else {
          final userObj = (data['user'] is Map<String, dynamic>)
              ? Map<String, dynamic>.from(data['user'] as Map<String, dynamic>)
              : <String, dynamic>{};
          final userId = (userObj['id'] ??
                  userObj['_id'] ??
                  data['userId'] ??
                  data['id'] ??
                  email.split('@').first)
              .toString();
          final userName = (userObj['fullName'] ??
                  userObj['name'] ??
                  data['fullName'] ??
                  data['name'] ??
                  'Jaliq Nikah Member')
              .toString();
          final gender =
              (userObj['gender'] ?? data['gender'] ?? '').toString();
          final country =
              (userObj['country'] ?? data['country'] ?? 'Nigeria').toString();
          final avatar =
              (userObj['avatar'] ?? userObj['photoUrl'] ?? data['avatar'])
                  ?.toString();

          try {
            Navigator.pushReplacementNamed(context, '/home');
          } catch (_) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => FeedScreen(
                  currentUserId: userId,
                  currentUserName: userName,
                  currentUserGender: gender,
                  currentUserCountry: country,
                  currentUserAvatar: avatar,
                  authToken: token,
                  apiBaseUrl: _cleanBaseUrl,
                ),
              ),
            );
          }
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (data['error'] ??
                      data['message'] ??
                      'Login failed. Please check your credentials.')
                  .toString(),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Server connection error. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetEmailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    final resetCodeController = TextEditingController();
    final newPasswordController = TextEditingController();

    bool isSubmitting = false;
    bool codeSentStep = false;
    String? feedbackText;
    bool isSuccessFeedback = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: !isSubmitting,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> sendResetCode() async {
            final email = resetEmailController.text.trim();
            if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
              setDialogState(() {
                isSuccessFeedback = false;
                feedbackText = 'Please enter a valid email address.';
              });
              return;
            }

            setDialogState(() {
              isSubmitting = true;
              feedbackText = null;
            });

            try {
              final response = await http
                  .post(
                    Uri.parse('$_cleanBaseUrl/api/auth/forgot-password'),
                    headers: const {'Content-Type': 'application/json'},
                    body: jsonEncode({'email': email}),
                  )
                  .timeout(const Duration(seconds: 20));

              Map<String, dynamic> data = {};
              if (response.body.isNotEmpty) {
                try {
                  final decoded = jsonDecode(response.body);
                  if (decoded is Map<String, dynamic>) {
                    data = decoded;
                  }
                } catch (_) {}
              }

              if (!context.mounted) return;

              if (response.statusCode == 200 || response.statusCode == 201) {
                setDialogState(() {
                  isSubmitting = false;
                  codeSentStep = true;
                  isSuccessFeedback = true;
                  feedbackText = (data['message'] ??
                          'Reset code sent to $email. Enter the code and your new password below.')
                      .toString();
                });
              } else {
                setDialogState(() {
                  isSubmitting = false;
                  isSuccessFeedback = false;
                  feedbackText = (data['error'] ??
                          data['message'] ??
                          'Unable to send reset code.')
                      .toString();
                });
              }
            } catch (_) {
              if (!context.mounted) return;
              setDialogState(() {
                isSubmitting = false;
                isSuccessFeedback = false;
                feedbackText =
                    'Server connection error. Please try again.';
              });
            }
          }

          Future<void> confirmResetPassword() async {
            final email = resetEmailController.text.trim();
            final code = resetCodeController.text.trim();
            final newPassword = newPasswordController.text;

            if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
              setDialogState(() {
                isSuccessFeedback = false;
                feedbackText = 'Please enter a valid email address.';
              });
              return;
            }
            if (code.isEmpty) {
              setDialogState(() {
                isSuccessFeedback = false;
                feedbackText = 'Please enter the reset code sent to your email.';
              });
              return;
            }
            if (newPassword.length < 6) {
              setDialogState(() {
                isSuccessFeedback = false;
                feedbackText =
                    'New password must be at least 6 characters.';
              });
              return;
            }

            setDialogState(() {
              isSubmitting = true;
              feedbackText = null;
            });

            try {
              final response = await http
                  .post(
                    Uri.parse('$_cleanBaseUrl/api/auth/reset-password'),
                    headers: const {'Content-Type': 'application/json'},
                    body: jsonEncode({
                      'email': email,
                      'code': code,
                      'token': code,
                      'newPassword': newPassword,
                    }),
                  )
                  .timeout(const Duration(seconds: 20));

              Map<String, dynamic> data = {};
              if (response.body.isNotEmpty) {
                try {
                  final decoded = jsonDecode(response.body);
                  if (decoded is Map<String, dynamic>) {
                    data = decoded;
                  }
                } catch (_) {}
              }

              if (!context.mounted) return;

              if (response.statusCode == 200 || response.statusCode == 201) {
                setDialogState(() {
                  isSubmitting = false;
                  isSuccessFeedback = true;
                  feedbackText = (data['message'] ??
                          'Password reset successfully! You can now sign in.')
                      .toString();
                });
                _emailController.text = email;
                _passwordController.text = newPassword;
              } else {
                setDialogState(() {
                  isSubmitting = false;
                  isSuccessFeedback = false;
                  feedbackText = (data['error'] ??
                          data['message'] ??
                          'Invalid or expired reset code.')
                      .toString();
                });
              }
            } catch (_) {
              if (!context.mounted) return;
              setDialogState(() {
                isSubmitting = false;
                isSuccessFeedback = false;
                feedbackText =
                    'Server connection error. Please try again.';
              });
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              codeSentStep ? 'Reset Password' : 'Forgot Password',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E6B50),
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    codeSentStep
                        ? 'Enter the reset code from your email and choose a new password.'
                        : 'Enter your registered email address to receive a password reset code.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: resetEmailController,
                    keyboardType: TextInputType.emailAddress,
                    enabled: !isSubmitting,
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: const Icon(
                        Icons.email_outlined,
                        color: Color(0xFF0E6B50),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  if (codeSentStep) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: resetCodeController,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Reset Code / Token',
                        prefixIcon: const Icon(
                          Icons.verified_user_outlined,
                          color: Color(0xFF0E6B50),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPasswordController,
                      obscureText: true,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'New Password (min 6 chars)',
                        prefixIcon: const Icon(
                          Icons.lock_reset,
                          color: Color(0xFF0E6B50),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                  if (feedbackText != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      feedbackText!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isSuccessFeedback
                            ? const Color(0xFF0E6B50)
                            : Colors.red.shade700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                    isSubmitting ? null : () => Navigator.pop(dialogContext),
                child: const Text(
                  'Close',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ),
              if (codeSentStep)
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => setDialogState(() {
                            codeSentStep = false;
                            feedbackText = null;
                          }),
                  child: const Text(
                    'Resend Code',
                    style: TextStyle(color: Color(0xFF0E6B50)),
                  ),
                ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0E6B50),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: isSubmitting
                    ? null
                    : (codeSentStep ? confirmResetPassword : sendResetCode),
                child: isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(codeSentStep ? 'Save New Password' : 'Send Code'),
              ),
            ],
          );
        },
      ),
    );

    resetEmailController.dispose();
    resetCodeController.dispose();
    newPasswordController.dispose();
  }

  void _handleRegisterTap() {
    if (widget.onRegisterTap != null) {
      widget.onRegisterTap!();
      return;
    }
    try {
      Navigator.pushNamed(context, '/register');
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration route is not configured yet.'),
        ),
      );
    }
  }

  void _showTermsDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Terms & Conditions & Privacy Policy',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0E6B50),
          ),
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1. Purpose & Shariah Compliance\n'
                'Jaliq is strictly dedicated to facilitating lawful (Halal) marriage and honorable matrimonial introductions in accordance with Islamic principles. Casual dating or un-Islamic interactions are prohibited.\n\n',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
              Text(
                '2. Eligibility & Account Integrity\n'
                'You must be at least 18 years of age. All profile information, including age, status, and religious practice, must be truthful and accurate.\n\n',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
              Text(
                '3. Guardian (Waliyyi) Oversight & Safety\n'
                'To uphold modesty and family protection, female members are encouraged to link a Wali to oversee communications for safety and Islamic adherence.\n\n',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
              Text(
                '4. Privacy & Data Protection\n'
                'Your personal records and private messages are encrypted and secured. We never sell or share your personal data with third parties.',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style: TextStyle(
                color: Color(0xFF0E6B50),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 440),
            padding: const EdgeInsets.all(32.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 25,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF0FDF4), Color(0xFFDCFCE7)],
                      ),
                      border: Border.all(
                        color: const Color(0xFFD4AF37),
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0E6B50).withValues(alpha: 0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.favorite,
                      size: 38,
                      color: Color(0xFF0E6B50),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Jaliq',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF073D2D),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Shariah-Compliant Marriage & Connections',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: const Icon(
                        Icons.email_outlined,
                        color: Color(0xFF0E6B50),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xFF0E6B50),
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                    ),
                    validator: (value) {
                      final trimmed = (value ?? '').trim();
                      if (trimmed.isEmpty) {
                        return 'Please enter your email';
                      }
                      if (!trimmed.contains('@') || !trimmed.contains('.')) {
                        return 'Please enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) {
                      if (!_isLoading) _loginUser();
                    },
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(
                        Icons.lock_outline,
                        color: Color(0xFF0E6B50),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: const Color(0xFF64748B),
                        ),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xFF0E6B50),
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isLoading ? null : _showForgotPasswordDialog,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0E6B50),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0E6B50),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 4,
                        shadowColor:
                            const Color(0xFF0E6B50).withValues(alpha: 0.4),
                      ),
                      onPressed: _isLoading ? null : _loginUser,
                      child: _isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text(
                              'Sign In',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  GestureDetector(
                    onTap: _showTermsDialog,
                    child: const Text(
                      'Terms & Conditions & Privacy Policy',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF0E6B50),
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Don't have an account? ",
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13.5,
                        ),
                      ),
                      GestureDetector(
                        onTap: _handleRegisterTap,
                        child: const Text(
                          'Create Account',
                          style: TextStyle(
                            color: Color(0xFF0E6B50),
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}