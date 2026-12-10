import 'package:AmxConnect_ui/Screens/Chat_area.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// 🍎 CUSTOM IOS SCROLL BEHAVIOR
class IosStyleScrollBehavior extends MaterialScrollBehavior {
  const IosStyleScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
  };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }
}

// --- USER MODEL ---
class UserModel {
  final String id;
  final String name;
  final String username;
  final String status;
  final bool isOnline;
  final String? avatarUrl;

  UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.status,
    required this.isOnline,
    this.avatarUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      name:
          json['name'] ??
          json['full_name'] ??
          json['username'] ??
          'Unknown User',
      username: json['username'] ?? '',
      status:
          json['status'] ??
          json['about'] ??
          'Hey there! I am using AmxConnect.',
      isOnline: json['is_online'] ?? json['is_active'] ?? false,
      avatarUrl: json['avatar_url'] ?? json['profile_pic'],
    );
  }
}

class ContactsScreen extends StatefulWidget {
  final bool openAddContact;

  const ContactsScreen({super.key, this.openAddContact = false});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final _supabase = Supabase.instance.client;

  void initState() {
    super.initState();

    // Agar openAddContact true hai to screen khulte hi dialog khol do
    if (widget.openAddContact) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openAddContactDialog();
      });
    }
  }

  // ⚡ FETCH LOGGED-IN USER'S SAVED CONTACTS FROM SUPABASE
  // 1. Load Contacts Function (With Explicit FK Relationship)
  // ⚡ FETCH LOGGED-IN USER'S SAVED CONTACTS FROM SUPABASE
  // ⚡ FETCH LOGGED-IN USER'S SAVED CONTACTS FROM SUPABASE
  Future<List<UserModel>> fetchMyContacts() async {
    final myId = _supabase.auth.currentUser?.id;

    if (myId == null) {
      throw Exception("User not logged in!");
    }

    try {
      final response = await _supabase
          .from('user_contacts')
          .select('''
      id,
      contact_id,
      profiles:contact_id (
        id,
        username,
        avatar_url
      )
    ''')
          .eq('user_id', myId);

      final List<dynamic> contactRows = response;
      if (contactRows.isEmpty) return [];

      // ✅ Seedha joined profiles data se UserModel banao, alag 'users' query ki zaroorat nahi
      List<UserModel> contacts = contactRows
          .where((row) => row['profiles'] != null)
          .map(
            (row) =>
                UserModel.fromJson(row['profiles'] as Map<String, dynamic>),
          )
          .toList();

      contacts.sort((a, b) => a.name.compareTo(b.name));
      return contacts;
    } catch (e) {
      debugPrint("Fetch Error: $e");
      rethrow;
    }
  }

  // 🔍 ADD FRIEND BY USERNAME FUNCTION
  Future<void> addContactByUsername(String usernameInput) async {
    final cleanUsername = usernameInput.trim().replaceAll('@', '');
    if (cleanUsername.isEmpty) return;

    final currentUserId = _supabase.auth.currentUser?.id;
    if (currentUserId == null) return;

    try {
      final searchResult = await _supabase
          .from('profiles')
          .select('id, name, username')
          .ilike('username', cleanUsername)
          .maybeSingle();

      if (searchResult == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "User '@$cleanUsername' nahi mila! Username check karein.",
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      final String targetUserId = searchResult['id'];

      if (targetUserId == currentUserId) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Aap khud ko add nahi kar sakte!")),
          );
        }
        return;
      }

      await _supabase.from('user_contacts').insert({
        'user_id': currentUserId,
        'contact_id': targetUserId,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "${searchResult['name'] ?? cleanUsername} contact me add ho gaya! 🎉",
            ),
            backgroundColor: Colors.green,
          ),
        );
      }

      setState(() {});
    } catch (e) {
      String errorMsg = "Error: $e";
      if (e.toString().contains('23505') ||
          e.toString().contains('already exists')) {
        errorMsg = "Ye user pehle se aapki contact list me hai!";
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: Colors.red),
        );
      }
    }
  }

  // 🔍 ADD FRIEND BY USERNAME FUNCTION
  // ignore: unused_element
  void _showSnackBar(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  // 💬 DIALOG TO ENTER USERNAME
  void _openAddContactDialog() {
    final TextEditingController usernameController = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Add Friend by Username',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: usernameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Enter username (e.g. rahul123)',
                      hintStyle: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.alternate_email,
                        color: Colors.blueAccent,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.blueAccent),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (usernameController.text.trim().isEmpty) return;

                          setDialogState(() => isLoading = true);
                          await addContactByUsername(usernameController.text);
                          setDialogState(() => isLoading = false);

                          if (context.mounted) Navigator.pop(context);
                        },
                  child: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Add Friend',
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            ScrollConfiguration(
              behavior: const IosStyleScrollBehavior(),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      _buildHeader(),
                      const SizedBox(height: 20),
                      _buildSearchBar(),
                      const SizedBox(height: 20),
                      _buildActionCardsGrid(),
                      const SizedBox(height: 25),

                      // ⚡ Dynamic Contacts List
                      _buildDynamicContactsSection(),

                      const SizedBox(height: 120),
                    ],
                  ),
                ),
              ),
            ),
            _buildAlphabetSidebar(),
            _buildFloatingActionButton(),
          ],
        ),
      ),
    );
  }

  // --- DYNAMIC CONTACTS SECTION ---
  Widget _buildDynamicContactsSection() {
    return FutureBuilder<List<UserModel>>(
      future: fetchMyContacts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildContactsHeader(0),
              const SizedBox(height: 15),
              for (int i = 0; i < 4; i++) _buildSkeletonUserCard(),
            ],
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Error loading contacts: ${snapshot.error}',
                style: const TextStyle(color: Colors.redAccent, fontSize: 13),
              ),
            ),
          );
        }

        final users = snapshot.data ?? [];

        if (users.isEmpty) {
          return Column(
            children: [
              _buildContactsHeader(0),
              const SizedBox(height: 40),
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.group_add_outlined,
                      color: Colors.grey.shade700,
                      size: 50,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Koi friend add nahi hai!',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '"Add New Contact" par click karke username se search karein.',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        Map<String, List<UserModel>> groupedUsers = {};
        for (var user in users) {
          String firstLetter = user.name.isNotEmpty
              ? user.name[0].toUpperCase()
              : '#';
          if (!groupedUsers.containsKey(firstLetter)) {
            groupedUsers[firstLetter] = [];
          }
          groupedUsers[firstLetter]!.add(user);
        }

        var sortedKeys = groupedUsers.keys.toList()..sort();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildContactsHeader(users.length),
            const SizedBox(height: 15),
            ...sortedKeys.map((letter) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader(letter),
                  ...groupedUsers[letter]!.map(
                    (user) => _buildContactTile(user),
                  ),
                  const SizedBox(height: 10),
                ],
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildSkeletonUserCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.grey.shade900,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 130,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade900,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 180,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade900,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactsHeader(int totalCount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'All Contacts',
          style: TextStyle(
            color: Colors.blueAccent,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Row(
          children: [
            Text(
              '$totalCount contacts',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.grid_view_rounded,
              color: Colors.blueAccent.shade200,
              size: 18,
            ),
          ],
        ),
      ],
    );
  }

  // --- CONTACT TILE (WITH CHAT CLICK) ---
  Widget _buildContactTile(UserModel user) {
    final myId = _supabase.auth.currentUser?.id ?? '';

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatArea(
              userName: user.name,
              friendId: user.id,
              myUserId: myId,
            ),
          ),
        );
      },
      child: Padding(
        // ... baaki same
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF1E293B),
                  backgroundImage:
                      user.avatarUrl != null && user.avatarUrl!.isNotEmpty
                      ? NetworkImage(user.avatarUrl!)
                      : null,
                  child: user.avatarUrl == null || user.avatarUrl!.isEmpty
                      ? Text(
                          user.name.isNotEmpty
                              ? user.name[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.blueAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                if (user.isOnline)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () {
                final myId = _supabase.auth.currentUser?.id ?? '';
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChatArea(
                      userName: user.name,
                      friendId: user.id,
                      myUserId: myId,
                    ),
                  ),
                );
              },
              icon: const Icon(
                Icons.chat_bubble_outline_rounded,
                color: Colors.blueAccent,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String letter) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Text(
        letter,
        style: const TextStyle(
          color: Colors.blueAccent,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.blueAccent.withOpacity(0.5)),
          ),
          child: const Center(
            child: Icon(Icons.blur_on, color: Colors.blueAccent, size: 26),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Contacts',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Connect. Chat. Stay close',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _openAddContactDialog,
          icon: const Icon(Icons.person_add_alt, color: Colors.blueAccent),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF121212),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: TextField(
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search saved contacts...',
          hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: Colors.grey.shade600),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildActionCardsGrid() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _openAddContactDialog,
            child: SizedBox(
              width: 100,
              child: _buildActionCard(
                icon: Icons.person_add_outlined,
                iconColor: Colors.blue,
                title: 'New Contact',
                subtitle: 'Add by username',
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: _buildActionCard(
              icon: Icons.groups_outlined,
              iconColor: Colors.green,
              title: 'My Groups',
              subtitle: 'View groups',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      height: 110,
      decoration: BoxDecoration(
        color: const Color(0xFF121212),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 26),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 9),
          ),
        ],
      ),
    );
  }

  Widget _buildAlphabetSidebar() {
    final alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split('');
    return Positioned(
      right: 4,
      top: 150,
      bottom: 100,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: alphabet
            .map(
              (item) => Text(
                item,
                style: const TextStyle(
                  color: Colors.blueAccent,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  // FLOATING ACTION BUTTON TO ADD FRIEND
  Widget _buildFloatingActionButton() {
    return Positioned(
      right: 25,
      bottom: 20,
      child: GestureDetector(
        onTap: _openAddContactDialog,
        child: Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
            ),
            boxShadow: [BoxShadow(color: Colors.blueAccent, blurRadius: 15)],
          ),
          child: const Icon(
            Icons.person_add_alt_1,
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }
}
