import 'package:material_ui/material_ui.dart';
// ignore: unused_import
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// 🔗 Ek profile link (Instagram, WhatsApp, GitHub, wagera) ka data +
// uska URL type karne ke liye controller. Yaad rahe: controller ko
// dispose zaroor karna hai jab row remove ho ya screen band ho.
class _LinkEntry {
  String platform;
  final TextEditingController urlController;

  _LinkEntry({required this.platform, String initialUrl = ''})
    : urlController = TextEditingController(text: initialUrl);

  void dispose() => urlController.dispose();
}

class UserProfile extends StatefulWidget {
  const UserProfile({super.key});

  @override
  State<UserProfile> createState() => _UserProfileState();
}

class _UserProfileState extends State<UserProfile> {
  final supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  late final String _userId;
  late String _randomHeading;

  bool _isLoading = true;
  bool _isSaving = false;

  // 🖼️ Profile photo — jab tak save nahi hota, sirf locally preview hota hai
  Uint8List? _pickedAvatarBytes;
  String? _avatarUrl; // Supabase Storage se already-saved avatar

  // 🔗 Dynamic links list (Instagram/WhatsApp jaise multiple links)
  final List<_LinkEntry> _links = [];

  static const List<Map<String, String>> _platforms = [
    {'id': 'instagram', 'label': 'Instagram', 'emoji': '📷'},
    {'id': 'whatsapp', 'label': 'WhatsApp', 'emoji': '💬'},
    {'id': 'twitter', 'label': 'Twitter / X', 'emoji': '🐦'},
    {'id': 'youtube', 'label': 'YouTube', 'emoji': '🎥'},
    {'id': 'github', 'label': 'GitHub', 'emoji': '💻'},
    {'id': 'website', 'label': 'Website', 'emoji': '🌐'},
    {'id': 'other', 'label': 'Other', 'emoji': '🔗'},
  ];

  Map<String, String> _platformInfo(String id) {
    return _platforms.firstWhere(
      (p) => p['id'] == id,
      orElse: () => _platforms.last,
    );
  }

  final List<String> _headings = [
    "Edit your profile ✨",
    "Complete your profile 🚀",
    "Add a profile picture 📸",
    "Tell us about yourself 👋",
    "Make your profile stand out 🌟",
    "Update your information 📝",
    "Personalize your profile 🎨",
    "Add your bio ✍️",
    "Show your personality 😎",
    "Keep your profile fresh 🔄",
    "Add your interests ❤️",
    "Let people know you better 🤝",
    "Complete your journey 🎯",
    "Add more details 📋",
    "Build your identity 🏆",
    "Update your status 💫",
    "Share your story 📖",
    "Add your favorite things ⭐",
    "Make a great first impression 👀",
    "Your profile deserves attention 🔥",
    "Upload a new photo 📷",
    "Add something unique 🌈",
    "Express yourself 💭",
    "Customize your profile 🎯",
    "Make your account shine ✨",
    "Tell your story today 📚",
    "Add a personal touch 🎨",
    "Keep your profile updated 🔔",
    "Add your achievements 🏅",
    "Let your profile speak 🗣️",
    "Add more about you 🙌",
    "Enhance your profile 🚀",
    "Create your vibe 😍",
    "Share your passions ❤️",
    "Build a better profile 🔥",
    "Add a cool bio 😎",
    "Show what matters to you 🌟",
    "Keep things current 📅",
    "Add your hobbies 🎮",
    "Let others discover you 🔍",
    "Finish setting up your profile ⚡",
    "Add a little magic ✨",
    "Make your profile complete ✅",
    "Stand out from the crowd 🌈",
    "Give your profile a boost 🚀",
    "Add some personality 😁",
    "Your profile needs you 👀",
    "Update your profile today 📲",
    "Make it uniquely yours 💎",
    "Add your favorite quote 💬",
    "Bring your profile to life 🌱",
  ];

  @override
  void initState() {
    super.initState();
    _randomHeading = _headings[Random().nextInt(_headings.length)];
    _userId = supabase.auth.currentUser?.id ?? '';
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    for (final link in _links) {
      link.dispose();
    }
    super.dispose();
  }

  // ============================================================
  // 📥 LOAD — Supabase se existing profile data laata hai
  // ============================================================
  Future<void> _loadProfile() async {
    if (_userId.isEmpty) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showToast(
          "User login nahi hai, profile load nahi ho sakti",
          isError: true,
        );
      }
      return;
    }

    try {
      final data = await supabase
          .from('profiles')
          .select()
          .eq('id', _userId)
          .maybeSingle();

      if (data != null) {
        _nameController.text = (data['name'] ?? '').toString();
        _usernameController.text = (data['username'] ?? '').toString();
        _bioController.text = (data['bio'] ?? '').toString();
        _avatarUrl = data['avatar_url']?.toString();

        final rawLinks = data['links'];
        if (rawLinks is List) {
          for (final item in rawLinks) {
            if (item is Map) {
              _links.add(
                _LinkEntry(
                  platform: (item['platform'] ?? 'website').toString(),
                  initialUrl: (item['url'] ?? '').toString(),
                ),
              );
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        _showToast("Profile load nahi ho payi: $e", isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ============================================================
  // 🖼️ AVATAR PICK — sirf locally preview, upload Save par hoga
  // ============================================================
  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 800,
      );

      if (pickedFile != null) {
        final Uint8List bytes = await pickedFile.readAsBytes();
        setState(() => _pickedAvatarBytes = bytes);
      }
    } catch (e) {
      if (mounted) {
        _showToast("Image pick nahi ho payi: $e", isError: true);
      }
    }
  }

  void _generateBioWithAI() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xff2D2D34),
        duration: const Duration(seconds: 2),
        content: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.purpleAccent, size: 18),
            SizedBox(width: 10),
            Text(
              'AI Writer jald aayega ✨',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 🔗 LINKS — add/remove row, platform picker
  // ============================================================
  void _addLinkRow() {
    setState(() {
      _links.add(_LinkEntry(platform: 'website'));
    });
  }

  void _removeLinkRow(int index) {
    setState(() {
      _links[index].dispose();
      _links.removeAt(index);
    });
  }

  void _showPlatformPicker(int index) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xff1A1A1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade700,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 8),
            ..._platforms.map(
              (p) => ListTile(
                leading: Text(
                  p['emoji']!,
                  style: const TextStyle(fontSize: 20),
                ),
                title: Text(
                  p['label']!,
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () {
                  setState(() => _links[index].platform = p['id']!);
                  Navigator.pop(ctx);
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 💾 SAVE — validate, avatar upload, username uniqueness, upsert
  // ============================================================
  Future<void> _saveProfile() async {
    if (_userId.isEmpty) {
      _showToast("User login nahi hai", isError: true);
      return;
    }

    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
    final bio = _bioController.text.trim();

    if (name.isEmpty) {
      _showToast("Naam khaali nahi ho sakta", isError: true);
      return;
    }

    final usernameRegex = RegExp(r'^[a-zA-Z0-9_.]{3,20}$');
    if (!usernameRegex.hasMatch(username)) {
      _showToast(
        "Username sirf letters/numbers/_/. ho sakte hain (3-20 characters)",
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      // 🔍 Username kisi aur ne to nahi le rakha
      final existing = await supabase
          .from('profiles')
          .select('id')
          .eq('username', username)
          .maybeSingle();

      if (existing != null && existing['id'] != _userId) {
        if (mounted) {
          _showToast(
            "Ye username pehle se liya hua hai, koi aur try karo",
            isError: true,
          );
          setState(() => _isSaving = false);
        }
        return;
      }

      // 📤 Naya avatar select hua hai to Supabase Storage par upload karo
      String? avatarUrl = _avatarUrl;
      if (_pickedAvatarBytes != null) {
        final path = '$_userId/avatar.jpg';
        await supabase.storage
            .from('avatars')
            .uploadBinary(
              path,
              _pickedAvatarBytes!,
              fileOptions: const FileOptions(
                upsert: true,
                contentType: 'image/jpeg',
              ),
            );
        final publicUrl = supabase.storage.from('avatars').getPublicUrl(path);
        // Cache-busting query param taaki purani cached image na dikhe
        avatarUrl = '$publicUrl?t=${DateTime.now().millisecondsSinceEpoch}';
      }

      final linksJson = _links
          .where((l) => l.urlController.text.trim().isNotEmpty)
          .map(
            (l) => {'platform': l.platform, 'url': l.urlController.text.trim()},
          )
          .toList();

      await supabase.from('profiles').upsert({
        'id': _userId,
        'name': name,
        'username': username,
        'bio': bio,
        'avatar_url': avatarUrl,
        'links': linksJson,
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        _showToast("Profile save ho gaya ✅", icon: Icons.check_circle_outline);
        final updated = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => const UserProfile()),
        );
        if (updated == true && mounted) {
          await _loadProfile(); // apna refresh function
        }
      }
    } catch (e) {
      if (mounted) {
        _showToast("Save nahi hua: $e", isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showToast(
    String message, {
    IconData icon = Icons.info_outline,
    bool isError = false,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xff2D2D34),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isError
                ? Colors.redAccent.withOpacity(0.4)
                : Colors.blueAccent.withOpacity(0.3),
          ),
        ),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 2),
        content: Row(
          children: [
            Icon(
              icon,
              color: isError ? Colors.redAccent : Colors.blueAccent,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 0, 0, 0),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 0, 0, 0),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: Stack(
          children: [
            Positioned(
              top: 10,
              left: 93,
              child: Image.asset(
                'assets/logo.png',
                height: 41,
                width: 41,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox(width: 41, height: 41),
              ),
            ),
            const Positioned(
              top: 12,
              left: 150,
              child: Text(
                "User Profile",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.blue))
          : GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 24.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 20.0),
                        child: Text(
                          _randomHeading,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Stack(
                          children: [
                            Container(
                              width: 116,
                              height: 116,
                              decoration: const BoxDecoration(
                                color: Color(0xff222226),
                                shape: BoxShape.circle,
                              ),
                              child: ClipOval(child: _buildAvatarImage()),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 2,
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: const BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.edit,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xff1A1A1E),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Column(
                        children: [
                          _buildCleanField(
                            label: "Name",
                            hint: "Enter your name",
                            controller: _nameController,
                          ),
                          const Divider(color: Colors.white10, height: 1),
                          _buildCleanField(
                            label: "Username",
                            hint: "Enter your username",
                            controller: _usernameController,
                            prefixText: '@',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 🔗 LINKS SECTION — dynamic, Instagram/WhatsApp jaise multiple
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xff1A1A1E),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Links",
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              GestureDetector(
                                onTap: _addLinkRow,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.blueAccent.withOpacity(0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.add,
                                        size: 14,
                                        color: Colors.blueAccent,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        "Add Link",
                                        style: TextStyle(
                                          color: Colors.blueAccent,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_links.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: Text(
                                "Abhi koi link nahi joda gaya. Instagram, WhatsApp, GitHub jaise links add karo.",
                                style: TextStyle(
                                  color: Colors.white24,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ...List.generate(
                            _links.length,
                            (index) => _buildLinkRow(index),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xff1A1A1E),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Bio",
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              GestureDetector(
                                onTap: _generateBioWithAI,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.purple.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.purpleAccent.withOpacity(
                                        0.3,
                                      ),
                                      width: 1,
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.auto_awesome,
                                        size: 12,
                                        color: Colors.purpleAccent,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        "AI Writer",
                                        style: TextStyle(
                                          color: Colors.purpleAccent,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _bioController,
                            maxLines: 3,
                            maxLength: 150,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                            buildCounter: _emptyCounter,
                            decoration: const InputDecoration(
                              hintText: "Tell us about yourself...",
                              hintStyle: TextStyle(
                                color: Colors.white24,
                                fontSize: 15,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          disabledBackgroundColor: Colors.blue.withOpacity(0.5),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isSaving ? null : _saveProfile,
                        child: _isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                "Save Changes",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAvatarImage() {
    if (_pickedAvatarBytes != null) {
      return Image.memory(_pickedAvatarBytes!, fit: BoxFit.cover);
    }
    if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      return Image.network(
        _avatarUrl!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.account_circle, size: 116, color: Colors.grey),
      );
    }
    return Image.asset(
      'assets/usericon.png',
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          const Icon(Icons.account_circle, size: 116, color: Colors.grey),
    );
  }

  Widget _buildLinkRow(int index) {
    final link = _links[index];
    final info = _platformInfo(link.platform);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          // Platform selector (tap se bottom sheet khulti hai)
          GestureDetector(
            onTap: () => _showPlatformPicker(index),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xff222226),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Text(info['emoji']!, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_drop_down,
                    color: Colors.white38,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          // URL text field
          Expanded(
            child: TextField(
              controller: link.urlController,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                hintText: '${info['label']} link ya username',
                hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                filled: true,
                fillColor: const Color(0xff222226),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () => _removeLinkRow(index),
            icon: const Icon(
              Icons.close_rounded,
              color: Colors.redAccent,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCleanField({
    required String label,
    required String hint,
    required TextEditingController controller,
    String? prefixText,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white24, fontSize: 14),
              prefixText: prefixText,
              prefixStyle: const TextStyle(color: Colors.white54, fontSize: 15),
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
            ),
          ),
        ],
      ),
    );
  }
}

Widget? _emptyCounter(
  BuildContext context, {
  required int currentLength,
  required int? maxLength,
  required bool isFocused,
}) => null;
