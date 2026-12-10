// ignore_for_file: unused_element_parameter, unused_field
import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AI Hub',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFF0B0F1A),
        fontFamily: 'Roboto',
      ),
      home: const AIHubScreen(),
    );
  }
}

/// ---------------------------------------------------------------
/// MAIN SCREEN
/// ---------------------------------------------------------------
class AIHubScreen extends StatefulWidget {
  const AIHubScreen({super.key});

  @override
  State<AIHubScreen> createState() => _AIHubScreenState();
}

class _AIHubScreenState extends State<AIHubScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller;

  // Colors
  static const bg = Color(0xFF0B0F1A);
  static const cardDark = Color(0xFF141A29);
  static const cardDark2 = Color(0xFF171E30);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Wraps a child with a fade + slide-up entrance animation.
  /// [index] controls the stagger delay so items cascade in one by one.
  Widget _animated(int index, Widget child) {
    final start = (index * 0.08).clamp(0.0, 0.7);
    final end = (start + 0.5).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) {
        return Opacity(
          opacity: curved.value,
          child: Transform.translate(
            offset: Offset(0, (1 - curved.value) * 30),
            child: RepaintBoundary(child: child),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: ScrollConfiguration(
          // यह व्यवहार क्रोम/वेब पर माउस ड्रैग को जबरन चालू कर देगा,
          // बिल्कुल वैसे ही जैसे तुम्हारे story bar / chat list में है
          behavior: const MaterialScrollBehavior().copyWith(
            dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
          ),
          child: CustomScrollView(
            scrollCacheExtent: ScrollCacheExtent.pixels(1500), physics: const BouncingScrollPhysics(),
            slivers: [
              _buildAppBar(),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      _animated(0, _buildHeader()),
                      const SizedBox(height: 28),
                      _animated(1, _sectionTitle('⭐ Featured AI', star: true)),
                      const SizedBox(height: 14),
                      _animated(2, _buildFeaturedRow()),
                      const SizedBox(height: 30),
                      _animated(3, _sectionTitle('Smart AI Tools')),
                      const SizedBox(height: 14),
                      _animated(4, _buildSmartToolsGrid()),
                      const SizedBox(height: 30),
                      _animated(5, _sectionTitle('Quick Tools')),
                      const SizedBox(height: 14),
                      _animated(6, _buildQuickTools()),
                      const SizedBox(height: 30),
                      _animated(7, _sectionTitle('Coming Soon')),
                      const SizedBox(height: 14),
                      _animated(8, _buildComingSoonGrid()),
                      const SizedBox(height: 20),
                      _animated(9, _buildBottomButtons()),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------- APP BAR -------------------
  Widget _buildAppBar() {
    return SliverAppBar(
      backgroundColor: bg,
      elevation: 0,
      pinned: true,
      centerTitle: true,
      title: const Text(
        'AI Hub',
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          onPressed: () {},
        ),
      ],
    );
  }

  // ------------------- HEADER -------------------
  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'AI Hub',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Powerful AI tools designed for smarter communication.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        _buildLogo(),
      ],
    );
  }

  Widget _buildLogo() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.7, end: 1.0),
      duration: const Duration(milliseconds: 900),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.25),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Image.asset(
            'assets/logo.png',
            width: 90,
            height: 90,
            fit: BoxFit.cover,
            // Agar asset load nahi hua to fallback icon dikhega,
            // taaki app crash na ho.
            errorBuilder: (context, error, stackTrace) => Container(
              color: const Color(0xFFE8ECF6),
              alignment: Alignment.center,
              child: const Icon(
                Icons.change_history,
                size: 40,
                color: Color(0xFF2E7CF6),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------- SECTION TITLE -------------------
  Widget _sectionTitle(String title, {bool star = false}) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  // ------------------- FEATURED CARDS -------------------
  Widget _buildFeaturedRow() {
    return Row(
      children: [
        Expanded(
          child: _FeaturedCard(
            badgeText: '⭐ Recommended',
            badgeColor: const Color(0xFFF4C542),
            badgeTextColor: Colors.black87,
            gradient: const [Color(0xFF2A3F73), Color(0xFF1B2A4D)],
            icon: Icons.chat_bubble_rounded,
            title: 'Smart Message\n          Agent',
            subtitle:
                'Transform rough messages into clear, natural and professional conversations before sending.',
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _FeaturedCard(
            badgeText: '🔥 Flagship',
            badgeColor: const Color(0xFF3A2A20),
            badgeTextColor: const Color(0xFFFF8A4C),
            gradient: const [Color(0xFF1F4A4A), Color(0xFF14313A)],
            icon: Icons.people_alt_rounded,
            title: 'Twin AI',
            subtitle:
                "Talk with an AI that learns a contact's messaging style after permission from both users.",
          ),
        ),
      ],
    );
  }

  // ------------------- SMART TOOLS GRID -------------------
  Widget _buildSmartToolsGrid() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _SmallToolCard(
            icon: Icons.smart_toy_rounded,
            iconColor: const Color(0xFF6FA8FF),
            title: 'AI Assistant',
            subtitle:
                'Get instant help and discover everything inside AmxConnect.',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SmallToolCard(
            icon: Icons.shield_rounded,
            iconColor: const Color(0xFF6FA8FF),
            title: 'Fake Image & Video Detector',
            subtitle: 'Detect manipulated or AI-generated media.',
            badge: 'Beta',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SmallToolCard(
            icon: Icons.emoji_emotions_rounded,
            iconColor: const Color(0xFFFFC94C),
            title: 'Mood Message Generator',
            subtitle: 'Generate replies based on your current mood.',
          ),
        ),
      ],
    );
  }

  // ------------------- QUICK TOOLS -------------------
  Widget _buildQuickTools() {
    return Row(
      children: [
        Expanded(
          child: _QuickToolCard(
            icon: Icons.edit_rounded,
            title: 'Bio Suggestions',
            subtitle: 'Create beautiful profile bios instantly.',
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _QuickToolCard(
            icon: Icons.person_rounded,
            title: 'Username Suggestions',
            subtitle:
                'Discover unique username ideas based on your personality.',
          ),
        ),
      ],
    );
  }

  // ------------------- COMING SOON -------------------
  Widget _buildComingSoonGrid() {
    final items = [
      (Icons.mic_rounded, 'Voice AI'),
      (Icons.public_rounded, 'Live Translation'),
      (Icons.description_rounded, 'AI Notes'),
      (Icons.folder_rounded, 'Smart Documents'),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.3,
      ),
      itemBuilder: (context, i) {
        return _ComingSoonCard(icon: items[i].$1, title: items[i].$2);
      },
    );
  }

  // ------------------- BOTTOM BUTTONS -------------------
  Widget _buildBottomButtons() {
    return Row(
      children: [
        Expanded(
          child: _PillButton(
            icon: Icons.star_rounded,
            iconColor: const Color(0xFFF4C542),
            label: 'AI History',
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _PillButton(
            icon: Icons.settings_rounded,
            iconColor: Colors.white70,
            label: 'AI Preferences',
          ),
        ),
      ],
    );
  }
}

/// ---------------------------------------------------------------
/// REUSABLE TAP-SCALE WRAPPER (adds a subtle press animation)
/// ---------------------------------------------------------------
class _TapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _TapScale({required this.child, this.onTap});

  @override
  State<_TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<_TapScale> {
  double _scale = 1.0;

  void _setScale(double s) => setState(() => _scale = s);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _setScale(0.96),
      onTapUp: (_) => _setScale(1.0),
      onTapCancel: () => _setScale(1.0),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// FEATURED CARD
/// ---------------------------------------------------------------
class _FeaturedCard extends StatelessWidget {
  final String badgeText;
  final Color badgeColor;
  final Color badgeTextColor;
  final List<Color> gradient;
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeaturedCard({
    required this.badgeText,
    required this.badgeColor,
    required this.badgeTextColor,
    required this.gradient,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return _TapScale(
      child: Container(
        height: 275,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      color: badgeTextColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.white.withOpacity(0.15),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward,
                  color: Colors.white70,
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// SMALL TOOL CARD (Smart AI Tools grid)
/// ---------------------------------------------------------------
class _SmallToolCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? badge;

  const _SmallToolCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return _TapScale(
      child: Container(
        padding: const EdgeInsets.all(14),
        height: 205,
        decoration: BoxDecoration(
          color: const Color(0xFF141A29),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E7CF6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badge!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 11.5,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// QUICK TOOL CARD
/// ---------------------------------------------------------------
class _QuickToolCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _QuickToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return _TapScale(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF141A29),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// COMING SOON CARD
/// ---------------------------------------------------------------
class _ComingSoonCard extends StatelessWidget {
  final IconData icon;
  final String title;

  const _ComingSoonCard({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF141A29),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Coming Soon',
                style: TextStyle(color: Colors.white54, fontSize: 8),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const SizedBox(height: 18),
              Icon(icon, color: Colors.white70, size: 20),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// PILL BUTTON (AI History / AI Preferences)
/// ---------------------------------------------------------------
class _PillButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;

  const _PillButton({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return _TapScale(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF1B2438),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: iconColor, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
