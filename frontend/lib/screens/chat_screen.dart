import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class ChatScreen extends StatefulWidget {
  final String roomId;
  final String currentUserId;
  final String partnerName;
  final String partnerHandle;
  final String partnerCountry;
  final String partnerAvatar;
  final String partnerBio;
  final String receiverLanguage; // e.g., 'ar', 'en', 'fr', 'ha'
  final String serverUrl;

  const ChatScreen({
    super.key,
    required this.roomId,
    required this.currentUserId,
    required this.partnerName,
    this.partnerHandle = '@halal_member',
    this.partnerCountry = 'Global',
    this.partnerAvatar =
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
    this.partnerBio =
        'Ayax HalalLink community member connecting respectfully across borders.',
    required this.receiverLanguage,
    this.serverUrl = 'http://localhost:5000',
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const int _voicePtsPerMin = 200;
  static const int _videoPtsPerMin = 400;

  late IO.Socket _socket;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  final List> _messages = [];

  int _userPoints = 250000;
  int _partnerFollowers = 1420;
  int _partnerFollowing = 210;
  bool _isFollowingPartner = false;
  bool _isConnected = false;

  File? _pickedImageFile;
  String? _pickedImageBase64;

  // Call state
  bool _isInCall = false;
  String _callMode = 'audio';
  int _callSeconds = 0;
  int _callPointsSpent = 0;
  bool _isMuted = false;
  bool _isCamOff = false;
  Timer? _callTimer;

  @override
  void initState() {
    super.initState();
    _seedInitialMessages();
    _initSocketConnection();
  }

  void _seedInitialMessages() {
    _messages.addAll([
      {
        'senderId': 'partner_${widget.roomId}',
        'originalText': 'Assalamu alaikum wa rahmatullah.',
        'translatedText': 'السلام عليكم ورحمة الله',
        'imageBase64': null,
        'localImagePath': null,
        'timestamp': 'Just now',
      },
    ]);
  }

  void _initSocketConnection() {
    _socket = IO.io(
      widget.serverUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    _socket.connect();

    _socket.onConnect((_) {
      if (!mounted) return;
      setState(() => _isConnected = true);
      _socket.emit('join_match_room', widget.roomId);
      _socket.emit('call_signal', {
        'roomId': widget.roomId,
        'senderId': widget.currentUserId,
        'event': 'presence_online',
      });
    });

    _socket.on('receive_message', (data) {
      if (!mounted || data is! Map) return;
      setState(() {
        _messages.add({
          'senderId': data['senderId'] ?? 'partner',
          'originalText': data['originalText'] ?? '',
          'translatedText': data['translatedText'] ?? data['originalText'] ?? '',
          'imageBase64': data['imageBase64'],
          'localImagePath': null,
          'timestamp': data['timestamp'] ?? 'Live',
        });
      });
      _scrollToBottom();
    });

    _socket.on('call_signal', (data) {
      if (!mounted || data is! Map) return;
      if (data['senderId']?.toString() == widget.currentUserId) return;
      final ev = data['event']?.toString() ?? '';
      if (ev == 'call_started' && !_isInCall) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Incoming ${data['mode'] == 'video' ? 'Video' : 'Voice'} call from ${widget.partnerName}',
            ),
          ),
        );
      } else if (ev == 'call_ended' && _isInCall) {
        _endCallSession();
      }
    });

    _socket.onDisconnect((_) {
      if (!mounted) return;
      setState(() => _isConnected = false);
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickPhoto() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedImageFile = File(file.path);
        _pickedImageBase64 = base64Encode(bytes);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to pick image from gallery.')),
      );
    }
  }

  void _clearPhoto() {
    setState(() {
      _pickedImageFile = null;
      _pickedImageBase64 = null;
    });
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty && _pickedImageBase64 == null) return;

    final nowLabel = TimeOfDay.now().format(context);
    final localPath = _pickedImageFile?.path;
    final b64 = _pickedImageBase64;

    final payload = {
      'roomId': widget.roomId,
      'senderId': widget.currentUserId,
      'receiverLang': widget.receiverLanguage,
      'messageText': text,
      'imageBase64': b64,
      'timestamp': nowLabel,
    };

    if (_isConnected) {
      _socket.emit('send_message', payload);
    }

    setState(() {
      _messages.add({
        'senderId': widget.currentUserId,
        'originalText': text,
        'translatedText': text,
        'imageBase64': b64,
        'localImagePath': localPath,
        'timestamp': nowLabel,
      });
    });

    _messageController.clear();
    _clearPhoto();
    _scrollToBottom();
  }

  void _openPartnerProfileSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundImage: NetworkImage(widget.partnerAvatar),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.partnerName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${widget.partnerHandle} • 🌍 ${widget.partnerCountry}',
                              style: const TextStyle(
                                color: Color(0xFFFDE68A),
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              _isConnected
                                  ? '● Online • Auto-Translated'
                                  : '● Live Ready • Auto-Translated',
                              style: const TextStyle(
                                color: Color(0xFF6EE7B7),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.partnerBio,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '$_partnerFollowers',
                                style: const TextStyle(
                                  color: Color(0xFFFDE68A),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const Text(
                                'Followers',
                                style: TextStyle(color: Colors.white54, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '$_partnerFollowing',
                                style: const TextStyle(
                                  color: Color(0xFFFDE68A),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const Text(
                                'Following',
                                style: TextStyle(color: Colors.white54, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isFollowingPartner
                              ? const Color(0xFF0E6B50)
                              : const Color(0xFFD4AF37),
                          foregroundColor:
                              _isFollowingPartner ? Colors.white : Colors.black,
                        ),
                        onPressed: () {
                          setState(() {
                            _isFollowingPartner = !_isFollowingPartner;
                            _partnerFollowers += _isFollowingPartner ? 1 : -1;
                          });
                          setSheetState(() {});
                        },
                        child: Text(
                          _isFollowingPartner ? '✓ Following' : '+ Follow',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0E6B50),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.call, size: 16),
                          label: const Text('Voice Call'),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _startCall('audio');
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD4AF37),
                            foregroundColor: Colors.black,
                          ),
                          icon: const Icon(Icons.videocam, size: 16),
                          label: const Text('Video Call'),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _startCall('video');
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _startCall(String mode) {
    final perMin = mode == 'video' ? _videoPtsPerMin : _voicePtsPerMin;
    final perSec = (perMin / 60).ceil().clamp(1, 999);

    if (_userPoints < perSec) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Insufficient points for call. Top up points to continue.')),
      );
      return;
    }

    _callTimer?.cancel();
    setState(() {
      _isInCall = true;
      _callMode = mode;
      _callSeconds = 0;
      _callPointsSpent = 0;
      _isMuted = false;
      _isCamOff = false;
    });

    if (_isConnected) {
      _socket.emit('call_signal', {
        'roomId': widget.roomId,
        'senderId': widget.currentUserId,
        'event': 'call_started',
        'mode': mode,
      });
    }

    _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_userPoints < perSec) {
        _endCallSession();
        return;
      }
      setState(() {
        _callSeconds += 1;
        _userPoints -= perSec;
        _callPointsSpent += perSec;
      });
    });
  }

  void _endCallSession() {
    _callTimer?.cancel();
    _callTimer = null;

    if (!_isInCall) return;

    final spent = _callPointsSpent;
    final secs = _callSeconds;
    final mode = _callMode;

    if (_isConnected) {
      _socket.emit('call_signal', {
        'roomId': widget.roomId,
        'senderId': widget.currentUserId,
        'event': 'call_ended',
      });
    }

    setState(() {
      _isInCall = false;
      if (spent > 0) {
        _messages.add({
          'senderId': widget.currentUserId,
          'originalText':
              '${mode == 'video' ? '📹 Video call' : '📞 Voice call'} ended (${secs}s) • Billed $spent Pts',
          'translatedText':
              '${mode == 'video' ? '📹 Video call' : '📞 Voice call'} ended (${secs}s) • Billed $spent Pts',
          'imageBase64': null,
          'localImagePath': null,
          'timestamp': TimeOfDay.now().format(context),
        });
      }
    });
    _scrollToBottom();
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    _socket.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildMessageMedia(Map<String, dynamic> msg) {
    final localPath = msg['localImagePath'] as String?;
    final b64 = msg['imageBase64'] as String?;

    if (localPath != null && localPath.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(localPath),
            width: 210,
            height: 170,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    if (b64 != null && b64.isNotEmpty) {
      try {
        final bytes = base64Decode(b64);
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              bytes,
              width: 210,
              height: 170,
              fit: BoxFit.cover,
            ),
          ),
        );
      } catch (_) {}
    }

    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final mins = (_callSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_callSeconds % 60).toString().padLeft(2, '0');
    final activeRate = _callMode == 'video' ? _videoPtsPerMin : _voicePtsPerMin;

    return Scaffold(
      backgroundColor: const Color(0xFF070C10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: InkWell(
          onTap: _openPartnerProfileSheet,
          child: Row(
            children: [
              const SizedBox(width: 4),
              CircleAvatar(
                radius: 18,
                backgroundImage: NetworkImage(widget.partnerAvatar),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.partnerName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '💎 $_userPoints Pts • Auto-Translated',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: Color(0xFFFDE68A)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Voice Call ($_voicePtsPerMin Pts/min)',
            icon: const Icon(Icons.call, color: Colors.white),
            onPressed: () => _startCall('audio'),
          ),
          IconButton(
            tooltip: 'Video Call ($_videoPtsPerMin Pts/min)',
            icon: const Icon(Icons.videocam, color: Color(0xFFFDE68A)),
            onPressed: () => _startCall('video'),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(14),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];
                    final isMe = msg['senderId'].toString() == widget.currentUserId.toString();
                    final orig = (msg['originalText'] ?? '').toString();
                    final trans = (msg['translatedText'] ?? '').toString();

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (!isMe) ...[
                            GestureDetector(
                              onTap: _openPartnerProfileSheet,
                              child: CircleAvatar(
                                radius: 15,
                                backgroundImage: NetworkImage(widget.partnerAvatar),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Container(
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            padding: const EdgeInsets.all(12),
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.72,
                            ),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? const Color(0xFF0E6B50)
                                  : const Color(0xFF15202B),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (orig.isNotEmpty)
                                  Text(
                                    orig,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                _buildMessageMedia(msg),
                                if (orig.isNotEmpty &&
                                    trans.isNotEmpty &&
                                    orig != trans) ...[
                                  const Divider(color: Colors.white24, height: 10),
                                  Text(
                                    '🌐 $trans',
                                    style: const TextStyle(
                                      color: Color(0xFFFDE68A),
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 3),
                                Text(
                                  (msg['timestamp'] ?? '').toString(),
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              if (_pickedImageFile != null)
                Container(
                  color: const Color(0xFF111827),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          _pickedImageFile!,
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Photo attached • Ready to send',
                          style: TextStyle(color: Color(0xFFFDE68A), fontSize: 12),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.redAccent),
                        onPressed: _clearPhoto,
                      ),
                    ],
                  ),
                ),

              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
                color: const Color(0xFF111827),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.photo_library, color: Color(0xFFFDE68A)),
                      onPressed: _pickPhoto,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Type a respectful Halal message...',
                          hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.white10,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        textCapitalization: TextCapitalization.sentences,
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: const Color(0xFF0E6B50),
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white, size: 19),
                        onPressed: _sendMessage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (_isInCall)
            Positioned.fill(
              child: Container(
                color: const Color(0xF2060B10),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFD4AF37)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${_callMode == 'video' ? '📹 Video' : '📞 Voice'} • $mins:$secs',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Billed: $_callPointsSpent Pts • Bal: $_userPoints Pts',
                            style: const TextStyle(
                              color: Color(0xFFFDE68A),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        CircleAvatar(
                          radius: 52,
                          backgroundImage: NetworkImage(widget.partnerAvatar),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          widget.partnerName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Rate: $activeRate Pts / min',
                          style: const TextStyle(color: Color(0xFF6EE7B7), fontSize: 12),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton.filled(
                          style: IconButton.styleFrom(backgroundColor: Colors.white24),
                          icon: Icon(_isMuted ? Icons.mic_off : Icons.mic, color: Colors.white),
                          onPressed: () => setState(() => _isMuted = !_isMuted),
                        ),
                        const SizedBox(width: 16),
                        if (_callMode == 'video') ...[
                          IconButton.filled(
                            style: IconButton.styleFrom(backgroundColor: Colors.white24),
                            icon: Icon(
                              _isCamOff ? Icons.videocam_off : Icons.videocam,
                              color: Colors.white,
                            ),
                            onPressed: () => setState(() => _isCamOff = !_isCamOff),
                          ),
                          const SizedBox(width: 16),
                        ],
                        FloatingActionButton(
                          backgroundColor: Colors.redAccent,
                          onPressed: _endCallSession,
                          child: const Icon(Icons.call_end, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}