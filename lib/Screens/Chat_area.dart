import 'dart:async';
import 'dart:io';

import 'package:AmxConnect_ui/encryption_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

// 📷 Naye packages — image bhejne, upload karne aur device par save karne ke liye
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:typed_data';
import 'dart:convert' show jsonDecode;

// 🔑 Helper: Generate a unique, consistent chat_id for any 2 users
// Same 2 users will ALWAYS get the same chatId, regardless of who opens the chat first.
String generateChatId(String userId1, String userId2) {
  final ids = [userId1, userId2]..sort();
  return '${ids[0]}_${ids[1]}';
}

class ChatArea extends StatefulWidget {
  final String userName;
  final String friendId; // Friend's UUID for 1-on-1 chat
  final String chatId;
  final String myUserId;

  const ChatArea({
    super.key,
    required this.userName,
    this.friendId = '',
    this.chatId = 'global_test_chat',
    this.myUserId = 'temp_my_id',
  });

  @override
  State<ChatArea> createState() => _ChatAreaState();
}

class _ChatAreaState extends State<ChatArea> {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _messageFocusNode = FocusNode();

  // 📷 Image picker instance — Camera aur Gallery dono ke liye reuse hoga
  final ImagePicker _imagePicker = ImagePicker();

  bool _isTypingLocally = false;
  bool _showPinnedBanner = true;
  bool _showEmojiPicker = false;
  bool _isSearching = false;
  bool _isMuted = false;
  String _searchQuery = '';
  int _lastMessageCount = 0;

  final supabase = Supabase.instance.client;

  late final String _effectiveChatId;
  late final String _currentUserId;

  // ⚡ CRITICAL FIX: Pehle stream seedha build() ke andar banti thi.
  // Har keystroke pe setState() chalta -> build() dobara chalta -> ek NAYI stream ban jaati
  // -> StreamBuilder use "fresh" samajh kar dobara loading circle dikhata + list refresh hoti dikhti.
  // Ab stream sirf EK BAAR, initState me banti hai, aur build() sirf ussi ko reuse karta hai.
  late final Stream<List<Map<String, dynamic>>> _messagesStream;

  // 📦 Supabase Storage me jahan chat images upload hongi
  // NOTE: Supabase dashboard me "chat-images" naam ka storage bucket banana zaroori hai
  static const String _imagesBucket = 'chat-images';

  // 🎥 Supabase Storage me jahan chat videos upload hongi
  // NOTE: Supabase dashboard me "chat-videos" naam ka storage bucket banana zaroori hai
  static const String _videosBucket = 'chat-videos';
  static const int _maxVideoDurationSeconds = 120; // 2 minute limit

  static const List<String> _quickEmojis = [
    '😀',
    '😂',
    '😍',
    '😘',
    '😎',
    '🤔',
    '😢',
    '😡',
    '👍',
    '👎',
    '❤️',
    '🔥',
    '🎉',
    '🙏',
    '😴',
    '😅',
    '🥳',
    '😭',
    '👏',
    '🤝',
  ];

  // ❤️ Message reactions ke liye quick-pick emoji set (hold/long-press par dikhte hain)
  static const List<String> _reactionEmojis = ['❤️', '😂', '😮', '😢', '👍'];

  // Kis message par abhi heart-burst animation chal rahi hai (double-tap ke baad)
  final Map<String, bool> _heartBurstVisible = {};

  // Har message id ke against ab tak dekhe gaye reactor user-ids
  // (isse pata chalta hai ki koi NAYA reaction aaya hai ya wo purana/history wala hai)
  final Map<String, Set<String>> _knownReactors = {};

    // 🟢 PRESENCE — friend online hai ya last kab dekha gaya
  RealtimeChannel? _presenceChannel;
  Timer? _heartbeatTimer;
  Timer? _lastSeenRefreshTimer;
  bool _friendOnline = false;
  DateTime? _friendLastSeen;

  // Long-press reaction picker overlay ka reference (dismiss karne ke liye)
  OverlayEntry? _reactionPickerOverlay;

  @override
  void initState() {
    super.initState();

        if (widget.friendId.isNotEmpty) {
      _initPresence();
    }
    

    _currentUserId = widget.myUserId == 'temp_my_id'
        ? (supabase.auth.currentUser?.id ?? widget.myUserId)
        : widget.myUserId;

    _effectiveChatId = widget.friendId.isNotEmpty
        ? generateChatId(_currentUserId, widget.friendId)
        : widget.chatId;

    _messagesStream = supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('chat_id', _effectiveChatId)
        .order('created_at', ascending: true);

    _messageController.addListener(() {
      final hasText = _messageController.text.trim().isNotEmpty;
      // Sirf tabhi setState karo jab typing status actually badla ho —
      // isse har letter pe pura widget rebuild nahi hoga, sirf jab zaroori ho.
      if (hasText != _isTypingLocally) {
        setState(() => _isTypingLocally = hasText);
      }
    });
  }

  @override
  void dispose() {

        _heartbeatTimer?.cancel();
    _lastSeenRefreshTimer?.cancel();
    _updateMyLastSeen(); // chat band karte waqt last_seen save
    if (_presenceChannel != null) {
      supabase.removeChannel(_presenceChannel!);
    }
    _messageController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _messageFocusNode.dispose();
    _reactionPickerOverlay?.remove();
    super.dispose();
  }

  // 📜 Naya message aane par list ko automatically neeche scroll karo
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ============================================================
  // ❤️ MESSAGE REACTIONS — double-tap se heart, long-press se 5-emoji picker
  // ============================================================
  //
  // NOTE (Supabase setup): 'messages' table me ek naya column chahiye hoga:
  //   reactions jsonb default '{}'::jsonb
  // Isme har entry hoti hai: { "<user_id>": "<emoji>" }

  // Message row ke andar se reactions map nikalta hai (safe parsing)
  // 🛡️ Robust: Supabase se jsonb column kabhi decoded Map ke roop mein aata hai,
  // lekin agar kisi wajah se (jaise realtime payload ka raw format) ye ek JSON
  // STRING ban kar aaye, to bhi ye correctly parse ho jaye — isliye dono cases
  // handle kiye hain taaki reaction badge kabhi silently gayab na ho.
  Map<String, String> _parseReactions(dynamic raw) {
    if (raw == null) return {};
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v.toString()));
    }
    if (raw is String && raw.trim().isNotEmpty && raw.trim() != '{}') {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
        }
      } catch (_) {
        // ignore malformed data, fall through to empty map
      }
    }
    return {};
  }

  // Current user ki taraf se kisi message par ek emoji reaction set karta hai
  // (double-tap → hamesha ❤️, long-press picker → jo emoji user chune)
  Future<void> _setReaction(Map<String, dynamic> msg, String emoji) async {
    final currentUserId = supabase.auth.currentUser?.id;
    if (currentUserId == null || currentUserId.isEmpty) return;

    final msgId = msg['id'];
    if (msgId == null) return;

    final reactions = _parseReactions(msg['reactions']);
    reactions[currentUserId] = emoji;

    try {
      await supabase
          .from('messages')
          .update({'reactions': reactions})
          .eq('id', msgId);
      HapticFeedback.selectionClick();
    } catch (e) {
      if (mounted) {
        _showToast("Reaction bhejne mein error: $e", isError: true);
      }
    }
  }

  // Double-tap hote hi: turant heart-burst animation dikhao + ❤️ reaction save karo
  void _handleDoubleTapLike(Map<String, dynamic> msg) {
    final msgId = msg['id']?.toString();
    if (msgId == null) return;

    setState(() => _heartBurstVisible[msgId] = true);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) {
        setState(() => _heartBurstVisible[msgId] = false);
      }
    });

    HapticFeedback.mediumImpact();
    _setReaction(msg, '❤️');
    // 👆 Popup ("X liked your message") yahan NAHI dikhaya jaata.
    // Wo automatically StreamBuilder ke andar naye-reaction-detection logic se
    // sirf ASLI SENDER ke screen par dikhta hai — khud ke message ko like karne par
    // ya khud ka reaction hone par kabhi nahi (dekho: reaction-detection loop niche).
  }

  // Long-press par ek chhota floating 5-emoji reaction bar dikhata hai,
  // bilkul WhatsApp/Instagram jaisa. Tap karte hi wo emoji message par reaction ban jaata hai.
  void _showReactionPicker(
    BuildContext context,
    Offset globalPosition,
    Map<String, dynamic> msg,
  ) {
    _reactionPickerOverlay?.remove();
    _reactionPickerOverlay = null;

    final overlay = Overlay.of(context);
    final screenSize = MediaQuery.of(context).size;

    // Bar ko screen ke andar hi rakhne ke liye position clamp karo
    const barWidth = 280.0;
    const barHeight = 56.0;
    double left = globalPosition.dx - (barWidth / 2);
    left = left.clamp(12.0, screenSize.width - barWidth - 12);
    double top = globalPosition.dy - barHeight - 20;
    if (top < 40) top = globalPosition.dy + 24;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => Stack(
        children: [
          // Kahin bhi bahar tap karne se picker band ho jaye
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                entry.remove();
                _reactionPickerOverlay = null;
              },
            ),
          ),
          Positioned(
            left: left,
            top: top,
            child: Material(
              color: Colors.transparent,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutBack,
                builder: (context, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: Container(
                  width: barWidth,
                  height: barHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: _reactionEmojis.map((emoji) {
                      return InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () {
                          entry.remove();
                          _reactionPickerOverlay = null;
                          _setReaction(msg, emoji);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(
                            emoji,
                            style: const TextStyle(fontSize: 26),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    _reactionPickerOverlay = entry;
    overlay.insert(entry);
  }

  // StreamBuilder me naye messages aane par har message ke reactions check karta hai.
  // Agar koi NAYA reactor add hua hai (jo pehle nahi tha), aur ye message MERA khud
  // ka bheja hua hai, aur reaction karne wala MAIN khud nahi hoon (i.e. dusre ne like
  // kiya) — tabhi "X liked your message" popup dikhao. Isse:
  //   • Khud ke message ko khud like karne par koi popup nahi aata.
  //   • Dusre ka message like karne par mujhe (liker ko) koi popup nahi aata — sirf
  //     heart turant bubble par dikh jaata hai. Popup sirf asli SENDER ko jaata hai.
  void _detectNewReactionsAndNotify(List<Map<String, dynamic>> messages) {
    for (final m in messages) {
      final msgId = m['id']?.toString();
      if (msgId == null) continue;

      final reactions = _parseReactions(m['reactions']);
      final currentReactors = reactions.keys.toSet();
      final previouslyKnown = _knownReactors[msgId];

      if (previouslyKnown == null) {
        // Pehli baar is message ko dekh rahe hain — baseline set karo,
        // purane/history reactions ke liye popup mat dikhao.
        _knownReactors[msgId] = currentReactors;
        continue;
      }

      final newReactors = currentReactors.difference(previouslyKnown);
      if (newReactors.isEmpty) continue;

      _knownReactors[msgId] = currentReactors;

      final isMyMessage = m['sender_id'] == _currentUserId;
      if (!isMyMessage) continue;

      final someoneElseLiked = newReactors.any((id) => id != _currentUserId);
      if (someoneElseLiked && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showToast(
              "${widget.userName} liked your message",
              icon: Icons.favorite,
            );
          }
        });
      }
    }
  }

  // Reaction badge banata hai jo bubble ke bottom corner par WhatsApp/Instagram
  // jaisa clearly "pop out" karke dikhta hai — halka overlap, dark ring border
  // (chat background ka color) taaki bubble se saaf tarah alag dikhe, aur ek
  // halki shadow taaki ye floating lage.
  Widget? _buildReactionBadge(Map<String, dynamic> msg, bool isMe) {
    final reactions = _parseReactions(msg['reactions']);
    if (reactions.isEmpty) return null;

    // Unique emojis, max 3 dikhao taaki badge chhota rahe
    final uniqueEmojis = reactions.values.toSet().take(3).join();

    return Positioned(
      bottom: -12,
      // Dono cases (sent/received) mein badge bubble ke uss corner par rakha
      // hai jo tail se door hai — bilkul WhatsApp jaisa peeking effect.
      right: isMe ? -6 : null,
      left: isMe ? null : -6,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF090C11), width: 3),
          boxShadow: const [
            BoxShadow(
              color: Colors.black45,
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Text(uniqueEmojis, style: const TextStyle(fontSize: 15)),
      ),
    );
  }

    // ============================================================
  // 🟢 ONLINE / LAST SEEN (Instagram style)
  // ============================================================

  Future<void> _updateMyLastSeen() async {
    try {
      await supabase.from('user_presence').upsert({
        'user_id': _currentUserId,
        'last_seen': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<void> _initPresence() async {
    // 1) Friend ka purana last_seen DB se load karo
    try {
      final row = await supabase
          .from('user_presence')
          .select('last_seen')
          .eq('user_id', widget.friendId)
          .maybeSingle();
      if (row != null && mounted) {
        setState(() {
          _friendLastSeen = DateTime.tryParse(
            row['last_seen'].toString(),
          )?.toLocal();
        });
      }
    } catch (_) {}

    // 2) Realtime presence channel join karo (dono users same channel mein)
    _presenceChannel = supabase.channel(
      'presence_$_effectiveChatId',
      opts: RealtimeChannelConfig(key: _currentUserId),
    );

    _presenceChannel!
        .onPresenceSync((_) {
          final state = _presenceChannel!.presenceState();
          final online = state.any(
            (s) => s.presences.any(
              (p) => p.payload['user_id'] == widget.friendId,
            ),
          );
          if (mounted && online != _friendOnline) {
            setState(() => _friendOnline = online);
          }
        })
        .onPresenceLeave((_) {
          // Friend gaya to uska last_seen fresh fetch karo
          _refreshFriendLastSeen();
        })
        .subscribe((status, error) async {
          if (status == RealtimeSubscribeStatus.subscribed) {
            await _presenceChannel!.track({'user_id': _currentUserId});
          }
        });

    // 3) Apna last_seen har 30 sec mein update (app crash hone par bhi theek rahe)
    _updateMyLastSeen();
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _updateMyLastSeen(),
    );

    // 4) "5 min ago" text har minute refresh ho
    _lastSeenRefreshTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (mounted && !_friendOnline) setState(() {});
      },
    );
  }

  Future<void> _refreshFriendLastSeen() async {
    try {
      final row = await supabase
          .from('user_presence')
          .select('last_seen')
          .eq('user_id', widget.friendId)
          .maybeSingle();
      if (row != null && mounted) {
        setState(() {
          _friendLastSeen = DateTime.tryParse(
            row['last_seen'].toString(),
          )?.toLocal();
        });
      }
    } catch (_) {}
  }

  // "Active 6m ago", "Active 2h ago", "Active 2d ago"
  String _presenceText() {
    if (_isMuted) return 'Muted';
    if (_friendOnline) return 'Online';
    final ls = _friendLastSeen;
    if (ls == null) return 'Offline';

    final diff = DateTime.now().difference(ls);
    if (diff.inSeconds < 60) return 'Active just now';
    if (diff.inMinutes < 60) return 'Active ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Active ${diff.inHours}h ago';
    if (diff.inDays < 7) return 'Active ${diff.inDays}d ago';
    return 'Last seen ${ls.day}/${ls.month}/${ls.year}';
  }

  // --- Supabase me Text Message Bhejna ---
  Future<void> _sendMessage() async {
    final messageText = _messageController.text.trim();

    if (messageText.isEmpty) return;

    final currentUserId = supabase.auth.currentUser?.id;

    if (currentUserId == null || currentUserId.isEmpty) {
      if (mounted) {
        _showToast(
          "Error: User authenticated nahi hai!",
          icon: Icons.error_outline,
          isError: true,
        );
      }
      return;
    }

    // 🔐 MESSAGE ENCRYPT
    String encryptedMessage;

    try {
      encryptedMessage = await EncryptionService.instance.encrypt(messageText);
    } catch (e) {
      if (mounted) {
        _showToast("Message encrypt nahi ho paya: $e", isError: true);
      }
      return;
    }

    _messageController.clear();

    setState(() {
      _showEmojiPicker = false;
    });

    HapticFeedback.lightImpact();

    final payload = {
      // 🔐 Supabase me ab encrypted text jayega
      'text': encryptedMessage,

      'sender_id': currentUserId,

      'chat_id': _effectiveChatId,
    };

    try {
      await supabase.from('messages').insert(payload);
    } catch (e) {
      if (mounted) {
        _showToast("Message send nahi hua: $e", isError: true);
      }
    }
  }

  // ============================================================
  // 📷 IMAGE SHARING — pick -> preview+caption -> upload -> send
  // ============================================================

  Future<void> _pickAndSendImage(ImageSource source) async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1920,
      );
      if (picked == null) return;
      if (!mounted) return;

      // ✅ Bytes read karo — ye Web aur Mobile dono pe kaam karta hai
      final Uint8List bytes = await picked.readAsBytes();
      final String fileName = picked.name;

      await _showImagePreviewAndSend(bytes, fileName);
    } catch (e) {
      if (mounted) {
        _showToast("Image pick nahi ho payi: $e", isError: true);
      }
    }
  }

  // 🖼️ Bhejne se pehle image ka preview + optional caption dikhata hai
  Future<void> _showImagePreviewAndSend(
    Uint8List imageBytes,
    String fileName,
  ) async {
    final captionController = TextEditingController();

    final bool? shouldSend = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141922),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade700,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    // 👈 Image.file() ki jagah Image.memory()
                    imageBytes,
                    height: 240,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: captionController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Caption likhein (optional)...",
                    hintStyle: const TextStyle(color: Colors.grey),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey,
                          side: BorderSide(color: Colors.grey.shade700),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1D68EC),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('Send'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (shouldSend == true) {
      await _sendImageMessage(
        imageBytes,
        fileName,
        caption: captionController.text,
      );
    }
  }

  // 📤 Image ko Supabase Storage par upload karke, message row insert karta hai
  Future<void> _sendImageMessage(
    Uint8List imageBytes,
    String fileName, {
    String caption = '',
  }) async {
    final currentUserId = supabase.auth.currentUser?.id;

    if (currentUserId == null || currentUserId.isEmpty) {
      if (mounted) {
        _showToast(
          "Error: User authenticated nahi hai!",
          icon: Icons.error_outline,
          isError: true,
        );
      }
      return;
    }

    if (mounted) {
      _showToast("Image bhej rahe hain...", icon: Icons.upload_rounded);
    }

    try {
      final fileExt = fileName.contains('.') ? fileName.split('.').last : 'jpg';
      final uploadName =
          '${DateTime.now().millisecondsSinceEpoch}_${currentUserId.substring(0, 6)}.$fileExt';
      final storagePath = '$_effectiveChatId/$uploadName';

      // ✅ uploadBinary — Web aur Mobile dono pe kaam karta hai
      await supabase.storage
          .from(_imagesBucket)
          .uploadBinary(
            storagePath,
            imageBytes,
            fileOptions: const FileOptions(upsert: true),
          );

      final imageUrl = supabase.storage
          .from(_imagesBucket)
          .getPublicUrl(storagePath);

      String encryptedCaption = '';
      final trimmedCaption = caption.trim();
      if (trimmedCaption.isNotEmpty) {
        encryptedCaption = await EncryptionService.instance.encrypt(
          trimmedCaption,
        );
      }

      final payload = {
        'text': encryptedCaption,
        'sender_id': currentUserId,
        'chat_id': _effectiveChatId,
        'image_url': imageUrl,
      };

      await supabase.from('messages').insert(payload);
      HapticFeedback.lightImpact();
    } catch (e) {
      if (mounted) {
        _showToast("Image send nahi hui: $e", isError: true);
      }
    }
  }

  // ============================================================
  // 🎥 VIDEO SHARING — pick -> duration check (max 2 min) -> upload -> send
  // ============================================================

  Future<void> _pickAndSendVideo(ImageSource source) async {
    try {
      final XFile? picked = await _imagePicker.pickVideo(
        source: source,
        maxDuration: const Duration(
          minutes: 2,
        ), // camera recording ke liye limit
      );
      if (picked == null) return;
      if (!mounted) return;

      _showToast(
        "Video check ho rahi hai...",
        icon: Icons.hourglass_top_rounded,
      );

      // 🕒 Gallery se select ki gayi video ki actual duration check karo
      // (maxDuration sirf camera recording ko limit karta hai, gallery pick ko nahi)
      final Duration? duration = await _getVideoDuration(picked);

      if (duration == null) {
        if (mounted) {
          _showToast("Video duration check nahi ho payi", isError: true);
        }
        return;
      }

      if (duration.inSeconds > _maxVideoDurationSeconds) {
        if (mounted) {
          _showToast(
            "Sirf 2 minute tak ki video bhej sakte ho (ye ${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')} ki hai)",
            icon: Icons.warning_amber_rounded,
            isError: true,
          );
        }
        return;
      }

      final Uint8List bytes = await picked.readAsBytes();
      await _sendVideoMessage(bytes, picked.name);
    } catch (e) {
      if (mounted) {
        _showToast("Video pick nahi ho payi: $e", isError: true);
      }
    }
  }

  // 🕒 Video file ki duration nikalne ke liye helper
  Future<Duration?> _getVideoDuration(XFile file) async {
    VideoPlayerController? controller;
    try {
      if (kIsWeb) {
        controller = VideoPlayerController.networkUrl(Uri.parse(file.path));
      } else {
        controller = VideoPlayerController.file(File(file.path));
      }
      await controller.initialize();
      final duration = controller.value.duration;
      return duration;
    } catch (e) {
      return null;
    } finally {
      await controller?.dispose();
    }
  }

  // 📤 Video ko Supabase Storage par upload karke, message row insert karta hai
  Future<void> _sendVideoMessage(Uint8List videoBytes, String fileName) async {
    final currentUserId = supabase.auth.currentUser?.id;

    if (currentUserId == null || currentUserId.isEmpty) {
      if (mounted) {
        _showToast(
          "Error: User authenticated nahi hai!",
          icon: Icons.error_outline,
          isError: true,
        );
      }
      return;
    }

    if (mounted) {
      _showToast("Video bhej rahe hain...", icon: Icons.upload_rounded);
    }

    try {
      final fileExt = fileName.contains('.') ? fileName.split('.').last : 'mp4';
      final uploadName =
          '${DateTime.now().millisecondsSinceEpoch}_${currentUserId.substring(0, 6)}.$fileExt';
      final storagePath = '$_effectiveChatId/$uploadName';

      await supabase.storage
          .from(_videosBucket)
          .uploadBinary(
            storagePath,
            videoBytes,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'video/mp4',
            ),
          );

      final videoUrl = supabase.storage
          .from(_videosBucket)
          .getPublicUrl(storagePath);

      final payload = {
        'text': '',
        'sender_id': currentUserId,
        'chat_id': _effectiveChatId,
        'video_url': videoUrl,
      };

      await supabase.from('messages').insert(payload);
      HapticFeedback.lightImpact();
    } catch (e) {
      if (mounted) {
        _showToast("Video send nahi hui: $e", isError: true);
      }
    }
  }

  // ============================================================
  // 💾 SAVE TO DEVICE — mobile par gallery ke "ApnaChat" album mein,
  // aur desktop (Windows/macOS/Linux) par Pictures/ApnaChat folder mein
  // ============================================================
  Future<void> _saveImageToDevice(String imageUrl) async {
    if (kIsWeb) {
      _showToast(
        "Web par seedha save nahi hota — image ko naye tab me khol kar save karein",
        icon: Icons.info_outline,
      );
      return;
    }

    try {
      _showToast("Image save ho rahi hai...", icon: Icons.download_rounded);

      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        throw Exception('Download failed (${response.statusCode})');
      }
      final bytes = response.bodyBytes;

      if (Platform.isAndroid || Platform.isIOS) {
        // 📱 Mobile — "ApnaChat" naam ka album/folder gallery mein khud-ba-khud
        // ban jaata hai (agar pehle se nahi hai), aur image usi mein save hoti hai
        await Gal.putImageBytes(bytes, album: 'ApnaChat');
        if (mounted) {
          _showToast(
            "Photo gallery ke 'ApnaChat' album mein save ho gayi ✅",
            icon: Icons.check_circle_outline,
          );
        }
      } else {
        // 🖥️ Desktop (Windows / macOS / Linux) — Pictures/ApnaChat folder banao
        Directory baseDir;
        try {
          baseDir =
              await getDownloadsDirectory() ??
              await getApplicationDocumentsDirectory();
        } catch (_) {
          baseDir = await getApplicationDocumentsDirectory();
        }

        final folder = Directory('${baseDir.path}/ApnaChat');
        if (!await folder.exists()) {
          await folder.create(recursive: true);
        }

        final fileName =
            'apnachat_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final file = File('${folder.path}/$fileName');
        await file.writeAsBytes(bytes);

        if (mounted) {
          _showToast(
            "Photo '${folder.path}' folder mein save ho gayi ✅",
            icon: Icons.check_circle_outline,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showToast("Image save nahi ho payi: $e", isError: true);
      }
    }
  }

  // 💾 Video ko device par save karne ke liye (image wala hi pattern)
  //
  // 🔧 FIX: `Gal.putVideoBytes()` naam ka method `gal` package me exist NAHI karta —
  // isliye pehle compile error aa raha tha. `gal` sirf `Gal.putVideo(path)` deta hai
  // jo ek FILE PATH leta hai, raw bytes nahi. Fix: bytes ko pehle ek temporary .mp4
  // file me likho, phir uska path `Gal.putVideo()` ko do, aur end me temp file delete
  // kar do.
  Future<void> _saveVideoToDevice(String videoUrl) async {
    if (kIsWeb) {
      _showToast(
        "Web par seedha save nahi hota — video ko naye tab me khol kar save karein",
        icon: Icons.info_outline,
      );
      return;
    }

    try {
      _showToast("Video save ho rahi hai...", icon: Icons.download_rounded);

      final response = await http.get(Uri.parse(videoUrl));
      if (response.statusCode != 200) {
        throw Exception('Download failed (${response.statusCode})');
      }
      final bytes = response.bodyBytes;

      if (Platform.isAndroid || Platform.isIOS) {
        // ✅ FIX: putVideoBytes() exist nahi karta -> temp file banao, phir putVideo(path)
        // Example fix:

        final tempDir = await getTemporaryDirectory();
        final file = await File(
          '${tempDir.path}/temp_video.mp4',
        ).writeAsBytes(bytes);
        await Gal.putVideo(file.path, album: 'ApnaChat');

        // Temp file ab zaroorat nahi — cleanup kar do
        if (await file.exists()) {
          await file.delete();
        }

        if (mounted) {
          _showToast(
            "Video gallery ke 'ApnaChat' album mein save ho gayi ✅",
            icon: Icons.check_circle_outline,
          );
        }
      } else {
        Directory baseDir;
        try {
          baseDir =
              await getDownloadsDirectory() ??
              await getApplicationDocumentsDirectory();
        } catch (_) {
          baseDir = await getApplicationDocumentsDirectory();
        }

        final folder = Directory('${baseDir.path}/ApnaChat');
        if (!await folder.exists()) {
          await folder.create(recursive: true);
        }

        final fileName =
            'apnachat_${DateTime.now().millisecondsSinceEpoch}.mp4';
        final file = File('${folder.path}/$fileName');
        await file.writeAsBytes(bytes);

        if (mounted) {
          _showToast(
            "Video '${folder.path}' folder mein save ho gayi ✅",
            icon: Icons.check_circle_outline,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showToast("Video save nahi ho payi: $e", isError: true);
      }
    }
  }

  void _openFullScreenImage(String imageUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenImageViewer(
          imageUrl: imageUrl,
          onSave: () => _saveImageToDevice(imageUrl),
        ),
      ),
    );
  }

  void _openFullScreenVideo(String videoUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenVideoPlayer(
          videoUrl: videoUrl,
          onSave: () => _saveVideoToDevice(videoUrl),
        ),
      ),
    );
  }

  // ✍️ Cursor position par emoji insert karo (bilkul WhatsApp jaisa behaviour)
  void _insertEmoji(String emoji) {
    final text = _messageController.text;
    final selection = _messageController.selection;
    final cursorPos = selection.start >= 0 ? selection.start : text.length;

    final newText = text.replaceRange(cursorPos, cursorPos, emoji);
    _messageController.text = newText;
    _messageController.selection = TextSelection.collapsed(
      offset: cursorPos + emoji.length,
    );
  }

  // 🔔 Real app jaisa polished floating toast/notification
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
        backgroundColor: const Color(0xFF1E293B),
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

  // 🗑️ Clear Chat — real functionality, Supabase se sab messages delete karta hai
  Future<void> _clearChatConfirm() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Clear chat?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Ye sabhi messages permanently delete ho jayenge. Ye action undo nahi ho sakta.',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await supabase
            .from('messages')
            .delete()
            .eq('chat_id', _effectiveChatId);
        if (mounted) {
          _showToast('Chat clear ho gaya', icon: Icons.delete_outline);
        }
      } catch (e) {
        if (mounted) {
          _showToast('Clear nahi ho paya: $e', isError: true);
        }
      }
    }
  }

  // ⋮ More options bottom sheet
  void _openMoreMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141922),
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
            const SizedBox(height: 12),
            _sheetTile(Icons.person_outline, 'View Contact', () {
              Navigator.pop(ctx);
              _showToast('Profile screen jald aayega');
            }),
            _sheetTile(
              _isMuted
                  ? Icons.notifications_off_outlined
                  : Icons.notifications_active_outlined,
              _isMuted ? 'Unmute Notifications' : 'Mute Notifications',
              () {
                setState(() => _isMuted = !_isMuted);
                Navigator.pop(ctx);
                _showToast(
                  _isMuted
                      ? 'Notifications mute ho gayi'
                      : 'Notifications unmute ho gayi',
                  icon: _isMuted
                      ? Icons.notifications_off
                      : Icons.notifications_active,
                );
              },
            ),
            _sheetTile(Icons.delete_outline, 'Clear Chat', () {
              Navigator.pop(ctx);
              _clearChatConfirm();
            }, color: Colors.redAccent),
            _sheetTile(Icons.block, 'Block User', () {
              Navigator.pop(ctx);
              _showToast('Block feature jald aayega');
            }, color: Colors.redAccent),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _sheetTile(
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color color = Colors.white,
  }) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color, fontSize: 14)),
      onTap: onTap,
    );
  }

  // 📎 Attachment bottom sheet — Camera, Gallery aur ab Video bhi REAL bhejte hain
  void _openAttachmentSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141922),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade700,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 22),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _attachOption(
                      Icons.photo_camera_outlined,
                      'Camera',
                      Colors.pinkAccent,
                      () {
                        Navigator.pop(ctx);
                        _pickAndSendImage(ImageSource.camera);
                      },
                    ),
                    _attachOption(
                      Icons.videocam_outlined,
                      'Video',
                      Colors.deepPurpleAccent,
                      () {
                        Navigator.pop(ctx);
                        _pickAndSendVideo(ImageSource.gallery);
                      },
                    ),
                    _attachOption(
                      Icons.photo_outlined,
                      'Gallery',
                      Colors.purpleAccent,
                      () {
                        Navigator.pop(ctx);
                        _pickAndSendImage(ImageSource.gallery);
                      },
                    ),
                    _attachOption(
                      Icons.insert_drive_file_outlined,
                      'Document',
                      Colors.orangeAccent,
                      () {
                        Navigator.pop(ctx);
                        _showToast(
                          'Document attachment jald aayega',
                          icon: Icons.insert_drive_file_outlined,
                        );
                      },
                    ),
                    _attachOption(
                      Icons.location_on_outlined,
                      'Location',
                      Colors.greenAccent,
                      () {
                        Navigator.pop(ctx);
                        _showToast(
                          'Location sharing jald aayega',
                          icon: Icons.location_on_outlined,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachOption(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  // 📅 Date separator helpers ("Today" / "Yesterday" / "12 Aug 2026")
  bool _isSameDay(String? a, String? b) {
    if (a == null || b == null) return false;
    final da = DateTime.tryParse(a)?.toLocal();
    final db = DateTime.tryParse(b)?.toLocal();
    if (da == null || db == null) return false;
    return da.year == db.year && da.month == db.month && da.day == db.day;
  }

  String _formatDateSeparator(String? isoDate) {
    final date = DateTime.tryParse(isoDate ?? '')?.toLocal();
    if (date == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Widget _buildDateSeparator(String? isoDate) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF181C26),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _formatDateSeparator(isoDate),
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
        ),
      ),
    );
  }

  Widget _buildEmojiPicker() {
    return Container(
      height: 54,
      color: const Color(0xFF11151C),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemCount: _quickEmojis.length,
        itemBuilder: (context, index) {
          final emoji = _quickEmojis[index];
          return InkWell(
            onTap: () => _insertEmoji(emoji),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 24)),
              ),
            ),
          );
        },
      ),
    );
  }

  // 🖼️ Chat bubble ke andar dikhne wala image widget — loading/error states
  // ke saath, tap se fullscreen, aur ek chhota download button
  Widget _buildImageBubbleContent(String imageUrl) {
    return GestureDetector(
      onTap: () => _openFullScreenImage(imageUrl),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              imageUrl,
              width: 210,
              height: 210,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return Container(
                  width: 210,
                  height: 210,
                  color: Colors.white.withOpacity(0.06),
                  child: const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                );
              },
              errorBuilder: (c, e, s) => Container(
                width: 210,
                height: 210,
                color: Colors.white.withOpacity(0.06),
                child: const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.grey,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 6,
            right: 6,
            child: GestureDetector(
              onTap: () => _saveImageToDevice(imageUrl),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.download_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🎥 Chat bubble ke andar dikhne wala video widget — thumbnail + play button,
  // tap karne se fullscreen player khulta hai
  Widget _buildVideoBubbleContent(String videoUrl) {
    return GestureDetector(
      onTap: () => _openFullScreenVideo(videoUrl),
      child: Container(
        width: 210,
        height: 210,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.black87,
        ),
        child: const Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 52),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090C11),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0E14),
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: const InputDecoration(
                  hintText: 'Search messages...',
                  hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              )
            : Row(
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.grey,
                    backgroundImage: NetworkImage(
                      'https://avatar.iran.liara.run/public/30',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.userName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                Row(
  children: [
    if (_friendOnline) ...[
      Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
          color: Colors.green,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 4),
    ],
    Text(
      _presenceText(),
      style: TextStyle(
        color: _friendOnline ? Colors.greenAccent : Colors.grey,
        fontSize: 11,
      ),
    ),
  ],
),
                    ],
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
          ),
          if (!_isSearching) ...[
            IconButton(
              icon: const Icon(Icons.call_outlined, color: Colors.white),
              onPressed: () => _showToast(
                'Voice call feature jald aa raha hai',
                icon: Icons.call,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onPressed: _openMoreMenu,
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          // ✅ FIX: Ab pinned banner dismissible hai — cross dabate hi
          // AnimatedSize ke saath smoothly collapse ho jaata hai.
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: _showPinnedBanner
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    color: const Color(0xFF131824),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.push_pin,
                          color: Colors.grey,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            "Pinned: Send a message to start chatting!",
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () =>
                              setState(() => _showPinnedBanner = false),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.close,
                              color: Colors.grey,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Real-Time Chat Stream
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream:
                  _messagesStream, // ✅ ab yahan fixed stream reuse ho rahi hai
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.blue),
                  );
                }

                var messages = snapshot.data ?? [];

                // 🔍 Search filter (client-side, jo already load ho chuka hai)
                if (_searchQuery.trim().isNotEmpty) {
                  final q = _searchQuery.toLowerCase();
                  messages = messages
                      .where(
                        (m) => (m['text'] ?? '')
                            .toString()
                            .toLowerCase()
                            .contains(q),
                      )
                      .toList();
                }

                // ❤️ Naye reactions detect karo — agar kisi ne MERE message ko
                // abhi-abhi like kiya hai, to popup dikhao (sirf sender ko).
                _detectNewReactionsAndNotify(messages);

                // 🔽 Naya message aaya (ya pehli baar load hua) to neeche scroll karo
                if (_searchQuery.isEmpty &&
                    messages.length != _lastMessageCount) {
                  _lastMessageCount = messages.length;
                  _scrollToBottom();
                }

                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      _searchQuery.isNotEmpty
                          ? "Koi message nahi mila"
                          : "No messages yet. Say hi!",
                      style: const TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,

                  itemBuilder: (context, index) {
                    final msg = messages[index];

                    final isMe = msg['sender_id'] == _currentUserId;

                    // 🔐 Supabase se encrypted message
                    final encryptedText = msg['text']?.toString() ?? '';

                    // 📷 Agar is message ke saath image hai
                    final imageUrl = (msg['image_url'] ?? '').toString();
                    final hasImage = imageUrl.isNotEmpty;

                    // 🎥 Agar is message ke saath video hai
                    final videoUrl = (msg['video_url'] ?? '').toString();
                    final hasVideo = videoUrl.isNotEmpty;

                    final hasText = encryptedText.isNotEmpty;

                    final createdAt = msg['created_at']?.toString();

                    String msgTime = 'Just now';

                    if (createdAt != null) {
                      try {
                        final parsedDate = DateTime.parse(createdAt).toLocal();

                        msgTime =
                            "${parsedDate.hour.toString().padLeft(2, '0')}:"
                            "${parsedDate.minute.toString().padLeft(2, '0')}";
                      } catch (_) {}
                    }

                    final isRead = msg['is_read'] ?? false;

                    final showDateSeparator =
                        index == 0 ||
                        !_isSameDay(
                          messages[index - 1]['created_at']?.toString(),
                          createdAt,
                        );

                    final msgIdStr = msg['id']?.toString() ?? '';
                    final isHeartBursting =
                        _heartBurstVisible[msgIdStr] ?? false;
                    final reactionBadge = _buildReactionBadge(msg, isMe);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showDateSeparator) _buildDateSeparator(createdAt),

                        _FadeInMessage(
                          key: ValueKey(msg['id']),

                          child: Align(
                            alignment: isMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,

                            child: GestureDetector(
                              // ❤️ Double-tap = ❤️ reaction + heart-burst animation
                              onDoubleTap: () => _handleDoubleTapLike(msg),
                              // ✋ Long-press (hold) = 5-emoji quick reaction picker
                              onLongPressStart: (details) =>
                                  _showReactionPicker(
                                    context,
                                    details.globalPosition,
                                    msg,
                                  ),
                              child: Padding(
                                // Reaction badge bubble ke bottom corner se neeche
                                // overflow karke "peek" karta hai (WhatsApp jaisa),
                                // isliye ispe jagah dene ke liye extra bottom padding
                                padding: const EdgeInsets.only(bottom: 20),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),

                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),

                                      decoration: BoxDecoration(
                                        color: isMe
                                            ? const Color(0xFF0D3370)
                                            : const Color(0xFF181C26),

                                        borderRadius: BorderRadius.only(
                                          topLeft: const Radius.circular(16),
                                          topRight: const Radius.circular(16),
                                          bottomLeft: Radius.circular(
                                            isMe ? 16 : 4,
                                          ),
                                          bottomRight: Radius.circular(
                                            isMe ? 4 : 16,
                                          ),
                                        ),
                                      ),

                                      constraints: BoxConstraints(
                                        maxWidth:
                                            MediaQuery.of(context).size.width *
                                            0.75,
                                      ),

                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          // 📷 IMAGE (agar hai)
                                          if (hasImage) ...[
                                            _buildImageBubbleContent(imageUrl),
                                            if (hasText || hasVideo)
                                              const SizedBox(height: 6),
                                          ],

                                          // 🎥 VIDEO (agar hai)
                                          if (hasVideo) ...[
                                            _buildVideoBubbleContent(videoUrl),
                                            if (hasText)
                                              const SizedBox(height: 6),
                                          ],

                                          // 💬 TEXT / CAPTION (agar hai)
                                          if (hasText)
                                            FutureBuilder<String>(
                                              future: EncryptionService.instance
                                                  .decrypt(encryptedText),

                                              builder:
                                                  (context, decryptSnapshot) {
                                                    if (decryptSnapshot
                                                            .connectionState ==
                                                        ConnectionState
                                                            .waiting) {
                                                      return const Text(
                                                        'Decrypting...',
                                                        style: TextStyle(
                                                          color: Colors.grey,
                                                          fontSize: 12,
                                                        ),
                                                      );
                                                    }

                                                    final decryptedText =
                                                        decryptSnapshot.data ??
                                                        '🔒 Unable to decrypt';

                                                    return Align(
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child: Text(
                                                        decryptedText,
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 14,
                                                          height: 1.3,
                                                        ),
                                                      ),
                                                    );
                                                  },
                                            ),

                                          const SizedBox(height: 4),

                                          // ⏰ TIME + READ STATUS
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                msgTime,
                                                style: const TextStyle(
                                                  color: Colors.grey,
                                                  fontSize: 10,
                                                ),
                                              ),

                                              if (isMe) ...[
                                                const SizedBox(width: 4),

                                                Icon(
                                                  Icons.done_all,
                                                  size: 14,
                                                  color: isRead
                                                      ? Colors.blue
                                                      : Colors.grey,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),

                                    // ❤️ Reaction badge (agar kisi ne react kiya hai)
                                    if (reactionBadge != null) reactionBadge,

                                    // 💓 Double-tap heart-burst animation overlay
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: AnimatedOpacity(
                                          opacity: isHeartBursting ? 1 : 0,
                                          duration: const Duration(
                                            milliseconds: 150,
                                          ),
                                          child: Center(
                                            child:
                                                TweenAnimationBuilder<double>(
                                                  tween: Tween(
                                                    begin: isHeartBursting
                                                        ? 0.3
                                                        : 1.0,
                                                    end: isHeartBursting
                                                        ? 1.3
                                                        : 1.0,
                                                  ),
                                                  duration: const Duration(
                                                    milliseconds: 350,
                                                  ),
                                                  curve: Curves.easeOutBack,
                                                  builder:
                                                      (context, scale, child) =>
                                                          Transform.scale(
                                                            scale: scale,
                                                            child: child,
                                                          ),
                                                  child: const Icon(
                                                    Icons.favorite,
                                                    color: Colors.redAccent,
                                                    size: 56,
                                                    shadows: [
                                                      Shadow(
                                                        color: Colors.black54,
                                                        blurRadius: 10,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // 😀 Emoji picker (sirf tab dikhta hai jab user emoji icon tap kare)
          if (_showEmojiPicker) _buildEmojiPicker(),

          // Bottom Bar
          Padding(
            padding: const EdgeInsets.only(
              left: 12,
              right: 12,
              bottom: 16,
              top: 4,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.add, color: Colors.white, size: 28),
                  onPressed: _openAttachmentSheet,
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF181C26),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            focusNode: _messageFocusNode,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: "Type a message...",
                              hintStyle: TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                              border: InputBorder.none,
                            ),
                            onTap: () {
                              // Text field tap karte hi emoji picker close ho jaye,
                              // jaise real chat apps me hota hai
                              if (_showEmojiPicker) {
                                setState(() => _showEmojiPicker = false);
                              }
                            },
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            FocusScope.of(context).unfocus();
                            setState(
                              () => _showEmojiPicker = !_showEmojiPicker,
                            );
                          },
                          child: Icon(
                            _showEmojiPicker
                                ? Icons.keyboard_alt_outlined
                                : Icons.sentiment_satisfied_alt_outlined,
                            color: Colors.grey.shade400,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        InkWell(
                          onTap: _openAttachmentSheet,
                          child: Icon(
                            Icons.attach_file_rounded,
                            color: Colors.grey.shade400,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF1D68EC),
                  // 🔄 Smooth icon-switch animation (mic <-> send)
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: IconButton(
                      key: ValueKey(_isTypingLocally),
                      icon: Icon(
                        _isTypingLocally ? Icons.send : Icons.mic,
                        color: Colors.white,
                        size: 22,
                      ),
                      onPressed: _isTypingLocally
                          ? _sendMessage
                          : () => _showToast(
                              'Voice message feature jald aa raha hai',
                              icon: Icons.mic,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ✨ Har naye message bubble ke liye halka sa fade + slide-up animation.
// Key (message id) ki wajah se, jab list rebuild hoti hai to purane
// messages ki animation dobara replay nahi hoti — sirf naye message ke liye chalti hai.
class _FadeInMessage extends StatefulWidget {
  final Widget child;
  const _FadeInMessage({super.key, required this.child});

  @override
  State<_FadeInMessage> createState() => _FadeInMessageState();
}

class _FadeInMessageState extends State<_FadeInMessage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(_fade);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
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

// ============================================================
// 🖼️ FULL-SCREEN IMAGE VIEWER — pinch-zoom + save button
// ============================================================
class _FullScreenImageViewer extends StatelessWidget {
  final String imageUrl;
  final VoidCallback onSave;

  const _FullScreenImageViewer({required this.imageUrl, required this.onSave});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded, color: Colors.white),
            onPressed: onSave,
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4,
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const CircularProgressIndicator(color: Colors.blue);
            },
            errorBuilder: (c, e, s) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.grey,
              size: 48,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🎥 FULL-SCREEN VIDEO PLAYER — play/pause + save button
// ============================================================
class _FullScreenVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final VoidCallback onSave;

  const _FullScreenVideoPlayer({required this.videoUrl, required this.onSave});

  @override
  State<_FullScreenVideoPlayer> createState() => _FullScreenVideoPlayerState();
}

class _FullScreenVideoPlayerState extends State<_FullScreenVideoPlayer> {
  late final VideoPlayerController _controller;
  bool _isReady = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize()
          .then((_) {
            if (mounted) {
              setState(() => _isReady = true);
              _controller.play();
            }
          })
          .catchError((_) {
            if (mounted) {
              setState(() => _hasError = true);
            }
          });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded, color: Colors.white),
            onPressed: widget.onSave,
          ),
        ],
      ),
      body: Center(
        child: _hasError
            ? const Icon(
                Icons.broken_image_outlined,
                color: Colors.grey,
                size: 48,
              )
            : _isReady
            ? GestureDetector(
                onTap: () {
                  setState(() {
                    _controller.value.isPlaying
                        ? _controller.pause()
                        : _controller.play();
                  });
                },
                child: AspectRatio(
                  aspectRatio: _controller.value.aspectRatio,
                  child: VideoPlayer(_controller),
                ),
              )
            : const CircularProgressIndicator(color: Colors.blue),
      ),
      floatingActionButton: _isReady && !_hasError
          ? FloatingActionButton(
              backgroundColor: const Color(0xFF1D68EC),
              onPressed: () {
                setState(() {
                  _controller.value.isPlaying
                      ? _controller.pause()
                      : _controller.play();
                });
              },
              child: Icon(
                _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
              ),
            )
          : null,
    );
  }
}
