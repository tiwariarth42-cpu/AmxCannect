import 'dart:ui';
import 'package:AmxConnect_ui/Chat_UI.dart';
import 'package:AmxConnect_ui/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ⭐ IMPORTANT IMPORTS: Apne widgets ke hisab se sahi path import kar lena bhai
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  // Supabase instance reference
  final supabase = Supabase.instance.client;

  // --- SUPABASE LOGIN FUNCTION (UPDATED NAVIGATION) ---
  Future<void> _handleLogin() async {
    final email = _userController.text.trim();
    final password = _passController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar(
        'Bhai, please email aur password dono daalo!',
        Colors.orange,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Standard Email/Password login method
      final response = await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null && mounted) {
        _showSnackBar('🎉 Login Successful!', Colors.green);

        // ⭐ FIXED HERE: Success hone ke baad user ko seedhe 'MyChatApp' dashboard par bhej rahe hain
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MyChatApp()),
        );
      }
    } on AuthException catch (error) {
      if (mounted) {
        // Supabase ki taraf se aane wala exact error message dikhayega (jaise Invalid Credentials)
        _showSnackBar(error.message, Colors.red);
      }
    } catch (error) {
      if (mounted) {
        _showSnackBar(
          'Kuch unexpected galti hui, dobara try karo!',
          Colors.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // SnackBar dikhane ka aasan tarika
  void _showSnackBar(String message, Color bgColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: bgColor,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _userController.dispose();
    _passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. Background Image
          Positioned.fill(
            child: Image.asset('assets/bg.png', fit: BoxFit.cover),
          ),

          // 2. Main Content
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: [
                  const SizedBox(height: 10),

                  // Google Icon
                  Align(
                    alignment: Alignment.topRight,
                    child: Image.asset('assets/google.png', height: 35),
                  ),

                  const SizedBox(height: 15),
                  _buildLogoCard(),

                  const SizedBox(height: 25),
                  const Text(
                    "Welcome Back !",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0D2B5B),
                    ),
                  ),
                  const Text(
                    "To",
                    style: TextStyle(fontSize: 18, color: Color(0xFF0D2B5B)),
                  ),

                  // Branding
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Color(0xFF2369C8), Color(0xFF3FD495)],
                    ).createShader(bounds),
                    child: const Text(
                      "AmxConnect",
                      style: TextStyle(
                        fontSize: 46,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),
                  _aiBadge(),

                  const SizedBox(height: 35),

                  // Inputs
                  _fieldLabel("Email Address"),
                  _glassInput(
                    controller: _userController,
                    hint: "Enter your registered email",
                    icon: Icons.email_outlined,
                  ),

                  const SizedBox(height: 20),

                  _fieldLabel("Password"),
                  _glassInput(
                    controller: _passController,
                    hint: "Enter your password",
                    icon: Icons.lock_outline,
                    isPassword: true,
                    isVisible: _isPasswordVisible,
                    onToggle: () => setState(
                      () => _isPasswordVisible = !_isPasswordVisible,
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Log In Button
                  _neonBeveledButton(
                    text: _isLoading ? "Logging in..." : "Log in",
                    onTap: _isLoading ? () {} : _handleLogin,
                  ),

                  TextButton(
                    onPressed: () {},
                    child: const Text(
                      "Forgot Password?",
                      style: TextStyle(
                        color: Color(0xFF2369C8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // --- SIGNUP LINK SECTION ---
                  const Text(
                    "If you don't have any account",
                    style: TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                  const SizedBox(height: 12),

                  _industryLevelButton(
                    text: "Create New Account",
                    onTap: () {
                      print("Navigating to SignUp Screen...");
                      try {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute(
                            builder: (context) => const SignupScreen(),
                          ),
                        );
                      } catch (e, st) {
                        print("❌ NAVIGATION ERROR: $e");
                        print(st);
                      }
                    },
                  ),

                  const SizedBox(height: 40),

                  // Footer
                  const Text(
                    "Smart   •   Emotional   •   AI Powered",
                    style: TextStyle(
                      color: Color(0xFF3FD495),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildLogoCard() {
    return Container(
      height: 100,
      width: 100,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white.withOpacity(0.5)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            color: Colors.white.withOpacity(0.2),
            padding: const EdgeInsets.all(15),
            child: Image.asset('assets/logo.png'),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 8, bottom: 5),
        child: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0D2B5B),
          ),
        ),
      ),
    );
  }

  Widget _aiBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 14, color: Colors.blue),
          const SizedBox(width: 5),
          Text(
            "AI Powered Messaging",
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _glassInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    bool isVisible = false,
    VoidCallback? onToggle,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: TextField(
          controller: controller,
          obscureText: isPassword && !isVisible,
          style: const TextStyle(
            color: Colors.black87,
          ), // Form field readability text color
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white.withOpacity(0.4),
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.black38),
            prefixIcon: Icon(icon, color: const Color(0xFF2369C8)),
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      isVisible ? Icons.visibility : Icons.visibility_off,
                      color: const Color(0xFF2369C8),
                    ),
                    onPressed: onToggle,
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.5)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _industryLevelButton({
    required String text,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: const Color(0xFF2369C8).withValues(alpha: 0.6),
              width: 1.5,
            ),
            gradient: LinearGradient(
              colors: [
                Colors.white.withOpacity(0.2),
                Colors.white.withOpacity(0.05),
              ],
            ),
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: const TextStyle(
                    color: Color(0xFF2369C8),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Color(0xFF2369C8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _neonBeveledButton({
    required String text,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: BeveledNeonPainter(),
        child: Container(
          width: double.infinity,
          height: 55,
          alignment: Alignment.center,
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class BeveledNeonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..shader = const LinearGradient(
        colors: [Colors.cyan, Colors.blueAccent, Colors.greenAccent],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path()
      ..moveTo(20, 0)
      ..lineTo(size.width - 20, 0)
      ..lineTo(size.width, size.height * 0.4)
      ..lineTo(size.width, size.height * 0.6)
      ..lineTo(size.width - 20, size.height)
      ..lineTo(20, size.height)
      ..lineTo(0, size.height * 0.6)
      ..lineTo(0, size.height * 0.4)
      ..close();

    canvas.drawShadow(path, Colors.cyan.withOpacity(0.3), 6, true);
    canvas.drawPath(path, paint);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
