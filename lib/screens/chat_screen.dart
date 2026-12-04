import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class ChatScreen extends StatefulWidget {
  final String roomId;
  final String currentUserId;
  final String currentUserHandle;
  final String partnerName;
  final String partnerHandle;
  final String partnerCountry;
  final String partnerAvatar;
  final String partnerBio;
  final String receiverLanguage;
  final String serverUrl;
  final String? authToken;

  const ChatScreen({
    super.key,
    required this.roomId,
    required this.currentUserId,
    this.currentUserHandle = '@member',
    required this.partnerName,
    this.partnerHandle = '@amina_yusuf',
    this.partnerCountry = 'Global',
    this.partnerAvatar =
        'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=120&q=80',
    this.partnerBio =
        'Ayax HalalLink community member connecting respectfully across borders.',
    required this.receiverLanguage,
    this.serverUrl = 'https://ayax-halallink-backend.onrender.com',
    this.authToken,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const int _textCostPts = 10;
  static const int _imageCostPts = 25;
  static const int _videoCostPts = 50;

  static const int _voicePtsPerMin = 200;
  static const int _videoPtsPerMin = 400;

  static const int _maxImageBytes = 8 * 1024 * 1024;
  static const int _maxVideoBytes = 25 * 1024 * 1024;

  final List> _contacts = const [
    {
      'handle': '@amina_yusuf',
      'name': 'Amina Yusuf',
      'avatar':
          'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=120&q=80',
    },
    {
      'handle': '@ibrahim_amin',
      'name': 'Ibrahim Al-Amin',
      'avatar':
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=120&q=80',
    },
    {
      'handle': '@zeynep_kaya',
      'name': 'Zeynep Kaya',
      'avatar':
          'https://images.unsplash.com/photo-1580489944761-15a19d654956?auto=format&fit=crop&w=120&q=80',
    },
    {
      'handle': '@omar_harbi',
      'name': 'Omar Al-Harbi',
      'avatar':
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=120&q=80',
    },
  ];

  late IO.Socket _socket;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  late String _activePartnerName;
  late String _activePartnerHandle;
  late String _activePartnerAvatar;

  final Map<String, List>> _threadsByHandle = {};

  int _userPoints = 150000;
  int _partnerFollowers = 1420;
  int _partnerFollowing = 210;
  bool _isFollowingPartner = false;
  bool _isConnected = false;

  // Attached media state: 'image' or 'video'
  File? _pickedMediaFile;
  String? _pickedMediaType;
  String? _pickedMediaBase64;
  String? _pickedMediaName;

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
    _activePartnerName = widget.partnerName;
    _activePartnerHandle = widget.partnerHandle.startsWith('@')
        ? widget.partnerHandle
        : '@${widget.partnerHandle}';
    _activePartnerAvatar = widget.partnerAvatar;

    _seedInitialThreads();
    _initSocketConnection();
  }

  void _seedInitialThreads() {
    for (final c in _contacts) {
      final h = c['handle']!;
      _threadsByHandle[h] = [
        {
          'id': 'init-$h',
          'senderHandle': h,
          'recipientHandle': widget.currentUserHandle,
          'text': 'Assalamu alaikum wa rahmatullah.',
          'translatedText': 'السلام عليكم ورحمة الله',
          'mediaType': null,
          'mediaBase64': null,
          'localMediaPath': null,
          'pointsDeducted': 0,
          'timeLabel': 'Just now',
        },
      ];
    }
    _threadsByHandle.putIfAbsent(
      _activePartnerHandle,
      () => [
        {
          'id': 'init-active',
          'senderHandle': _activePartnerHandle,
          'recipientHandle': widget.currentUserHandle,
          'text': 'Assalamu alaikum wa rahmatullah.',
          'translatedText': 'السلام عليكم ورحمة الله',
          'mediaType': null,
          'mediaBase64': null,
          'localMediaPath': null,
          'pointsDeducted': 0,
          'timeLabel': 'Just now',
        },
      ],
    );
  }

  List> get _currentMessages =>
      _threadsByHandle[_activePartnerHandle] ?? const [];

  int get _currentMessageCost {
    if (_pickedMediaType == 'video') return _videoCostPts;
    if (_pickedMediaType == 'image') return _imageCostPts;
    return _textCostPts;
  }

  String _formatPts(int pts) {
    final s = pts.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  void _showBanner(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  void _topUpPoints(int amount) {
    setState(() {
      _userPoints += amount;
    });
    _showBanner(
      '+${_formatPts(amount)} points added. Current balance: ${_formatPts(_userPoints)} pts.',
    );
  }

  void _selectContact(Map<String, String> c) {
    setState(() {
      _activePartnerHandle = c['handle']!;
      _activePartnerName = c['name']!;
      _activePartnerAvatar = c['avatar']!;
      _threadsByHandle.putIfAbsent(_activePartnerHandle, () => []);
    });
    _scrollToBottom();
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
      final incomingHandle =
          (data['senderHandle'] ?? _activePartnerHandle).toString();
      setState(() {
        final list = _threadsByHandle.putIfAbsent(incomingHandle, () => []);
        list.add({
          'id': data['id'] ?? 'srv-${DateTime.now().millisecondsSinceEpoch}',
          'senderHandle': incomingHandle,
          'recipientHandle': widget.currentUserHandle,
          'text': (data['text'] ?? data['originalText'] ?? '').toString(),
          'translatedText':
              (data['translatedText'] ?? data['text'] ?? '').toString(),
          'mediaType': data['mediaType'],
          'mediaBase64': data['mediaBase64'] ?? data['imageBase64'],
          'localMediaPath': null,
          'pointsDeducted': 0,
          'timeLabel': (data['timeLabel'] ?? data['timestamp'] ?? 'Live').toString(),
        });
      });
      _scrollToBottom();
    });

    _socket.on('call_signal', (data) {
      if (!mounted || data is! Map) return;
      if (data['senderId']?.toString() == widget.currentUserId) return;
      final ev = data['event']?.toString() ?? '';
      if (ev == 'call_started' && !_isInCall) {
        _showBanner(
          'Incoming ${data['mode'] == 'video' ? 'Video' : 'Voice'} call from $_activePartnerName',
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

  Future<void> _pickMedia(String type) async {
    try {
      final XFile? file = type == 'video'
          ? await _picker.pickVideo(source: ImageSource.gallery)
          : await _picker.pickImage(
              source: ImageSource.gallery,
              imageQuality: 75,
            );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final maxBytes = type == 'video' ? _maxVideoBytes : _maxImageBytes;
      if (bytes.lengthInBytes > maxBytes) {
        _showBanner(
          type == 'video'
              ? 'Please choose a video smaller than 25MB.'
              : 'Please choose an image smaller than 8MB.',
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _pickedMediaFile = File(file.path);
        _pickedMediaType = type;
        _pickedMediaBase64 = base64Encode(bytes);
        _pickedMediaName = file.name;
      });
    } catch (_) {
      _showBanner('Unable to pick $type from gallery.');
    }
  }

  void _clearMedia() {
    setState(() {
      _pickedMediaFile = null;
      _pickedMediaType = null;
      _pickedMediaBase64 = null;
      _pickedMediaName = null;
    });
  }

  Future<void> _sendMessage() async {
    final textVal = _messageController.text.trim();
    if (textVal.isEmpty && _pickedMediaBase64 == null) {
      _showBanner('Please type a message or attach a photo/video first.');
      return;
    }

    final cost = _currentMessageCost;
    if (_userPoints < cost) {
      _showBanner(
        'Insufficient points! You need $cost pts, but you only have ${_formatPts(_userPoints)} pts.',
      );
      return;
    }

    final nextPts = _userPoints - cost;
    final nowTime = TimeOfDay.now().format(context);
    final mediaType = _pickedMediaType;
    final mediaB64 = _pickedMediaBase64;
    final localPath = _pickedMediaFile?.path;

    final newMessage = {
      'id': 'msg-${DateTime.now().millisecondsSinceEpoch}',
      'senderHandle': widget.currentUserHandle,
      'recipientHandle': _activePartnerHandle,
      'text': textVal,
      'translatedText': textVal,
      'mediaType': mediaType,
      'mediaBase64': mediaB64,
      'localMediaPath': localPath,
      'pointsDeducted': cost,
      'timeLabel': nowTime,
      'createdAt': DateTime.now().toIso8601String(),
    };

    setState(() {
      _userPoints = nextPts;
      final list = _threadsByHandle.putIfAbsent(_activePartnerHandle, () => []);
      list.add(newMessage);
    });

    _messageController.clear();
    _clearMedia();
    _scrollToBottom();
    _showBanner(
      'Sent! -$cost pts deducted. Remaining balance: ${_formatPts(nextPts)} pts.',
    );

    if (_isConnected) {
      _socket.emit('send_message', {
        'roomId': widget.roomId,
        'senderId': widget.currentUserId,
        'senderHandle': widget.currentUserHandle,
        'recipientHandle': _activePartnerHandle,
        'receiverLang': widget.receiverLanguage,
        'text': textVal,
        'messageText': textVal,
        'mediaType': mediaType,
        'imageBase64': mediaType == 'image' ? mediaB64 : null,
        'mediaBase64': mediaB64,
        'timeLabel': nowTime,
        'timestamp': nowTime,
      });
    }

    try {
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (widget.authToken != null && widget.authToken!.isNotEmpty)
          'Authorization': 'Bearer ${widget.authToken}',
      };
      await http.post(
        Uri.parse('${widget.serverUrl}/api/chat/send'),
        headers: headers,
        body: jsonEncode({
          ...newMessage,
          'remainingPoints': nextPts,
        }),
      );
    } catch (_) {}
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
                        backgroundImage: NetworkImage(_activePartnerAvatar),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _activePartnerName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '$_activePartnerHandle • ${widget.partnerCountry}',
                              style: const TextStyle(
                                color: Color(0xFFFDE68A),
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              _isConnected
                                  ? 'Online • Real-Time Ready'
                                  : 'Live Ready',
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
                          _isFollowingPartner ? 'Following' : '+ Follow',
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
      _showBanner('Insufficient points for call. Top up points to continue.');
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
        final list = _threadsByHandle.putIfAbsent(_activePartnerHandle, () => []);
        list.add({
          'id': 'call-${DateTime.now().millisecondsSinceEpoch}',
          'senderHandle': widget.currentUserHandle,
          'recipientHandle': _activePartnerHandle,
          'text':
              '${mode == 'video' ? 'Video call' : 'Voice call'} ended (${secs}s) • Billed $spent Pts',
          'translatedText':
              '${mode == 'video' ? 'Video call' : 'Voice call'} ended (${secs}s) • Billed $spent Pts',
          'mediaType': null,
          'mediaBase64': null,
          'localMediaPath': null,
          'pointsDeducted': spent,
          'timeLabel': TimeOfDay.now().format(context),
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
    final mediaType = msg['mediaType'] as String?;
    final localPath = msg['localMediaPath'] as String?;
    final b64 = msg['mediaBase64'] as String?;

    if (mediaType == 'video') {
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black38,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.videocam, color: Color(0xFFFDE68A), size: 22),
            SizedBox(width: 8),
            Text(
              'Video attachment sent',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      );
    }

    if (localPath != null && localPath.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(localPath),
            width: 220,
            height: 175,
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
              width: 220,
              height: 175,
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
    final currentCost = _currentMessageCost;

    return Scaffold(
      backgroundColor: const Color(0xFF061B15),
      appBar: AppBar(
        backgroundColor: const Color(0xFF073D2D),
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: InkWell(
          onTap: _openPartnerProfileSheet,
          child: Row(
            children: [
              const SizedBox(width: 6),
              CircleAvatar(
                radius: 18,
                backgroundImage: NetworkImage(_activePartnerAvatar),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _activePartnerName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '$_activePartnerHandle • Pts: ${_formatPts(_userPoints)}',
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
          TextButton(
            onPressed: () => _topUpPoints(5000),
            child: const Text(
              '+5,000 Pts',
              style: TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.bold),
            ),
          ),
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
              // Contact switcher strip + tariff bar
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                color: Colors.black26,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _contacts.map((c) {
                          final selected = c['handle'] == _activePartnerHandle;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(c['name']!),
                              selected: selected,
                              selectedColor: const Color(0xFF0E6B50),
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              backgroundColor: Colors.white10,
                              onSelected: (_) => _selectContact(c),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Cost: 10 pts Text • 25 pts Photo • 50 pts Video',
                      style: TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: _currentMessages.isEmpty
                    ? Center(
                        child: Text(
                          'Start a respectful real-time conversation with $_activePartnerName.',
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(14),
                        itemCount: _currentMessages.length,
                        itemBuilder: (context, index) {
                          final msg = _currentMessages[index];
                          final isMe = msg['senderHandle'].toString() ==
                              widget.currentUserHandle;
                          final orig = (msg['text'] ?? '').toString();
                          final trans = (msg['translatedText'] ?? '').toString();
                          final ptsDeducted = (msg['pointsDeducted'] ?? 0) as int;

                          return Align(
                            alignment:
                                isMe ? Alignment.centerRight : Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (!isMe) ...[
                                  GestureDetector(
                                    onTap: _openPartnerProfileSheet,
                                    child: CircleAvatar(
                                      radius: 15,
                                      backgroundImage:
                                          NetworkImage(_activePartnerAvatar),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Container(
                                  margin: const EdgeInsets.symmetric(vertical: 5),
                                  padding: const EdgeInsets.all(12),
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.of(context).size.width * 0.75,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMe
                                        ? const Color(0xFF0E6B50)
                                        : const Color(0xFF15202B),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isMe
                                          ? const Color(0xFFD4AF37).withOpacity(0.45)
                                          : Colors.white12,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (orig.isNotEmpty)
                                        Text(
                                          orig,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      _buildMessageMedia(msg),
                                      if (orig.isNotEmpty &&
                                          trans.isNotEmpty &&
                                          orig != trans) ...[
                                        const Divider(
                                          color: Colors.white24,
                                          height: 10,
                                        ),
                                        Text(
                                          trans,
                                          style: const TextStyle(
                                            color: Color(0xFFFDE68A),
                                            fontSize: 12,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 5),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            (msg['timeLabel'] ?? '').toString(),
                                            style: const TextStyle(
                                              color: Colors.white60,
                                              fontSize: 10,
                                            ),
                                          ),
                                          if (ptsDeducted > 0) ...[
                                            const SizedBox(width: 10),
                                            Text(
                                              '-$ptsDeducted pts',
                                              style: const TextStyle(
                                                color: Color(0xFFFDE68A),
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ],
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

              if (_pickedMediaFile != null)
                Container(
                  color: const Color(0xFF111827),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      if (_pickedMediaType == 'image')
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            _pickedMediaFile!,
                            width: 46,
                            height: 46,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        const Icon(
                          Icons.videocam,
                          color: Color(0xFFFDE68A),
                          size: 32,
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_pickedMediaName ?? 'Attachment'} (-$currentCost pts)',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFFDE68A),
                            fontSize: 12,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.redAccent),
                        onPressed: _clearMedia,
                      ),
                    ],
                  ),
                ),

              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
                color: const Color(0xFF111827),
                child: Column(
                  children: [
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => _pickMedia('image'),
                          icon: const Icon(Icons.photo_library,
                              color: Color(0xFFFDE68A), size: 18),
                          label: const Text(
                            'Send Photo (-25 pts)',
                            style: TextStyle(
                                color: Color(0xFFFDE68A), fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () => _pickMedia('video'),
                          icon: const Icon(Icons.videocam,
                              color: Color(0xFFFDE68A), size: 18),
                          label: const Text(
                            'Send Video (-50 pts)',
                            style: TextStyle(
                                color: Color(0xFFFDE68A), fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              hintText: 'Write a respectful message (10 pts)...',
                              hintStyle: const TextStyle(
                                  color: Colors.white54, fontSize: 13),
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
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0E6B50),
                            foregroundColor: const Color(0xFFFDE68A),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _sendMessage,
                          child: Text(
                            'Send (-$currentCost pts)',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ],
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFD4AF37)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${_callMode == 'video' ? 'Video' : 'Voice'} • $mins:$secs',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Billed: $_callPointsSpent Pts • Bal: ${_formatPts(_userPoints)} Pts',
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
                          backgroundImage: NetworkImage(_activePartnerAvatar),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _activePartnerName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Rate: $activeRate Pts / min',
                          style: const TextStyle(
                              color: Color(0xFF6EE7B7), fontSize: 12),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton.filled(
                          style: IconButton.styleFrom(
                              backgroundColor: Colors.white24),
                          icon: Icon(
                            _isMuted ? Icons.mic_off : Icons.mic,
                            color: Colors.white,
                          ),
                          onPressed: () =>
                              setState(() => _isMuted = !_isMuted),
                        ),
                        const SizedBox(width: 16),
                        if (_callMode == 'video') ...[
                          IconButton.filled(
                            style: IconButton.styleFrom(
                                backgroundColor: Colors.white24),
                            icon: Icon(
                              _isCamOff ? Icons.videocam_off : Icons.videocam,
                              color: Colors.white,
                            ),
                            onPressed: () =>
                                setState(() => _isCamOff = !_isCamOff),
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