import 'package:AmxConnect_ui/Screens/Chat_area.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:AmxConnect_ui/encryption_service.dart';

class RealChatsList extends StatefulWidget {
  final bool isDarkMode;

  const RealChatsList({super.key, required this.isDarkMode});

  @override
  State<RealChatsList> createState() => _RealChatsListState();
}

class _RealChatsListState extends State<RealChatsList> {
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    final myUserId = _supabase.auth.currentUser?.id;

    if (myUserId == null) {
      return const Center(child: Text("User not logged in"));
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _supabase
          .from('messages')
          .stream(primaryKey: ['id'])
          .order('created_at', ascending: false),

      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allMessages = snapshot.data!;

        // Sirf meri chats
        final myMessages = allMessages.where((message) {
          final chatId = message['chat_id']?.toString() ?? '';

          return chatId.contains(myUserId);
        }).toList();

        // Har chat_id ka sirf latest message
        final Map<String, Map<String, dynamic>> latestChats = {};

        for (final message in myMessages) {
          final chatId = message['chat_id'].toString();

          if (!latestChats.containsKey(chatId)) {
            latestChats[chatId] = message;
          }
        }

        final chats = latestChats.values.toList();

        if (chats.isEmpty) {
          return const Center(
            child: Text("No chats yet", style: TextStyle(color: Colors.grey)),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: chats.length,

          itemBuilder: (context, index) {
            final chat = chats[index];

            final chatId = chat['chat_id'].toString();

            // chat_id se dono user IDs nikalo
            final userIds = chatId.split('_');

            if (userIds.length < 2) {
              return const SizedBox();
            }

            // Samne wale user ki ID
            final friendId = userIds.first == myUserId
                ? userIds.last
                : userIds.first;

            return FutureBuilder<Map<String, dynamic>?>(
              future: _supabase
                  .from('profiles')
                  .select('id, username, name, avatar_url')
                  .eq('id', friendId)
                  .maybeSingle(),

              builder: (context, profileSnapshot) {
                if (profileSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(10),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!profileSnapshot.hasData || profileSnapshot.data == null) {
                  return const SizedBox();
                }

                final profile = profileSnapshot.data!;

                // User ka khud banaya hua username
                final username = profile['username']?.toString().trim() ?? '';

                final name = profile['name']?.toString().trim() ?? '';

                final userName = username.isNotEmpty
                    ? username
                    : name.isNotEmpty
                    ? name
                    : 'Unknown User';

                final avatarUrl = profile['avatar_url']?.toString();

                final lastMessage = chat['text']?.toString() ?? '';

                // 📷 Agar latest message ke saath image hai (caption ho ya na ho)
                final lastImageUrl = (chat['image_url'] ?? '').toString();
                final hasLastImage = lastImageUrl.isNotEmpty;

                // =========================
                // 🎨 STYLED CHAT CARD
                // =========================

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),

                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatArea(
                              userName: userName,
                              friendId: friendId,
                              myUserId: myUserId,
                            ),
                          ),
                        );
                      },

                      child: Ink(
                        padding: const EdgeInsets.all(14),

                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),

                          // 🌙 Dark / Light background
                          color: widget.isDarkMode
                              ? Colors.white.withOpacity(0.06)
                              : Colors.white,

                          border: Border.all(
                            color: widget.isDarkMode
                                ? Colors.white.withOpacity(0.08)
                                : Colors.black.withOpacity(0.05),
                          ),

                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(
                                widget.isDarkMode ? 0.20 : 0.08,
                              ),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),

                        child: Row(
                          children: [
                            // 🔵 PROFILE AVATAR
                            Container(
                              padding: const EdgeInsets.all(2),

                              decoration: BoxDecoration(
                                shape: BoxShape.circle,

                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF6366F1),
                                    Color(0xFF8B5CF6),
                                    Color(0xFFEC4899),
                                  ],
                                ),

                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF6366F1,
                                    ).withOpacity(0.35),
                                    blurRadius: 12,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),

                              child: CircleAvatar(
                                radius: 28,

                                backgroundColor: widget.isDarkMode
                                    ? const Color(0xFF15151F)
                                    : Colors.grey.shade100,

                                backgroundImage:
                                    avatarUrl != null && avatarUrl.isNotEmpty
                                    ? NetworkImage(avatarUrl)
                                    : null,

                                child: avatarUrl == null || avatarUrl.isEmpty
                                    ? Text(
                                        userName.isNotEmpty
                                            ? userName[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF818CF8),
                                        ),
                                      )
                                    : null,
                              ),
                            ),

                            const SizedBox(width: 14),

                            // 📝 NAME + MESSAGE
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    userName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,

                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,

                                      color: widget.isDarkMode
                                          ? Colors.white
                                          : const Color(0xFF111827),
                                    ),
                                  ),

                                  const SizedBox(height: 5),

                                  Row(
                                    children: [
                                      Icon(
                                        hasLastImage
                                            ? Icons.photo_camera_outlined
                                            : Icons
                                                  .check_circle_outline_rounded,
                                        size: 15,
                                        color: const Color(
                                          0xFF818CF8,
                                        ).withOpacity(0.8),
                                      ),

                                      const SizedBox(width: 5),

                                      Expanded(
                                        child:
                                            hasLastImage && lastMessage.isEmpty
                                            // 📷 Sirf image, koi caption nahi
                                            ? Text(
                                                'Photo',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: widget.isDarkMode
                                                      ? Colors.grey.shade400
                                                      : Colors.grey.shade600,
                                                ),
                                              )
                                            : lastMessage.isEmpty
                                            ? Text(
                                                'Start a conversation...',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: widget.isDarkMode
                                                      ? Colors.grey.shade400
                                                      : Colors.grey.shade600,
                                                ),
                                              )
                                            : FutureBuilder<String>(
                                                future: EncryptionService
                                                    .instance
                                                    .decrypt(lastMessage),
                                                builder: (context, snapshot) {
                                                  final decryptedMessage =
                                                      snapshot.data ??
                                                      'Decrypting...';

                                                  // 📷 Image + caption dono ho to "📷 " prefix
                                                  final display = hasLastImage
                                                      ? '📷 $decryptedMessage'
                                                      : decryptedMessage;

                                                  return Text(
                                                    display,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      color: widget.isDarkMode
                                                          ? Colors.grey.shade400
                                                          : Colors
                                                                .grey
                                                                .shade600,
                                                    ),
                                                  );
                                                },
                                              ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 8),

                            // ➜ RIGHT ARROW
                            Container(
                              width: 34,
                              height: 34,

                              decoration: BoxDecoration(
                                shape: BoxShape.circle,

                                color: const Color(
                                  0xFF6366F1,
                                ).withOpacity(widget.isDarkMode ? 0.18 : 0.10),
                              ),

                              child: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 15,
                                color: Color(0xFF818CF8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
