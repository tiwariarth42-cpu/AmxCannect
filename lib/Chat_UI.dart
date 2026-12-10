import 'package:AmxConnect_ui/Ai_hub/Ai_hub.dart';
import 'package:AmxConnect_ui/Ai_hub/assistent.dart';
import 'package:AmxConnect_ui/Screens/About_AmxConnect.dart';
import 'package:AmxConnect_ui/Screens/HelpAndSupport.dart';
import 'package:AmxConnect_ui/Screens/user_contect.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import "Screens/user_profile.dart";
import 'package:AmxConnect_ui/real_chats_list.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'dart:ui';

final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

void main() {
  runApp(MyChatApp());
}

class MyChatApp extends StatefulWidget {
  const MyChatApp({super.key});

  @override
  State<MyChatApp> createState() => _MyChatAppState();
}

class _MyChatAppState extends State<MyChatApp> {
  bool _isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorObservers: [routeObserver],
      debugShowCheckedModeBanner: false,
      theme: _isDarkMode ? ThemeData.dark() : ThemeData.light(),
      home: ChatHomeScreen(
        isDarkMode: _isDarkMode,
        onThemeChanged: (value) {
          setState(() {
            _isDarkMode = value;
          });
        },
      ),
    );
  }
}

class ChatHomeScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;

  const ChatHomeScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
  });

  @override
  State<ChatHomeScreen> createState() => _ChatHomeScreenState();
}

class _ChatHomeScreenState extends State<ChatHomeScreen>
    with TickerProviderStateMixin, RouteAware {
  String? base64Image;
  Uint8List? _profileImageBytes;

  // Drawer
  late final AnimationController _drawerController;
  late final Animation<Offset> _drawerSlide;
  static const double _drawerWidth = 280;

  // Glow orb pulse
  late final AnimationController _glowController;
  // Center FAB menu animation
  late final AnimationController _fabMenuController;
  // ignore: unused_field
  late final Animation<double> _fabMenuAnimation;

  // Footer: 0-Chats 1-AI Hub 2-Contacts 3-Profile
  int _footerIndex = 0;

  // Footer hide/show animation
  late final AnimationController _footerController;
  late final Animation<Offset> _footerSlide;
  bool _footerVisible = true;

  // Profile data (Supabase)
  String _profileName = "User";
  String _profileUsername = "username";
  String? _profileAvatarUrl;

  @override
  void initState() {
    super.initState();
    loadProfileImage();
    _loadDrawerProfile();

    _fabMenuController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      reverseDuration: const Duration(milliseconds: 260),
    );

    _fabMenuAnimation = CurvedAnimation(
      parent: _fabMenuController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    _drawerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 240),
    );
    _drawerSlide = Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _drawerController,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _footerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      reverseDuration: const Duration(milliseconds: 300),
    );
    _footerSlide = Tween<Offset>(begin: Offset.zero, end: const Offset(0, 2))
        .animate(
          CurvedAnimation(
            parent: _footerController,
            curve: Curves.easeInOutCubic,
          ),
        );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) routeObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _footerController.dispose();
    _drawerController.dispose();
    _glowController.dispose();
    _fabMenuController.dispose();
    super.dispose();
  }

  // Koi bhi nayi screen push hui -> footer neeche
  @override
  void didPushNext() => _hideFooter();

  // Wapas home aaye -> Chats tab par ho toh footer wapas upar
  @override
  void didPopNext() {
    if (_footerIndex == 0) _showFooter();
  }

  void _hideFooter() {
    if (!_footerVisible) return;
    setState(() => _footerVisible = false);
    _footerController.forward();
  }

  void _showFooter() {
    if (_footerVisible) return;
    setState(() => _footerVisible = true);
    _footerController.reverse();
  }

  void _openDrawer() => _drawerController.forward();
  void _closeDrawer() => _drawerController.reverse();

  void _onFooterTap(int index) {
    if (_footerIndex == index) return;

    HapticFeedback.selectionClick();
    final leavingProfile = _footerIndex == 3;
    setState(() => _footerIndex = index);

    if (index == 3 || leavingProfile) {
      loadProfileImage();
      _loadDrawerProfile();
    }

    // Chats par footer rahe, dusre tab par jaate hi neeche chala jaye
    if (index == 0) {
      _showFooter();
    } else {
      _hideFooter();
    }
  }

  Widget _footerItem({
    required IconData icon,
    required String label,
    required int index,
  }) {
    final bool active = _footerIndex == index;
    final Color color = active ? const Color(0xFF3B82F6) : Colors.white54;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _onFooterTap(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterFab() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.mediumImpact();

        if (_fabMenuController.status == AnimationStatus.completed ||
            _fabMenuController.status == AnimationStatus.forward) {
          _fabMenuController.reverse();
        } else {
          _fabMenuController.forward();
        }
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_glowController, _fabMenuController]),
        builder: (context, child) {
          final glow = _glowController.value;
          final menu = _fabMenuController.value;

          return SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Dotted ring
                CustomPaint(
                  size: const Size(84, 84),
                  painter: _DottedRingPainter(progress: glow),
                ),

                // Main FAB
                Transform.rotate(
                  angle: 0.785398 * menu,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF3B82F6), Color(0xFF1D5FE0)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF3B82F6,
                          ).withValues(alpha: 0.4 + 0.3 * glow),
                          blurRadius: 18 + 10 * glow,
                          spreadRadius: 1 + 2 * glow,
                        ),
                      ],
                    ),
                    child: Icon(
                      menu > 0.5 ? Icons.close_rounded : Icons.add_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFabMenu() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 100,
      child: AnimatedBuilder(
        animation: _fabMenuController,
        builder: (context, child) {
          final value = Curves.easeOutCubic.transform(_fabMenuController.value);

          // Menu band ho to tap ignore, khula ho to allow
          final bool menuOpen =
              _fabMenuController.status == AnimationStatus.completed ||
              _fabMenuController.status == AnimationStatus.forward;

          return IgnorePointer(
            ignoring: !menuOpen,
            child: Align(
              alignment: Alignment.center,
              child: Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 120 * (1 - value)),
                  child: child,
                ),
              ),
            ),
          );
        }, // 👈 ye builder ka closing tha jo miss ho gaya
        child: Container(
          width: 205,
          height: 175,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF10141C),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 15,
                top: 2,
                child: _buildFabOption(
                  icon: Icons.person_add_alt_1_rounded,
                  title: "Add User",
                  iconColor: const Color(0xFF3B82F6),
                  delay: 0.0,
                  onTap: () {
                    debugPrint("ADD USER TAPPED");
                    final nav = Navigator.of(context);
                    _closeFabMenu();
                    nav.push(
                      MaterialPageRoute(
                        builder: (_) =>
                            const ContactsScreen(openAddContact: true),
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                right: 10,
                top: 42,
                child: _buildFabOption(
                  icon: Icons.groups_rounded,
                  title: "Create Group",
                  iconColor: const Color(0xFF8B5CF6),
                  delay: 0.10,
                  onTap: () {
                    _closeFabMenu();
                  },
                ),
              ),
              Positioned(
                left: 10,
                top: 84,
                child: _buildFabOption(
                  icon: Icons.auto_stories_rounded,
                  title: "Create Story",
                  iconColor: const Color(0xFF14B8A6),
                  delay: 0.20,
                  onTap: () {
                    _closeFabMenu();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _closeFabMenu() {
    if (_fabMenuController.value == 0) return;

    HapticFeedback.lightImpact();

    _fabMenuController.reverse();
  }

  Widget _buildFabOption({
    required IconData icon,
    required String title,
    required Color iconColor,
    required double delay,
    required VoidCallback onTap,
  }) {
    return AnimatedBuilder(
      animation: _fabMenuController,
      builder: (context, child) {
        final start = delay;
        final end = (delay + 0.55).clamp(0.0, 1.0);

        final value = Interval(
          start,
          end,
          curve: Curves.easeOutCubic,
        ).transform(_fabMenuController.value);

        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: Transform.scale(scale: 0.85 + (0.15 * value), child: child),
          ),
        );
      },
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconColor.withValues(alpha: 0.12),
                border: Border.all(
                  color: iconColor.withValues(alpha: 0.30),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: iconColor.withValues(alpha: 0.20),
                    blurRadius: 14,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Icon(icon, color: iconColor, size: 23),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterNav() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      height: 68,
      decoration: BoxDecoration(
        color: const Color(0xFF12151C),
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _footerItem(
            icon: Icons.chat_bubble_outline_rounded,
            label: "Chats",
            index: 0,
          ),

          _footerItem(
            icon: Icons.smart_toy_outlined,
            label: "AI Hub",
            index: 1,
          ),

          Transform.translate(
            offset: const Offset(0, -18),
            child: _buildCenterFab(),
          ),

          _footerItem(icon: Icons.groups_outlined, label: "Contacts", index: 2),

          _footerItem(
            icon: Icons.person_outline_rounded,
            label: "Profile",
            index: 3,
          ),
        ],
      ),
    );
  }

  Future<void> loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString("profile_image_base64");
    if (!mounted) return;
    setState(() {
      base64Image = saved;
      _profileImageBytes = saved != null ? base64Decode(saved) : null;
    });
  }

  Widget _buildDrawerItem(
    IconData icon,
    String title,
    Color iconColor,
    bool showArrow, {
    VoidCallback? onTap,
  }) {
    return ListTile(
      horizontalTitleGap: 12,
      leading: Icon(icon, color: iconColor, size: 22),
      title: Text(
        title,
        style: TextStyle(
          color: widget.isDarkMode ? Colors.white : Colors.black87,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: showArrow
          ? Icon(
              Icons.chevron_right_rounded,
              color: widget.isDarkMode ? Colors.white30 : Colors.black,
              size: 20,
            )
          : null,
      onTap: showArrow ? onTap : null,
    );
  }

  Widget _buildAmagnixOrb() {
    const double size = 62;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ChatScreen()),
        );
      },
      child: AnimatedBuilder(
        animation: _glowController,
        builder: (context, child) {
          final t = _glowController.value;

          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF7C3AED),
                  Color(0xFF2E7CF6),
                  Color(0xFF34C9A0),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.35 + 0.25 * t),
                  blurRadius: 18 + 14 * t,
                  spreadRadius: 1 + 2 * t,
                ),
                BoxShadow(
                  color: const Color(0xFF2E7CF6).withValues(alpha: 0.3 + 0.2 * t),
                  blurRadius: 28 + 10 * t,
                  spreadRadius: 0.5 + 1.5 * t,
                ),
              ],
            ),
            child: child,
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: ClipOval(
            child: Container(
              color: Colors.white,
              child: Image.asset(
                "assets/amagnixlogo.png",
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => const Icon(
                  Icons.auto_awesome,
                  color: Color(0xFF7C3AED),
                  size: 26,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _loadDrawerProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select('name, username, avatar_url')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted || data == null) return;

      setState(() {
        final name = (data['name'] ?? '').toString().trim();
        _profileName = name.isEmpty ? "User" : name;
        _profileUsername = (data['username'] ?? '').toString().trim();
        final avatar = data['avatar_url']?.toString();
        _profileAvatarUrl = (avatar == null || avatar.isEmpty) ? null : avatar;
      });
    } catch (e) {
      debugPrint("Drawer profile load error: $e");
    }
  }

  Widget _buildDrawerContent(BuildContext context) {
    return Material(
      color: widget.isDarkMode ? const Color(0xFF0F1216) : Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // 1. Header (Logo + Name + AI Card)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 15.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundImage:
                            (_profileAvatarUrl != null &&
                                _profileAvatarUrl!.isNotEmpty)
                            ? NetworkImage(_profileAvatarUrl!)
                            : const AssetImage('assets/logo.png')
                                  as ImageProvider,
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "AmxConnect",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: widget.isDarkMode
                                    ? Colors.white
                                    : Colors.black,
                              ),
                            ),

                            Text(
                              "Smart Communication, Powered by AI ✨",
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: widget.isDarkMode
                                    ? Colors.grey.shade400
                                    : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),

                  // Profile Section Box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: widget.isDarkMode
                          ? const Color(0xFF181C22)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 55,
                              height: 55,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.blue,
                                  width: 2,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(30),
                                child: _buildDrawerAvatar(),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _profileName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: widget.isDarkMode
                                          ? Colors.white
                                          : Colors.black,
                                    ),
                                  ),
                                  if (_profileUsername.isNotEmpty)
                                    Text(
                                      "@$_profileUsername",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.blue,
                                        fontSize: 13,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 18,
                                color: widget.isDarkMode
                                    ? Colors.white54
                                    : Colors.black54,
                              ),
                              onPressed: () async {
                                _closeDrawer();
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const UserProfile(),
                                  ),
                                );
                                if (!mounted) return;
                                await loadProfileImage();
                                await _loadDrawerProfile();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Inner AI Banner Card
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1D1B4C), Color(0xFF162A70)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome,
                                color: Colors.purpleAccent,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "AmxConnect AI",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      "Smart Communication Platform\nPowered by Amagnix",
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.blue.shade600,
                                child: const Icon(
                                  Icons.chevron_right,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 2. Scrollable Menu Items
            Expanded(
              child: ScrollConfiguration(
                behavior: const MaterialScrollBehavior().copyWith(
                  dragDevices: {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                  },
                ),
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _buildDrawerItem(
                      Icons.home_rounded,
                      "Home",
                      Colors.blue,
                      true,
                    ),
                    _buildDrawerItem(
                      Icons.smart_toy_rounded,
                      "AI Hub",
                      const Color.fromARGB(255, 113, 209, 153),
                      true,
                      onTap: () {
                        _closeDrawer();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AIHubScreen(),
                          ),
                        );
                      },
                    ),
                    _buildDrawerItem(
                      Icons.document_scanner_rounded,
                      "AI Detector",
                      Colors.green,
                      true,
                    ),
                    _buildDrawerItem(
                      Icons.people_alt_rounded,
                      "Friends",
                      Colors.orange,
                      true,
                    ),
                    _buildDrawerItem(
                      Icons.notifications_rounded,
                      "Notifications",
                      Colors.amber,
                      true,
                    ),
                    _buildDrawerItem(
                      Icons.bookmark_rounded,
                      "Saved",
                      Colors.pinkAccent,
                      true,
                    ),
                    Divider(
                      color: widget.isDarkMode ? Colors.white10 : Colors.black,
                      height: 20,
                    ),
                    _buildDrawerItem(
                      Icons.palette_rounded,
                      "Personalization",
                      Colors.deepPurpleAccent,
                      true,
                    ),
                    ListTile(
                      horizontalTitleGap: 12,
                      leading: Icon(
                        Icons.dark_mode_rounded,
                        color: widget.isDarkMode
                            ? Colors.white70
                            : Colors.black54,
                      ),
                      title: Text(
                        "Dark Mode",
                        style: TextStyle(
                          color: widget.isDarkMode
                              ? Colors.white
                              : Colors.black,
                          fontSize: 15,
                        ),
                      ),
                      trailing: Switch(
                        value: widget.isDarkMode,
                        activeThumbColor: Colors.blue,
                        onChanged: (value) {
                          widget.onThemeChanged(value);
                        },
                      ),
                    ),
                    _buildDrawerItem(
                      Icons.settings_rounded,
                      "Settings",
                      Colors.blueGrey,
                      true,
                    ),
                    Divider(
                      color: widget.isDarkMode ? Colors.white10 : Colors.black,
                      height: 20,
                    ),
                    _buildDrawerItem(
                      Icons.help_center_rounded,
                      "Help and Support",
                      const Color.fromARGB(255, 61, 126, 170),
                      true,
                      onTap: () {
                        _closeDrawer();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const Helpandsupport(),
                          ),
                        );
                      },
                    ),
                    _buildDrawerItem(
                      Icons.info_rounded,
                      "About AmxConnect",
                      const Color.fromARGB(255, 113, 209, 153),
                      true,
                      onTap: () {
                        _closeDrawer();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AboutAmxConnectScreen(),
                          ),
                        );
                      },
                    ),
                    Divider(
                      color: widget.isDarkMode ? Colors.white10 : Colors.black,
                      height: 20,
                    ),
                    _buildDrawerItem(
                      Icons.logout_rounded,
                      "Logout",
                      Colors.redAccent,
                      false,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Priority: Supabase avatar > purani local image > default icon
  Widget _buildDrawerAvatar() {
    const fallback = Icon(Icons.person, size: 30);

    if (_profileAvatarUrl != null) {
      return Image.network(
        _profileAvatarUrl!,
        key: ValueKey(_profileAvatarUrl),
        fit: BoxFit.cover,
        errorBuilder: (c, e, s) => fallback,
      );
    }
    if (_profileImageBytes != null) {
      return Image.memory(_profileImageBytes!, fit: BoxFit.cover);
    }
    return Image.asset(
      "assets/usericon.png",
      fit: BoxFit.cover,
      errorBuilder: (c, e, s) => fallback,
    );
  }

  Widget _buildChatsTab(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 70,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.menu_rounded,
            color: widget.isDarkMode ? Colors.white : Colors.black87,
          ),
          onPressed: _openDrawer,
        ),
        title: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 27),
              child: Image.asset(
                "assets/logo.png",
                height: 38,
                errorBuilder: (c, e, s) => const SizedBox(),
              ),
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.isDarkMode
                  ? [
                      const Color.fromARGB(255, 0, 0, 0),
                      const Color.fromARGB(255, 0, 0, 0),
                    ]
                  : [Colors.white, const Color.fromARGB(255, 126, 219, 255)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 100.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [
                        Color.fromARGB(255, 46, 255, 158),
                        Color.fromARGB(255, 0, 123, 224),
                      ],
                    ).createShader(bounds),
                    child: const Text(
                      "AmxConnect",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Text(
                    "• AI Powered Message",
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.bold,
                      color: widget.isDarkMode ? Colors.white : Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Dark Mode Toggle
                GestureDetector(
                  onTap: () {
                    widget.onThemeChanged(!widget.isDarkMode);
                  },
                  child: Container(
                    width: 40,
                    height: 18,
                    decoration: BoxDecoration(
                      color: widget.isDarkMode
                          ? const Color(0xFF3A3A3A)
                          : const Color(0xFFFFD54F),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: 3,
                          top: 3,
                          child: Icon(
                            Icons.light_mode,
                            size: 11,
                            color: widget.isDarkMode
                                ? Colors.grey
                                : Colors.orange.shade700,
                          ),
                        ),
                        Positioned(
                          right: 3,
                          top: 3,
                          child: Icon(
                            Icons.dark_mode,
                            size: 11,
                            color: widget.isDarkMode
                                ? Colors.white
                                : Colors.brown,
                          ),
                        ),
                        AnimatedAlign(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                          alignment: widget.isDarkMode
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            width: 14,
                            height: 14,
                            margin: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: widget.isDarkMode
                                  ? Colors.white
                                  : const Color(0xFFFFA000),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // 2. User Profile Icon
                InkWell(
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const UserProfile(),
                      ),
                    );
                    if (!mounted) return;
                    await loadProfileImage();
                    await _loadDrawerProfile();
                  },
                  borderRadius: BorderRadius.circular(35),
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.isDarkMode
                            ? Colors.white24
                            : Colors.black12,
                        width: 2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(35),
                      child: SizedBox(
                        width: 70,
                        height: 70,
                        child: _buildDrawerAvatar(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Container(
        color: widget.isDarkMode
            ? const Color(0xff121212)
            : Colors.grey.shade50,
        child: SafeArea(
          child: Column(
            children: [
              // --- 1. Search bar ---
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: widget.isDarkMode ? Colors.grey : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(
                                widget.isDarkMode ? 0.2 : 0.04,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          onChanged: (value) {
                            // Supabase search logic yahan aayega
                          },
                          style: TextStyle(
                            color: widget.isDarkMode
                                ? Colors.white
                                : Colors.black87,
                          ),
                          decoration: InputDecoration(
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: Colors.grey.shade400,
                            ),
                            hintText: "Search chats or users...",
                            hintStyle: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 15,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 11,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: widget.isDarkMode
                          ? Colors.blue.withOpacity(0.15)
                          : Colors.blue.shade50,
                      child: const Icon(
                        Icons.tune_rounded,
                        color: Colors.blue,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),

              // --- 2. Story bar ---
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: SizedBox(
                  height: 100,
                  child: ScrollConfiguration(
                    behavior: const MaterialScrollBehavior().copyWith(
                      dragDevices: {
                        PointerDeviceKind.touch,
                        PointerDeviceKind.mouse,
                      },
                    ),
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: 15,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 16),
                            child: Column(
                              children: [
                                Stack(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.grey.withOpacity(0.3),
                                          width: 1,
                                        ),
                                      ),
                                      child: const CircleAvatar(
                                        radius: 26,
                                        backgroundImage: AssetImage(
                                          "assets/usericon.png",
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        decoration: const BoxDecoration(
                                          color: Colors.blue,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Padding(
                                          padding: EdgeInsets.all(3.0),
                                          child: Icon(
                                            Icons.add,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  "My Story",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: widget.isDarkMode
                                        ? Colors.grey.shade400
                                        : Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: Column(
                            children: [
                              Stack(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(2.5),
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.purple,
                                          Colors.pink,
                                          Colors.orange,
                                          Colors.amber,
                                        ],
                                      ),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: widget.isDarkMode
                                            ? const Color(0xff121212)
                                            : Colors.white,
                                      ),
                                      child: const CircleAvatar(
                                        radius: 24,
                                        backgroundImage: AssetImage(
                                          "assets/usericon.png",
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 2,
                                    right: 2,
                                    child: Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: widget.isDarkMode
                                              ? const Color(0xff121212)
                                              : Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "User $index",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: widget.isDarkMode
                                      ? Colors.grey.shade300
                                      : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),

              // --- 3. Real Supabase-backed chat list ---
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: widget.isDarkMode
                        ? Colors.black.withOpacity(0.15)
                        : Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                    boxShadow: [
                      if (!widget.isDarkMode)
                        BoxShadow(
                          color: Colors.grey.shade200,
                          blurRadius: 15,
                          offset: const Offset(0, -5),
                        ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                    child: RealChatsList(isDarkMode: widget.isDarkMode),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _footerIndex,
            children: [
              _buildChatsTab(context), // 0 - Chats
              const AIHubScreen(), // 1 - AI Hub
              ContactsScreen(), // 2 - Contacts
              const UserProfile(), // 3 - Profile
            ],
          ),

          // Glowing orb — footer ke saath upar/neeche move hota hai
          // Glowing orb — sirf Chats tab par
          if (_footerIndex == 0)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOutCubic,
              right: 18,
              bottom: _footerVisible ? 104 : 24,
              child: _buildAmagnixOrb(),
            ),

          if (_footerIndex == 0) _buildFabMenu(),

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SlideTransition(
              position: _footerSlide,
              child: SafeArea(top: false, child: _buildFooterNav()),
            ),
          ),
          // Drawer backdrop
          AnimatedBuilder(
            animation: _drawerController,
            builder: (context, child) {
              if (_drawerController.value == 0) {
                return const SizedBox.shrink();
              }
              return GestureDetector(
                onTap: _closeDrawer,
                child: Container(
                  color: Colors.black.withOpacity(
                    0.45 * _drawerController.value,
                  ),
                ),
              );
            },
          ),

          // Drawer panel
          SlideTransition(
            position: _drawerSlide,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: _drawerWidth,
                height: double.infinity,
                child: _buildDrawerContent(context),
              ),
            ),
          ),

          // Footer — slide animation ke saath

          // Footer hidden ho toh neeche se upar swipe karne wali strip
          if (!_footerVisible)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 36,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onVerticalDragUpdate: (details) {
                  if (details.delta.dy < -4) _showFooter();
                },
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          // Drawer backdrop
          AnimatedBuilder(
            animation: _drawerController,
            builder: (context, child) {
              if (_drawerController.value == 0) {
                return const SizedBox.shrink();
              }

              return GestureDetector(
                onTap: _closeDrawer,
                child: Container(
                  color: Colors.black.withOpacity(
                    0.45 * _drawerController.value,
                  ),
                ),
              );
            },
          ),
          SlideTransition(
            position: _drawerSlide,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: _drawerWidth,
                height: double.infinity,
                child: _buildDrawerContent(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DottedRingPainter extends CustomPainter {
  final double progress;

  _DottedRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    const dotCount = 18;

    for (int i = 0; i < dotCount; i++) {
      final angle = (2 * pi * i) / dotCount;
      final dotRadius = 1.6 + (1.4 * progress);
      final dx = center.dx + radius * cos(angle);
      final dy = center.dy + radius * sin(angle);

      canvas.drawCircle(
        Offset(dx, dy),
        dotRadius,
        Paint()
          ..color = const Color(0xFF3B82F6).withValues(alpha: 0.35 + 0.45 * progress),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DottedRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
