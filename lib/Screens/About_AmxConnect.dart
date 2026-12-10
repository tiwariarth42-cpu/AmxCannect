import 'package:AmxConnect_ui/Chat_UI.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class AboutAmxConnectScreen extends StatelessWidget {
  const AboutAmxConnectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF060B13),
      ),
      home: const AboutAmxConnectPage(),
    );
  }
}

class AboutAmxConnectPage extends StatelessWidget {
  const AboutAmxConnectPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Yeh line user ko sidha CHAT_UI screen par bhej degi
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) =>
                    const MyChatApp(), // Aapki Chat UI screen ka class name yahan aayega
              ),
            );
          },
        ),
        title: const Text(
          'About AmxConnect',
          style: TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // --- HEADER SECTION (Logo & Title) ---
            // --- HEADER SECTION (Logo & Title) ---
            const SizedBox(height: 10),
            _buildAnimatedWidget(
              child: Center(
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: Colors
                        .transparent, // Background transparent kiya taki png image sahi dikhe
                    borderRadius: BorderRadius.circular(35),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.15),
                        blurRadius: 25,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      35,
                    ), // Yeh aapke logo.png ko exact image jaisa rounded bana dega
                    child: Image.asset(
                      'assets/logo.png', // Aapka asset path
                      fit: BoxFit
                          .cover, // Taki image container mein bina stretch huye perfectly fit ho jaye
                      errorBuilder: (context, error, stackTrace) {
                        // Agar kabhi asset load na ho to black screen/crash hone ki jagah safe fallback dikhega
                        return const Center(
                          child: Icon(
                            Icons.broken_image,
                            size: 50,
                            color: Colors.grey,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildAnimatedWidget(
              delay: 100,
              child: const Text(
                'AmxConnect',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 6),
            _buildAnimatedWidget(
              delay: 150,
              child: const Text(
                'Smart Communication, Powered by AI ✨',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // --- TAGS ---
            _buildAnimatedWidget(
              delay: 200,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _buildTag('Version 1.0 Beta', const Color(0)),
                  _buildTag('🚀 Early Access', const Color(0)),
                  _buildTag('🇮🇳 Made in India', const Color(0)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildAnimatedWidget(
              delay: 250,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.0),
                child: Text(
                  'Building the future of AI-powered communication through beautiful design and intelligent experiences.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // --- MISSION CARD ---
            _buildAnimatedWidget(
              delay: 300,
              child: _buildSectionCard(
                icon: Icons.chat_bubble,
                iconColor: Colors.blueAccent,
                title: 'Our Mission',
                subtitle:
                    'To bring together smart communication and AI in one simple, secure and joyful platform.',
              ),
            ),
            const SizedBox(height: 16),

            // --- AI TOOLS CARD ---
            _buildAnimatedWidget(
              delay: 350,
              child: _buildSectionCard(
                icon: Icons.auto_awesome,
                iconColor: Colors.purpleAccent,
                title: 'AI Tools',
                subtitle:
                    'Explore 8+ powerful AI tools that make your daily communication faster and smarter.',
              ),
            ),
            const SizedBox(height: 16),

            // --- FEATURES LIST CARD ---
            _buildAnimatedWidget(
              delay: 400,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0E1622),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white10, width: 0.5),
                ),
                child: Column(
                  children: [
                    _buildListTile(
                      Icons.lock,
                      Colors.green,
                      'Privacy First',
                      'Your data is private, secure and always protected.',
                    ),
                    _buildListTile(
                      Icons.flash_on,
                      Colors.amber,
                      'Fast & Reliable',
                      'Built for speed, designed for real-world usage.',
                    ),
                    _buildListTile(
                      Icons.palette,
                      Colors.purple,
                      'Beautiful Design',
                      'Clean, minimal and made with ❤️ in India.',
                    ),
                    _buildListTile(
                      Icons.rocket_launch,
                      Colors.blue,
                      'Continuous Innovation',
                      'We\'re always building, improving and listening.',
                      isLast: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // --- WHAT'S COMING NEXT ---
            _buildAnimatedWidget(
              delay: 450,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E1622),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white10, width: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'What\'s Coming Next',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFutureIcon(
                          Icons.phone_in_talk,
                          Colors.green,
                          'AI Calling\nAssistant',
                        ),
                        _buildFutureIcon(
                          Icons.language,
                          Colors.blue,
                          'Live\nTranslation',
                        ),
                        _buildFutureIcon(
                          Icons.description,
                          Colors.greenAccent,
                          'AI Notes',
                        ),
                        _buildFutureIcon(
                          Icons.folder,
                          Colors.amber,
                          'Smart\nDocuments',
                        ),
                        _buildFutureIcon(
                          Icons.more_horiz,
                          Colors.grey,
                          'More\nUpdates',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // --- ACTION BUTTONS (SHARE & RATE) ---
            _buildAnimatedWidget(
              delay: 500,
              child: Row(
                children: [
                  Expanded(
                    child: _buildActionButton(Icons.share, 'Share App', () {}),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildActionButton(Icons.star, 'Rate App', () {}),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // --- FOOTER LINKS ---
            _buildAnimatedWidget(
              delay: 550,
              child: Wrap(
                spacing: 20,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  _buildFooterLink(Icons.lock_outline, 'Privacy Policy'),
                  _buildFooterLink(Icons.article_outlined, 'Terms of Service'),
                  _buildFooterLink(Icons.verified_user_outlined, 'Licenses'),
                  _buildFooterLink(Icons.headset_mic_outlined, 'Support'),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // --- BOTTOM CREDIT ---
            const Text(
              'Easy Experiace, Better Creation.',

              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 4),
            const Text(
              'Made By Amagnix  •  © 2026 AmxConnect',
              style: TextStyle(color: Colors.white30, fontSize: 11),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // --- REUSABLE WIDGETS FOR CLEAN CODE & PERFORMANCE ---

  static Widget _buildTag(String text, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  static Widget _buildSectionCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0E1622),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10, width: 0.5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(
              20.0,
            ), // Idhar se onCrossAxisAlignment hata diya hai
            child: Row(
              crossAxisAlignment: CrossAxisAlignment
                  .start, // Yeh alignment Row ke andar hona chahiye tha
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4.0),
                  child: Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.white30,
                    size: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _buildListTile(
    IconData icon,
    Color iconColor,
    String title,
    String subtitle, {
    bool isLast = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {},
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 16,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconColor, size: 22),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.white30,
                    size: 14,
                  ),
                ],
              ),
            ),
            if (!isLast)
              const Divider(color: Colors.white10, height: 1, indent: 68),
          ],
        ),
      ),
    );
  }

  static Widget _buildFutureIcon(IconData icon, Color color, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.grey, fontSize: 11, height: 1.3),
        ),
      ],
    );
  }

  static Widget _buildActionButton(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0E1622),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10, width: 0.5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.blueAccent, size: 20),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _buildFooterLink(IconData icon, String text) {
    return InkWell(
      onTap: () {},
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white30, size: 16),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  // --- PERFORMANCE OPTIMIZED SMOOTH ANIMATION ---
  static Widget _buildAnimatedWidget({required Widget child, int delay = 0}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 500 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 30 * (1.0 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
