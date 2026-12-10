// ignore_for_file: unused_import, use_build_context_synchronously

import 'dart:typed_data';
import 'dart:ui';
import 'package:AmxConnect_ui/Screens/Chat_area.dart';
import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // SUPABASE IMPORT
import "Chat_UI.dart";
import "login_screen.dart";

// --- SUPABASE INITIALIZATION ---
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://ahpxsqbhtbqvzemuzapj.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFocHhzcWJodGJxdnplbXV6YXBqIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODAzOTE4NjcsImV4cCI6MjA5NTk2Nzg2N30.hd4WK6_epmntTsukC2239yhS3DU3sMDzjwbeSS958NA',
  );

  runApp(const AmxConnectApp());
}

class AmxConnectApp extends StatelessWidget {
  const AmxConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AmxConnect',
      theme: ThemeData(
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: Colors.transparent,
      ),
      home: const SignupScreen(),
    );
  }
}

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  // CONTROLLERS FOR YOUR FIELDS
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _otpController =
      TextEditingController(); // NEW OTP CONTROLLER

  bool _isLoading = false;
  bool _isOtpSent = false; // NEW FLAG FOR UI SWITCH
  bool hidePassword = true;
  bool hideConfirmPassword = true;

  Uint8List? profileImageBytes;

  /// PASSWORD STRENGTH
  String password = "";
  String passwordStrengthText = "Weak";
  double passwordStrengthValue = 0.25;
  Color passwordStrengthColor = Colors.redAccent;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    _fullNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose(); // DISPOSE OTP
    super.dispose();
  }

  // --- STEP 1: SEND OTP LOGIC ---
  // --- PROPER ACCOUNT SIGNUP BINA OTP KE (TESTING MODE) ---
  Future<void> _handleSignUp() async {
    if (_emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _fullNameController.text.isEmpty) {
      _showSnackBar("Bhai, saari details fill kar de pehle!", Colors.orange);
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      _showSnackBar("Passwords match nahi kar rahe!", Colors.redAccent);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Supabase mein proper account create hoga aur trigger data automatic profiles table mein sync kar dega
      final AuthResponse response = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        data: {
          'full_name': _fullNameController.text.trim(),
          'username': _usernameController.text.trim().isNotEmpty
              ? _usernameController.text.trim()
              : 'user_${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
        },
      );

      final user = response.user;

      if (user != null) {
        if (mounted) {
          _showSnackBar(
            "Account ban gaya aur Profile sync ho gayi! 🚀",
            Colors.green,
          );

          // ⭐ CHANGE HERE: Ab user seedhe ChatArea par nahi, pehle MyChatApp par navigate hoga
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  const MyChatApp(), // Aapka main dashboard/home screen widget
            ),
          );
        }
      }
    } catch (e) {
      _showSnackBar("Error: ${e.toString()}", Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- STEP 2: VERIFY OTP LOGIC (FIXED) ---
  Future<void> _handleVerifyOtp() async {
    if (_otpController.text.trim().isEmpty) {
      _showSnackBar("Bhai, OTP toh daal de pehle!", Colors.orange);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Supabase real OTP verification method
      final AuthResponse response = await Supabase.instance.client.auth
          .verifyOTP(
            email: _emailController.text.trim(),
            token: _otpController.text.trim(),
            type: OtpType.signup,
          );

      final user = response.user;

      if (user != null) {
        // 2. Profile creation inside database after successful OTP verification
        await Supabase.instance.client.from('profiles').upsert({
          'id': user.id,
          'username': _usernameController.text.trim().isNotEmpty
              ? _usernameController.text.trim()
              : 'user_${user.id.substring(0, 5)}',
          'full_name': _fullNameController.text.trim(),
        });

        // 3. Navigation to Chat Screen
        if (mounted) {
          _showSnackBar("Verification safal raha 🎉", Colors.green);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const ChatArea(
                userName: "Live Tester Chat",
                chatId: "global_test_chat",
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          "Galat OTP! Fir se check karo: ${e.toString()}",
          Colors.red,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  Future<void> pickProfileImage() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );

    if (result != null) {
      setState(() {
        profileImageBytes = result.files.first.bytes;
      });
    }
  }

  void checkPasswordStrength(String value) {
    setState(() {
      password = value;
      bool hasLetters = RegExp(r'[A-Za-z]').hasMatch(value);
      bool hasNumbers = RegExp(r'[0-9]').hasMatch(value);
      bool hasSpecial = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(value);

      if (value.length < 6 || (hasLetters && !hasNumbers && !hasSpecial)) {
        passwordStrengthText = "Weak";
        passwordStrengthValue = 0.30;
        passwordStrengthColor = Colors.redAccent;
      } else if ((hasLetters && hasNumbers && !hasSpecial) ||
          (hasLetters && value.length >= 7)) {
        passwordStrengthText = "Medium";
        passwordStrengthValue = 0.65;
        passwordStrengthColor = Colors.orange;
      }

      if (hasLetters && hasNumbers && hasSpecial && value.length >= 8) {
        passwordStrengthText = "Strong";
        passwordStrengthValue = 1.0;
        passwordStrengthColor = Colors.green;
      }
    });
  }

  Widget glassField({
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool isPassword = false,
    bool obscure = false,
    TextInputType keyboardType =
        TextInputType.text, // Added keyboard type support
    VoidCallback? onToggle,
    Function(String)? onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withOpacity(0.35),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xff00D4FF).withValues(alpha: 0.15),
                  blurRadius: 25,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(icon, color: const Color(0xff2563FF), size: 26),
                const SizedBox(width: 14),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onChanged,
                    obscureText: obscure,
                    keyboardType: keyboardType,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: hint,
                      hintStyle: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                if (isPassword)
                  GestureDetector(
                    onTap: onToggle,
                    child: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: const Color(0xff2563FF),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- BUTTON ADAPTED TO CALL BOTH SIGNUP OR VERIFY ---
  Widget futuristicButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0.95, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              gradient: const LinearGradient(
                colors: [
                  Color(0xff8B5CF6),
                  Color(0xff00D4FF),
                  Color(0xff22D38B),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xff00D4FF).withValues(alpha: 0.5),
                  blurRadius: 30,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                color: Colors.black,
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(40),
                onTap: _isLoading ? null : onTap,
                child: Center(
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget backgroundGlow({
    required double top,
    required double left,
    required double size,
    required Color color,
  }) {
    return Positioned(
      top: top,
      left: left,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.18),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.6),
              blurRadius: 120,
              spreadRadius: 30,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          /// BACKGROUND (Original Design)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xffDDEBFF),
                  Color(0xffF8FAFF),
                  Color(0xffDDFEEB),
                ],
              ),
            ),
          ),
          backgroundGlow(
            top: -100,
            left: -80,
            size: 240,
            color: const Color(0xff2563FF),
          ),
          backgroundGlow(
            top: 550,
            left: 220,
            size: 200,
            color: const Color(0xff22D38B),
          ),
          backgroundGlow(
            top: 300,
            left: -100,
            size: 180,
            color: const Color(0xff00D4FF),
          ),

          Positioned.fill(
            child: Opacity(
              opacity: 0.12,
              child: Image.asset('assets/background.png', fit: BoxFit.cover),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Column(
                children: [
                  /// GOOGLE BUTTON (Only show if NOT in OTP mode)
                  if (!_isOtpSent)
                    Align(
                      alignment: Alignment.topRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.network(
                              'https://cdn-icons-png.flaticon.com/512/300/300221.png',
                              width: 24,
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              "Continue with Google",
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),

                  /// LOGO
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: const LinearGradient(
                        colors: [Color(0xff2563FF), Color(0xff22D38B)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xff00D4FF).withValues(alpha: 0.5),
                          blurRadius: 30,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Image.asset("assets/logo.png", fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 24),

                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Color(0xff2563FF), Color(0xff22D38B)],
                    ).createShader(bounds),
                    child: Text(
                      _isOtpSent ? "Verify Email" : "Create Your Account",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // -----------------------------------------------------------
                  // OTP SCREEN UI (NEW SECTION)
                  // -----------------------------------------------------------
                  if (_isOtpSent) ...[
                    const Text(
                      "Enter the 6-digit code sent to your email",
                      style: TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                    const SizedBox(height: 30),
                    glassField(
                      hint: "Enter 6-digit OTP",
                      icon: Icons.security,
                      controller: _otpController,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 20),
                    futuristicButton(
                      label: "Verify OTP",
                      onTap: _handleVerifyOtp,
                    ),
                    TextButton(
                      onPressed: () => setState(() => _isOtpSent = false),
                      child: const Text(
                        "Edit Email Info",
                        style: TextStyle(color: Color(0xff2563FF)),
                      ),
                    ),
                  ]
                  // -----------------------------------------------------------
                  // ORIGINAL SIGNUP UI (RESTORED AS IS)
                  // -----------------------------------------------------------
                  else ...[
                    RichText(
                      text: const TextSpan(
                        children: [
                          TextSpan(
                            text: "Join ",
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 20,
                            ),
                          ),
                          TextSpan(
                            text: "AmxConnect",
                            style: TextStyle(
                              color: Color(0xff22D38B),
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: const Color(0xff00D4FF).withValues(alpha: 0.4),
                        ),
                        color: Colors.white.withOpacity(0.4),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            color: Color(0xff00D4FF),
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            "AI Powered Messaging",
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    GestureDetector(
                      onTap: pickProfileImage,
                      child: Stack(
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xff2563FF), Color(0xff22D38B)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xff00D4FF,
                                  ).withValues(alpha: 0.5),
                                  blurRadius: 25,
                                ),
                              ],
                            ),
                            child: Container(
                              margin: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.6),
                              ),
                              child: ClipOval(
                                child: profileImageBytes != null
                                    ? Image.memory(
                                        profileImageBytes!,
                                        fit: BoxFit.cover,
                                      )
                                    : const Icon(
                                        Icons.person,
                                        size: 70,
                                        color: Colors.blueGrey,
                                      ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xff00D4FF),
                                    Color(0xff22D38B),
                                  ],
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      "Add Profile Photo",
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      "Optional",
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 30),
                    glassField(
                      hint: "Enter your full name",
                      icon: Icons.person_outline,
                      controller: _fullNameController,
                    ),
                    glassField(
                      hint: "Choose a username",
                      icon: Icons.person_outline,
                      controller: _usernameController,
                    ),
                    glassField(
                      hint: "Enter your email address",
                      icon: Icons.email_outlined,
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),

                    /// PASSWORD SECTION
                    Column(
                      children: [
                        glassField(
                          hint: "Create a password",
                          icon: Icons.lock_outline,
                          controller: _passwordController,
                          isPassword: true,
                          obscure: hidePassword,
                          onChanged: checkPasswordStrength,
                          onToggle: () =>
                              setState(() => hidePassword = !hidePassword),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          margin: const EdgeInsets.only(
                            left: 10,
                            right: 10,
                            top: 4,
                            bottom: 14,
                          ),
                          child: Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(30),
                                child: LinearProgressIndicator(
                                  value: passwordStrengthValue,
                                  minHeight: 7,
                                  backgroundColor: Colors.white.withOpacity(
                                    0.25,
                                  ),
                                  valueColor: AlwaysStoppedAnimation(
                                    passwordStrengthColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    passwordStrengthText,
                                    style: TextStyle(
                                      color: passwordStrengthColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 350),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: passwordStrengthColor.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    child: Text(
                                      passwordStrengthText,
                                      style: TextStyle(
                                        color: passwordStrengthColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    glassField(
                      hint: "Confirm your password",
                      icon: Icons.lock_reset,
                      controller: _confirmPasswordController,
                      isPassword: true,
                      obscure: hideConfirmPassword,
                      onToggle: () => setState(
                        () => hideConfirmPassword = !hideConfirmPassword,
                      ),
                    ),
                    const SizedBox(height: 26),
                    futuristicButton(
                      label: "Create Account",
                      onTap: _handleSignUp,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Already have an account? ",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                          ),
                          child: const Text(
                            "Log in",
                            style: TextStyle(
                              color: Color(0xff2563FF),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 40),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Smart", style: TextStyle(fontSize: 18)),
                      SizedBox(width: 10),
                      Text("•"),
                      SizedBox(width: 10),
                      Text("Emotional", style: TextStyle(fontSize: 18)),
                      SizedBox(width: 10),
                      Text("•"),
                      SizedBox(width: 10),
                      Text(
                        "AI Powered",
                        style: TextStyle(
                          fontSize: 18,
                          color: Color(0xff22D38B),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
