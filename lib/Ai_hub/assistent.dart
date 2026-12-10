// ignore: unused_import
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'chat_service.dart';

// ----------------------------------------------------------------------
// IMPORTANT: apna logo asset path yahan set karo, aur pubspec.yaml ke
// `flutter: assets:` section me bhi register karna mat bhoolna, jaise:
//   flutter:
//     assets:
//       - assets/amaginxlogo.png
// ----------------------------------------------------------------------
const String kLogoAssetPath = 'assets/amagnixlogo.png';

// ----------------------------------------------------------------------
// Message model
// ----------------------------------------------------------------------
class ChatMessage {
  final String sender; // 'user' ya 'ai'
  final String message;
  ChatMessage({required this.sender, required this.message});
}

// ----------------------------------------------------------------------
// Colors / theme constants — image ke design se match kiye gaye
// ----------------------------------------------------------------------
class AppColors {
  static const bg = Color(0xFF0B1220);
  static const card = Color(0xFF141B2E);
  static const cardBorder = Color(0x14FFFFFF);
  static const blue = Color(0xFF3B82F6);
  static const blueLight = Color(0xFF60A5FA);
  static const purple = Color(0xFF8B5CF6);
  static const green = Color(0xFF22C55E);
  static const orange = Color(0xFFF59E0B);
  static const textGrey = Color(0xFF9AA5B8);
}

class QuickAction {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final String prompt;
  const QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.prompt,
  });
}

const List<QuickAction> _quickActions = [
  QuickAction(
    icon: Icons.chat_bubble_outline_rounded,
    title: "Messaging",
    subtitle: "Help with messages",
    color: AppColors.blue,
    prompt: "How do I use Messaging?",
  ),
  QuickAction(
    icon: Icons.smart_toy_outlined,
    title: "AI Tools",
    subtitle: "Explore AI features",
    color: AppColors.purple,
    prompt: "What AI tools are available?",
  ),
  QuickAction(
    icon: Icons.shield_outlined,
    title: "Privacy",
    subtitle: "Privacy & security",
    color: AppColors.green,
    prompt: "Tell me about privacy & security.",
  ),
  QuickAction(
    icon: Icons.auto_awesome_outlined,
    title: "New Features",
    subtitle: "What's new?",
    color: AppColors.orange,
    prompt: "What's new in AmxConnect?",
  ),
];

// ----------------------------------------------------------------------
// Chat screen
// ----------------------------------------------------------------------
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ChatService _chatService = ChatService();

  final List<ChatMessage> _messages = [];
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleQuickAction(QuickAction action) {
    HapticFeedback.selectionClick();
    _controller.text = action.prompt;
    sendMessage();
  }

  void sendMessage() async {
    final String text = _controller.text.trim();
    if (text.isEmpty) return;

    HapticFeedback.lightImpact();
    _controller.clear();

    setState(() {
      _messages.add(ChatMessage(sender: "user", message: text));
      _isLoading = true;
    });

    _scrollDown();

    try {
      final String reply = await _chatService.sendMessage(text);
      setState(() {
        _messages.add(ChatMessage(sender: "ai", message: reply));
      });
    } catch (e) {
      setState(() {
        _messages.add(
          ChatMessage(
            sender: "ai",
            message: "Something error on it. please try again.",
          ),
        );
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
      _scrollDown();
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 160,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                controller: _scrollController,
                // Bouncy physics = iPhone jaisi smooth scroll feel
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  _buildWelcomeHero(),
                  const SizedBox(height: 20),
                  _buildQuickActionsGrid(),
                  const SizedBox(height: 18),
                  _buildTodayDivider(),
                  ..._messages.map(
                    (m) => _AnimatedBubble(child: _buildBubble(m)),
                  ),
                  if (_isLoading)
                    const _AnimatedBubble(child: _TypingIndicator()),
                ],
              ),
            ),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  // ---------------- Header ----------------
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.maybePop(context),
          ),
          _RobotAvatar(size: 42),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "AI Assistant",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                Text(
                  "Helping you use AmxConnect",
                  style: TextStyle(color: AppColors.textGrey, fontSize: 12.5),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.green,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                "Online",
                style: TextStyle(color: AppColors.green, fontSize: 12.5),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white70),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  // ---------------- Welcome hero ----------------
  Widget _buildWelcomeHero() {
    return Column(
      children: [
        const SizedBox(height: 8),
        const _GlowingLogoSquare(),
        const SizedBox(height: 18),
        RichText(
          textAlign: TextAlign.center,
          text: const TextSpan(
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            children: [
              TextSpan(text: "Hi! I'm "),
              TextSpan(
                text: "AmxConnect",
                style: TextStyle(color: AppColors.blueLight),
              ),
              TextSpan(text: " AI Assistant."),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "How can I help you today?",
          style: TextStyle(color: AppColors.textGrey, fontSize: 14),
        ),
      ],
    );
  }

  // ---------------- Quick action row ----------------
  Widget _buildQuickActionsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(_quickActions.length * 2 - 1, (i) {
          if (i.isOdd) return const SizedBox(width: 8);
          final a = _quickActions[i ~/ 2];
          return Expanded(
            child: _QuickActionCard(
              action: a,
              onTap: () => _handleQuickAction(a),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTodayDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: AppColors.cardBorder)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              "Today",
              style: TextStyle(color: AppColors.textGrey, fontSize: 12),
            ),
          ),
          Expanded(child: Container(height: 1, color: AppColors.cardBorder)),
        ],
      ),
    );
  }

  // ---------------- Chat bubble ----------------
  Widget _buildBubble(ChatMessage chatItem) {
    final bool isUser = chatItem.sender == "user";
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          gradient: isUser
              ? const LinearGradient(
                  colors: [AppColors.blue, AppColors.blueLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isUser ? null : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          boxShadow: isUser
              ? [
                  BoxShadow(
                    color: AppColors.blue.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          chatItem.message,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15.5,
            height: 1.35,
          ),
        ),
      ),
    );
  }

  // ---------------- Input bar ----------------
  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      color: AppColors.bg,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            icon: const Icon(
              Icons.attach_file_rounded,
              color: AppColors.textGrey,
            ),
            onPressed: () {},
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              minLines: 1,
              maxLines: 5,
              style: const TextStyle(color: Colors.white),
              onSubmitted: (_) => sendMessage(),
              decoration: InputDecoration(
                hintText: "Type your question...",
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true,
                fillColor: Colors.white.withOpacity(0.08),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: sendMessage,
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.blue, AppColors.blueLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------------
// Glowing logo square (welcome hero) — pulsing glow animation around
// the user's own brand logo image
// ----------------------------------------------------------------------
class _GlowingLogoSquare extends StatefulWidget {
  const _GlowingLogoSquare();

  @override
  State<_GlowingLogoSquare> createState() => _GlowingLogoSquareState();
}

class _GlowingLogoSquareState extends State<_GlowingLogoSquare>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final glow = 0.35 + (_ctrl.value * 0.35);
        return Container(
          width: 108,
          height: 108,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.blue.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: AppColors.blue.withValues(alpha: glow),
                blurRadius: 44,
                spreadRadius: 4,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: _LogoImage(),
            ),
          ),
        );
      },
    );
  }
}

// ----------------------------------------------------------------------
// User's logo image — with a graceful fallback icon if the asset isn't
// found yet (e.g. not added to pubspec.yaml)
// ----------------------------------------------------------------------
class _LogoImage extends StatelessWidget {
  const _LogoImage();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      kLogoAssetPath,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => const Icon(
        Icons.image_not_supported_outlined,
        color: AppColors.textGrey,
      ),
    );
  }
}

// Small header avatar — circular, shows the user's logo with a soft glow
class _RobotAvatar extends StatelessWidget {
  final double size;
  const _RobotAvatar({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.card,
        border: Border.all(color: AppColors.blue.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: AppColors.blue.withValues(alpha: 0.35),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.16),
      child: ClipOval(child: _LogoImage()),
    );
  }
}

// ----------------------------------------------------------------------
// Quick action card
// ----------------------------------------------------------------------
class _QuickActionCard extends StatefulWidget {
  final QuickAction action;
  final VoidCallback onTap;
  const _QuickActionCard({required this.action, required this.onTap});

  @override
  State<_QuickActionCard> createState() => _QuickActionCardState();
}

class _QuickActionCardState extends State<_QuickActionCard> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    final a = widget.action;
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.96),
      onTapUp: (_) => setState(() => _scale = 1),
      onTapCancel: () => setState(() => _scale = 1),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: a.color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(a.icon, color: a.color, size: 15),
              ),
              const SizedBox(height: 10),
              Text(
                a.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 10.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                a.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textGrey,
                  fontSize: 8.8,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------
// Typing indicator — "AI Assistant is typing" with animated dots
// ----------------------------------------------------------------------
class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double _dotOpacity(int index) {
    final t = (_ctrl.value + (index * 0.2)) % 1.0;
    return 0.3 + (0.7 * (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "AI Assistant is typing",
              style: TextStyle(color: AppColors.textGrey, fontSize: 12.5),
            ),
            const SizedBox(width: 8),
            AnimatedBuilder(
              animation: _ctrl,
              builder: (context, child) => Row(
                children: List.generate(3, (i) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Opacity(
                      opacity: _dotOpacity(i),
                      child: const CircleAvatar(
                        radius: 3,
                        backgroundColor: AppColors.blueLight,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------
// Fade + slide-in wrapper for new bubbles (smooth iOS-like entrance)
// ----------------------------------------------------------------------
class _AnimatedBubble extends StatefulWidget {
  final Widget child;
  const _AnimatedBubble({required this.child});

  @override
  State<_AnimatedBubble> createState() => _AnimatedBubbleState();
}

class _AnimatedBubbleState extends State<_AnimatedBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
