import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'live_stream_screen.dart';
import 'payout_guide_screen.dart';
import 'report_screen.dart';
import 'settings_screen.dart';
import 'wallet_screen.dart';

class FeedScreen extends StatefulWidget {
  final String currentUserId;
  final String currentUserName;
  final String currentUserGender;
  final String currentUserCountry;
  final String? currentUserAvatar;
  final String? authToken;
  final String apiBaseUrl;

  const FeedScreen({
    super.key,
    this.currentUserId = 'member',
    this.currentUserName = 'HalalMate Member',
    this.currentUserGender = '',
    this.currentUserCountry = 'Nigeria',
    this.currentUserAvatar,
    this.authToken,
    this.apiBaseUrl = 'https://ayax-halallink-backend.onrender.com',
  });

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  static const String _defaultAvatarUrl =
      'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=200&q=80';

  static const int _commentPointCost = 5;

  static const List<String> _allCountries = [
    'All Countries',
    'Nigeria',
    'Egypt',
    'Türkiye',
    'Saudi Arabia',
    'United Arab Emirates',
    'Qatar',
    'United Kingdom',
    'United States',
    'Canada',
    'Malaysia',
    'Indonesia',
    'Morocco',
    'Jordan',
    'Kuwait',
    'South Africa',
    'Ghana',
    'Kenya',
    'Senegal',
    'Germany',
    'France',
  ];

  static const List<String> _quickChips = [
    'All Countries',
    'Nigeria',
    'Egypt',
    'Türkiye',
    'Saudi Arabia',
    'UAE',
    'United Kingdom',
    'United States',
    'Malaysia',
  ];

  static const List> _worldLanguages = [
    {'code': 'ha', 'name': 'Hausa'},
    {'code': 'en', 'name': 'English'},
    {'code': 'ar', 'name': 'العربية (Arabic)'},
    {'code': 'fr', 'name': 'Français (French)'},
    {'code': 'ur', 'name': 'اردو (Urdu)'},
    {'code': 'tr', 'name': 'Türkçe (Turkish)'},
    {'code': 'es', 'name': 'Español (Spanish)'},
    {'code': 'pt', 'name': 'Português (Portuguese)'},
    {'code': 'sw', 'name': 'Kiswahili (Swahili)'},
    {'code': 'yo', 'name': 'Yorùbá'},
    {'code': 'ig', 'name': 'Ìgbò'},
    {'code': 'ff', 'name': 'Fulfulde'},
    {'code': 'id', 'name': 'Bahasa Indonesia'},
    {'code': 'ms', 'name': 'Bahasa Melayu'},
    {'code': 'bn', 'name': 'বাংলা (Bengali)'},
    {'code': 'fa', 'name': 'فارسی (Persian)'},
    {'code': 'ru', 'name': 'Русский (Russian)'},
    {'code': 'de', 'name': 'Deutsch (German)'},
    {'code': 'it', 'name': 'Italiano (Italian)'},
    {'code': 'zh', 'name': '中文 (Chinese)'},
    {'code': 'ja', 'name': '日本語 (Japanese)'},
    {'code': 'ko', 'name': '한국어 (Korean)'},
    {'code': 'hi', 'name': 'हिन्दी (Hindi)'},
    {'code': 'ta', 'name': 'தமிழ் (Tamil)'},
    {'code': 'ps', 'name': 'پښتو (Pashto)'},
    {'code': 'am', 'name': 'አማርኛ (Amharic)'},
    {'code': 'so', 'name': 'Soomaali (Somali)'},
    {'code': 'tl', 'name': 'Tagalog / Filipino'},
  ];

  final TextEditingController _searchController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _activeSection = 'feed'; // 'feed' | 'people' | 'matching'
  String _matchTierFilter = 'all'; // 'all' | 'mutual' | 'partial'
  String _selectedCountry = 'All Countries';
  String _activeLanguage = 'Hausa';

  late String _sessionGender; // '' | 'male' | 'female'
  int _userPoints = 150000;
  final int _baseFollowers = 128;
  final int _baseFollowing = 42;
  int _extraFollowers = 0;

  final Set<String> _followingIds = {};
  final Set<String> _hiddenPostIds = {};

  File? _pickedAvatarFile;
  late String _userAvatarUrl;

  final List> _communityUsers = [
    {
      'id': 'u-1',
      'name': 'Ibrahim Al-Amin',
      'username': '@ibrahim_amin',
      'gender': 'male',
      'age': 28,
      'country': 'Nigeria',
      'city': 'Kano & Abuja',
      'religiosity': 'Practicing Daily Prayers',
      'roleTitle': 'Community Mentor & Tech Lead',
      'followers': 1420,
      'following': 215,
      'avatar':
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
      'bio':
          'Sharing reminders on family ethics, halal enterprise, and youth mentorship.',
      'tags': ['Verified', 'Mentor', 'Halal Tech'],
    },
    {
      'id': 'u-2',
      'name': 'Amina Yusuf',
      'username': '@amina_yusuf',
      'gender': 'female',
      'age': 24,
      'country': 'Nigeria',
      'city': 'Kano',
      'religiosity': 'Very Practicing',
      'roleTitle': 'Clinical Pharmacist',
      'followers': 980,
      'following': 164,
      'avatar':
          'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=200&q=80',
      'bio':
          "Pharmacist & educator passionate about modest living, Qur'anic study, and marriage readiness.",
      'tags': ['Kano', 'Wali Supported', 'Educator'],
    },
    {
      'id': 'u-3',
      'name': 'Mohamed Marzouk',
      'username': '@m_marzouk',
      'gender': 'male',
      'age': 31,
      'country': 'Egypt',
      'city': 'Cairo',
      'religiosity': 'Practicing Daily Prayers',
      'roleTitle': 'Textile & Apparel Operations',
      'followers': 2310,
      'following': 309,
      'avatar':
          'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=200&q=80',
      'bio':
          'Building ethical cross-border trade and supporting skilled artisans in Cairo and beyond.',
      'tags': ['Cairo', 'Trade', 'Verified'],
    },
    {
      'id': 'u-4',
      'name': 'Zeynep Kaya',
      'username': '@zeynep_kaya',
      'gender': 'female',
      'age': 26,
      'country': 'Türkiye',
      'city': 'Istanbul',
      'religiosity': 'Practicing Daily Prayers',
      'roleTitle': 'Architect & Designer',
      'followers': 1750,
      'following': 240,
      'avatar':
          'https://images.unsplash.com/photo-1580489944761-15a19d654956?auto=format&fit=crop&w=200&q=80',
      'bio':
          'Designing serene spaces and connecting with sincere, family-oriented brothers and sisters.',
      'tags': ['Istanbul', 'Design', 'Family-Focused'],
    },
    {
      'id': 'u-5',
      'name': 'Omar Al-Harbi',
      'username': '@omar_harbi',
      'gender': 'male',
      'age': 29,
      'country': 'Saudi Arabia',
      'city': 'Riyadh',
      'religiosity': 'Very Practicing',
      'roleTitle': 'Product & Islamic Finance Analyst',
      'followers': 3120,
      'following': 190,
      'avatar':
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=200&q=80',
      'bio':
          'Focused on halal finance, purposeful marriage, and building peaceful households.',
      'tags': ['Riyadh', 'Finance', 'Sunnah Values'],
    },
    {
      'id': 'u-6',
      'name': 'Aisha Rahman',
      'username': '@aisha_rahman',
      'gender': 'female',
      'age': 25,
      'country': 'United Kingdom',
      'city': 'London',
      'religiosity': 'Very Practicing',
      'roleTitle': 'Medical Researcher',
      'followers': 1540,
      'following': 275,
      'avatar':
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=200&q=80',
      'bio':
          'Researcher in London valuing knowledge, humility, and sincere companionship.',
      'tags': ['London', 'Healthcare', 'Practicing'],
    },
    {
      'id': 'u-7',
      'name': 'Tariq Mansoor',
      'username': '@tariq_mansoor',
      'gender': 'male',
      'age': 27,
      'country': 'United Arab Emirates',
      'city': 'Dubai',
      'religiosity': 'Practicing Daily Prayers',
      'roleTitle': 'Logistics & Mobility Lead',
      'followers': 890,
      'following': 145,
      'avatar':
          'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?auto=format&fit=crop&w=200&q=80',
      'bio':
          'Working across global mobility and connecting with serious, respectful individuals.',
      'tags': ['Dubai', 'Global', 'Serious'],
    },
    {
      'id': 'u-8',
      'name': 'Nurul Huda',
      'username': '@nurul_huda',
      'gender': 'female',
      'age': 24,
      'country': 'Malaysia',
      'city': 'Kuala Lumpur',
      'religiosity': 'Practicing Daily Prayers',
      'roleTitle': 'Software Engineer',
      'followers': 1190,
      'following': 210,
      'avatar':
          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
      'bio':
          'Building helpful digital tools and seeking a respectful, faith-centered partner.',
      'tags': ['Kuala Lumpur', 'Tech', 'Modest'],
    },
  ];

  final List> _posts = [
    {
      'id': 'p-1',
      'authorId': 'u-1',
      'authorHandle': '@ibrahim_amin',
      'country': 'Nigeria',
      'category': 'Marriage & Family',
      'time': '2 hours ago',
      'text':
          'Alhamdulillah, attended the weekend seminar on marriage and family ethics. Mutual respect, Taqwa, and clear communication build lasting homes.',
      'imageUrl': null,
      'localFilePath': null,
      'likes': 24,
      'commentsCount': 1,
      'commentsList': >[
        {
          'author': 'Amina Yusuf',
          'text': 'Barakallahu feek for sharing this reminder!',
        },
      ],
      'edited': false,
    },
    {
      'id': 'p-2',
      'authorId': 'u-2',
      'authorHandle': '@amina_yusuf',
      'country': 'Nigeria',
      'category': 'Islamic Reminder',
      'time': '3 hours ago',
      'text':
          'Gratitude and patience in daily life bring tranquility to the heart and strength to every halal relationship.',
      'imageUrl': null,
      'localFilePath': null,
      'likes': 37,
      'commentsCount': 0,
      'commentsList': >[],
      'edited': false,
    },
    {
      'id': 'p-3',
      'authorId': 'u-3',
      'authorHandle': '@m_marzouk',
      'country': 'Egypt',
      'category': 'Halal Business & Career',
      'time': '4 hours ago',
      'text':
          'Honesty in contracts and craftsmanship brings barakah to every business partnership. Greetings from Cairo to all HalalMate members!',
      'imageUrl': null,
      'localFilePath': null,
      'likes': 41,
      'commentsCount': 0,
      'commentsList': >[],
      'edited': false,
    },
    {
      'id': 'p-4',
      'authorId': 'u-4',
      'authorHandle': '@zeynep_kaya',
      'country': 'Türkiye',
      'category': 'Islamic Reminder',
      'time': '6 hours ago',
      'text':
          'Kindness in everyday speech is an act of charity. May Allah bless our families and grant sincere, righteous companionships.',
      'imageUrl': null,
      'localFilePath': null,
      'likes': 63,
      'commentsCount': 0,
      'commentsList': >[],
      'edited': false,
    },
    {
      'id': 'p-5',
      'authorId': 'u-5',
      'authorHandle': '@omar_harbi',
      'country': 'Saudi Arabia',
      'category': 'Community & Adab',
      'time': '9 hours ago',
      'text':
          'Clarity of intention from day one saves time and honors everyone involved in halal matchmaking.',
      'imageUrl': null,
      'localFilePath': null,
      'likes': 52,
      'commentsCount': 0,
      'commentsList': >[],
      'edited': false,
    },
    {
      'id': 'p-6',
      'authorId': 'u-6',
      'authorHandle': '@aisha_rahman',
      'country': 'United Kingdom',
      'category': 'Marriage & Family',
      'time': '11 hours ago',
      'text':
          'Shared values, sincerity, and family respect are the true foundation of a blessed marriage.',
      'imageUrl': null,
      'localFilePath': null,
      'likes': 48,
      'commentsCount': 0,
      'commentsList': >[],
      'edited': false,
    },
  ];

  final List> _liveRooms = [
    {
      'id': 'live-1',
      'hostName': 'Ibrahim Al-Amin',
      'handle': '@ibrahim_amin',
      'gender': 'male',
      'country': 'Nigeria',
      'title': 'Halal Marriage Readiness & Adab Q&A',
      'viewers': 184,
      'avatar':
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=160&q=80',
    },
    {
      'id': 'live-2',
      'hostName': 'Zeynep Kaya',
      'handle': '@zeynep_kaya',
      'gender': 'female',
      'country': 'Türkiye',
      'title': 'Peaceful Homes & Daily Gratitude',
      'viewers': 96,
      'avatar':
          'https://images.unsplash.com/photo-1580489944761-15a19d654956?auto=format&fit=crop&w=160&q=80',
    },
  ];

  @override
  void initState() {
    super.initState();
    _sessionGender = widget.currentUserGender.toLowerCase();
    if (_sessionGender != 'male' && _sessionGender != 'female') {
      _sessionGender = '';
    }
    _userAvatarUrl = (widget.currentUserAvatar != null &&
            widget.currentUserAvatar!.trim().isNotEmpty)
        ? widget.currentUserAvatar!.trim()
        : _defaultAvatarUrl;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _userHandle {
    final clean = widget.currentUserId.replaceAll('@', '').trim();
    return clean.isEmpty ? '@member' : '@$clean';
  }

  int get _totalFollowers => _baseFollowers + _extraFollowers;
  int get _totalFollowing => _baseFollowing + _followingIds.length;

  String _formatPts(int pts) {
    final s = pts.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  Map<String, String> _headers() {
    final token = widget.authToken?.trim() ?? '';
    return <String, String>{
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  ImageProvider _currentUserAvatarProvider() {
    if (_pickedAvatarFile != null && _pickedAvatarFile!.existsSync()) {
      return FileImage(_pickedAvatarFile!);
    }
    if (_userAvatarUrl.startsWith('/') || _userAvatarUrl.contains(':\\')) {
      final f = File(_userAvatarUrl);
      if (f.existsSync()) return FileImage(f);
    }
    if (_userAvatarUrl.startsWith('data:image')) {
      return MemoryImage(base64Decode(_userAvatarUrl.split(',').last));
    }
    return NetworkImage(_userAvatarUrl);
  }

  ImageProvider _imageProviderFromString(String src, {String? localPath}) {
    if (localPath != null && localPath.isNotEmpty) {
      final f = File(localPath);
      if (f.existsSync()) return FileImage(f);
    }
    if (src.startsWith('/') || src.contains(':\\')) {
      final f = File(src);
      if (f.existsSync()) return FileImage(f);
    }
    if (src.startsWith('data:image')) {
      return MemoryImage(base64Decode(src.split(',').last));
    }
    return NetworkImage(src);
  }

  Future<void> _changeProfileAvatar() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return;
      setState(() {
        _pickedAvatarFile = File(file.path);
        _userAvatarUrl = file.path;
      });
      _showSnack('Profile photo updated across your feed!');
    } catch (_) {
      _showSnack('Unable to open gallery. Please check permissions.');
    }
  }

  bool _isAllowedByGenderRule(String? targetGender) {
    final their = (targetGender ?? '').toLowerCase().trim();
    if (their.isEmpty) return true;
    if (_sessionGender == 'male') return their == 'female';
    if (_sessionGender == 'female') return their == 'male';
    return true;
  }

  void _setSessionGender(String gender) {
    setState(() {
      _sessionGender = gender == 'female' ? 'female' : 'male';
    });
  }

  String _normalizeCountry(String country) {
    if (country == 'UAE') return 'United Arab Emirates';
    return country;
  }

  void _selectCountry(String country) {
    setState(() {
      _selectedCountry = _normalizeCountry(country);
    });
  }

  void _toggleFollow(String userId) {
    final person = _communityUsers.firstWhere(
      (u) => u['id'] == userId,
      orElse: () => <String, dynamic>{},
    );
    if (person.isEmpty) return;

    setState(() {
      if (_followingIds.contains(userId)) {
        _followingIds.remove(userId);
        person['followers'] =
            ((person['followers'] as int) - 1).clamp(0, 999999);
      } else {
        _followingIds.add(userId);
        person['followers'] = (person['followers'] as int) + 1;
      }
    });
  }

  void _goToLive({bool isHost = true, Map<String, dynamic>? room}) {
    final roomId = room != null
        ? 'halalmate_${room['id']}'
        : 'halalmate_live_${widget.currentUserId}';
    final displayName =
        room != null ? (room['hostName'] as String) : widget.currentUserName;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveStreamScreen(
          liveId: roomId,
          userId: widget.currentUserId,
          userName: displayName,
          isHost: isHost,
        ),
      ),
    );
  }

  void _openRouteOrScreen(String routeName, Widget fallbackScreen) {
    Navigator.of(context).pop();
    try {
      Navigator.of(context).pushNamed(routeName);
    } catch (_) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => fallbackScreen),
      );
    }
  }

  bool _canManagePost(Map<String, dynamic> post) {
    if (post['authorId'] == 'self_user') return true;
    final handle = (post['authorHandle'] ?? '').toString().toLowerCase();
    return handle.isNotEmpty && handle == _userHandle.toLowerCase();
  }

  void _hidePost(String postId) {
    setState(() {
      _hiddenPostIds.add(postId);
    });
  }

  void _unhideAllPosts() {
    setState(() {
      _hiddenPostIds.clear();
    });
  }

  Future<void> _deletePost(String postId) async {
    setState(() {
      _posts.removeWhere((p) => p['id'] == postId);
    });

    try {
      final base = widget.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      await http.delete(
        Uri.parse('$base/api/posts/${Uri.encodeComponent(postId)}'),
        headers: _headers(),
      );
    } catch (_) {}

    _showSnack('Post deleted.');
  }

  void _openReportModal(Map<String, dynamic> post) {
    String selectedReason = 'Inappropriate or immodest content';
    final notesCtrl = TextEditingController();
    const reasons = [
      'Inappropriate or immodest content',
      'Harassment or disrespect',
      'Spam or misleading profile',
      'Fraud or financial request',
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF111827),
          title: const Text('Report Post or Member',
              style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reporting post (${post['category']}) by ${post['authorHandle'] ?? 'member'}.',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedReason,
                dropdownColor: const Color(0xFF1E293B),
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Reason for Report',
                  labelStyle: TextStyle(color: Colors.white70),
                  border: OutlineInputBorder(),
                ),
                items: reasons
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedReason = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  hintText: 'Additional details (optional)...',
                  hintStyle: TextStyle(color: Colors.white54),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0E6B50),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final postId = post['id'].toString();
                Navigator.pop(ctx);
                setState(() => _hiddenPostIds.add(postId));
                _showSnack('Report submitted ($selectedReason). Post hidden.');
              },
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }

  void _openMemberProfileModal(String authorId, String authorHandle) {
    final isSelf = authorId == 'self_user' ||
        (authorHandle.isNotEmpty &&
            authorHandle.toLowerCase() == _userHandle.toLowerCase());

    final person = isSelf
        ? <String, dynamic>{
            'id': 'self_user',
            'name': widget.currentUserName,
            'username': _userHandle,
            'age': '',
            'country': widget.currentUserCountry,
            'city': '',
            'roleTitle': 'HalalMate Member',
            'followers': _totalFollowers,
            'avatar': _userAvatarUrl,
            'bio': 'Active HalalMate member.',
          }
        : _communityUsers.firstWhere(
            (u) => u['id'] == authorId,
            orElse: () => _communityUsers.first,
          );

    final memberPosts = _posts.where((p) {
      if (_hiddenPostIds.contains(p['id'])) return false;
      if (isSelf) return _canManagePost(p);
      return p['authorId'] == person['id'] ||
          (p['authorHandle'] ?? '').toString().toLowerCase() ==
              person['username'].toString().toLowerCase();
    }).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundImage: isSelf
                      ? _currentUserAvatarProvider()
                      : NetworkImage(person['avatar'].toString()),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${person['name']}${person['age'].toString().isNotEmpty ? ', ${person['age']}' : ''}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${person['username']} • ${person['country']}${person['city'].toString().isNotEmpty ? ' (${person['city']})' : ''}',
                        style: const TextStyle(
                            color: Color(0xFFFDE68A), fontSize: 12),
                      ),
                      Text(
                        '${person['roleTitle']} • ${person['followers']} Followers',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              person['bio'].toString(),
              style: const TextStyle(
                  color: Colors.white70, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),
            Text(
              'Posts by ${person['name']} (${memberPosts.length})',
              style: const TextStyle(
                  color: Color(0xFFFDE68A),
                  fontSize: 14,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (memberPosts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No visible posts from this member yet.',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              )
            else
              ...memberPosts.map((mp) {
                final imgSrc = (mp['imageUrl'] ?? '').toString();
                final localPath = mp['localFilePath'] as String?;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(mp['category'].toString(),
                              style: const TextStyle(
                                  color: Color(0xFFFDE68A), fontSize: 11)),
                          Text(mp['time'].toString(),
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 11)),
                        ],
                      ),
                      if (mp['text'].toString().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(mp['text'].toString(),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 13)),
                      ],
                      if ((localPath != null && localPath.isNotEmpty) ||
                          imgSrc.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image(
                            image: _imageProviderFromString(imgSrc,
                                localPath: localPath),
                            height: 170,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  void _openLanguageModal() {
    String draftLang = _activeLanguage;
    String? pendingConfirmLang;
    String searchFilter = '';
    final customCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final filteredLangs = _worldLanguages.where((item) {
            if (searchFilter.trim().isEmpty) return true;
            final q = searchFilter.trim().toLowerCase();
            return item['name'].toString().toLowerCase().contains(q) ||
                item['code'].toString().toLowerCase().contains(q);
          }).toList();

          return AlertDialog(
            backgroundColor: const Color(0xFF111827),
            title: const Text('Set Your Language',
                style: TextStyle(color: Colors.white)),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active language: $_activeLanguage. Select a language or type your own, then re-confirm before applying.',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      decoration: const InputDecoration(
                        hintText: 'Search world languages...',
                        hintStyle: TextStyle(color: Colors.white54),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) => setDialogState(() => searchFilter = v),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: customCtrl,
                      style: const TextStyle(
                          color: Color(0xFFFDE68A), fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'Or enter your own custom language',
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) {
                        if (v.trim().isNotEmpty) {
                          setDialogState(() {
                            draftLang = v.trim();
                            if (pendingConfirmLang != null) {
                              pendingConfirmLang = draftLang;
                            }
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 190),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: filteredLangs.length,
                        itemBuilder: (_, idx) {
                          final name = filteredLangs[idx]['name'].toString();
                          final isSel =
                              draftLang.toLowerCase() == name.toLowerCase();
                          return ListTile(
                            dense: true,
                            tileColor: isSel
                                ? const Color(0xFF0E6B50).withValues(alpha: 0.45)
                                : null,
                            title: Text(
                              name,
                              style: TextStyle(
                                color: isSel
                                    ? const Color(0xFFFDE68A)
                                    : Colors.white,
                                fontWeight:
                                    isSel ? FontWeight.bold : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                            onTap: () {
                              customCtrl.clear();
                              setDialogState(() {
                                draftLang = name;
                                if (pendingConfirmLang != null) {
                                  pendingConfirmLang = draftLang;
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Selected language: $draftLang',
                      style: const TextStyle(
                          color: Color(0xFFFDE68A),
                          fontSize: 12,
                          fontWeight: FontWeight.bold),
                    ),
                    if (pendingConfirmLang != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4AF37).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color:
                                  const Color(0xFFD4AF37).withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          'Please re-confirm: change language to "$pendingConfirmLang"?',
                          style: const TextStyle(
                              color: Color(0xFFFDE68A),
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: pendingConfirmLang != null
                      ? const Color(0xFFD4AF37)
                      : const Color(0xFF0E6B50),
                  foregroundColor: pendingConfirmLang != null
                      ? const Color(0xFF073D2D)
                      : Colors.white,
                ),
                onPressed: () {
                  if (pendingConfirmLang == null) {
                    setDialogState(() => pendingConfirmLang = draftLang);
                    return;
                  }
                  final chosen = pendingConfirmLang!;
                  setState(() => _activeLanguage = chosen);
                  Navigator.pop(ctx);
                  _showSnack('Language set to $chosen.');
                },
                child: Text(pendingConfirmLang != null
                    ? 'Re-Confirm & Apply'
                    : 'Set Language'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSidebarDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFF0B192C),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF11223A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: const Color(0xFFD4AF37).withValues(alpha: 0.45)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundImage: _currentUserAvatarProvider(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.currentUserName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '💎 ${_formatPts(_userPoints)} Pts • $_activeLanguage',
                          style: const TextStyle(
                            color: Color(0xFFFDE68A),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.dynamic_feed, color: Color(0xFF34D399)),
              title: const Text('Community Feed',
                  style: TextStyle(color: Colors.white)),
              selected: _activeSection == 'feed',
              onTap: () {
                setState(() => _activeSection = 'feed');
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.people_outline, color: Color(0xFF34D399)),
              title: const Text('People & Members',
                  style: TextStyle(color: Colors.white)),
              selected: _activeSection == 'people',
              onTap: () {
                setState(() => _activeSection = 'people');
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.favorite_border, color: Color(0xFF34D399)),
              title: const Text('Nikah Matching',
                  style: TextStyle(color: Colors.white)),
              selected: _activeSection == 'matching',
              onTap: () {
                setState(() => _activeSection = 'matching');
                Navigator.pop(context);
              },
            ),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.menu_book_rounded,
                  color: Color(0xFFFDE68A)),
              title: const Text(
                'Payouts & Rules Guide',
                style: TextStyle(
                  color: Color(0xFFFDE68A),
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: const Text(
                '60% payout share, saved account & rules',
                style: TextStyle(color: Colors.white60, fontSize: 11),
              ),
              onTap: () => _openRouteOrScreen(
                '/payout_guide',
                PayoutGuideScreen(apiBaseUrl: widget.apiBaseUrl),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet,
                  color: Color(0xFF34D399)),
              title: const Text('Wallet & Cash Out',
                  style: TextStyle(color: Colors.white)),
              onTap: () => _openRouteOrScreen(
                '/wallet',
                WalletScreen(apiBaseUrl: widget.apiBaseUrl),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.language, color: Color(0xFFFDE68A)),
              title: const Text('Language',
                  style: TextStyle(color: Colors.white)),
              subtitle: Text(
                _activeLanguage,
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
              onTap: () {
                Navigator.pop(context);
                _openLanguageModal();
              },
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined, color: Color(0xFFF87171)),
              title: const Text('Report Safety Issue',
                  style: TextStyle(color: Colors.white)),
              onTap: () => _openRouteOrScreen(
                '/report',
                ReportScreen(apiBaseUrl: widget.apiBaseUrl),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.settings, color: Colors.white70),
              title: const Text('Settings',
                  style: TextStyle(color: Colors.white)),
              onTap: () => _openRouteOrScreen(
                '/settings',
                SettingsScreen(apiBaseUrl: widget.apiBaseUrl),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visiblePosts = _posts.where((p) {
      if (_hiddenPostIds.contains(p['id'])) return false;
      if (_selectedCountry != 'All Countries' &&
          p['country'] != _selectedCountry) {
        return false;
      }
      final q = _searchController.text.trim().toLowerCase();
      if (q.isNotEmpty) {
        final hay =
            '${p['text']} ${p['authorHandle']} ${p['category']} ${p['country']}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    final visiblePeople = _communityUsers.where((u) {
      if (!_isAllowedByGenderRule(u['gender']?.toString())) return false;
      if (_selectedCountry != 'All Countries' &&
          u['country'] != _selectedCountry) {
        return false;
      }
      final q = _searchController.text.trim().toLowerCase();
      if (q.isNotEmpty) {
        final hay =
            '${u['name']} ${u['username']} ${u['country']} ${u['city']} ${u['roleTitle']} ${u['bio']}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF061326),
      drawer: _buildSidebarDrawer(),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B192C),
        foregroundColor: Colors.white,
        title: const Text(
          'HalalMate',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Payouts & Rules Guide',
            icon: const Icon(Icons.menu_book_rounded, color: Color(0xFFFDE68A)),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PayoutGuideScreen(apiBaseUrl: widget.apiBaseUrl),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Go Live',
            icon: const Icon(Icons.videocam, color: Color(0xFF34D399)),
            onPressed: () => _goToLive(isHost: true),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _changeProfileAvatar,
                child: CircleAvatar(
                  radius: 24,
                  backgroundImage: _currentUserAvatarProvider(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.currentUserName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
                    Text(
                      '$_userHandle • $_totalFollowers Followers • $_totalFollowing Following',
                      style:
                          const TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _userPoints += 0;
                    _extraFollowers += 0;
                  });
                  _setSessionGender(_sessionGender == 'male' ? 'female' : 'male');
                },
                icon: const Icon(Icons.swap_horiz,
                    color: Color(0xFFFDE68A), size: 16),
                label: Text(
                  _sessionGender.isEmpty ? 'Gender: All' : 'Gender: $_sessionGender',
                  style:
                      const TextStyle(color: Color(0xFFFDE68A), fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search posts, members, countries...',
              hintStyle: const TextStyle(color: Colors.white54),
              prefixIcon: const Icon(Icons.search, color: Colors.white54),
              filled: true,
              fillColor: const Color(0xFF11223A),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _quickChips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final chip = _quickChips[i];
                final norm = _normalizeCountry(chip);
                final active = _selectedCountry == norm;
                return ChoiceChip(
                  label: Text(chip),
                  selected: active,
                  selectedColor: const Color(0xFF0E6B50),
                  backgroundColor: const Color(0xFF11223A),
                  labelStyle: TextStyle(
                    color: active ? Colors.white : Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => _selectCountry(chip),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _allCountries.contains(_selectedCountry)
                ? _selectedCountry
                : 'All Countries',
            dropdownColor: const Color(0xFF11223A),
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              labelText: 'Country Filter',
              labelStyle: const TextStyle(color: Colors.white70),
              filled: true,
              fillColor: const Color(0xFF11223A),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            items: _allCountries
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) {
              if (v != null) _selectCountry(v);
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _SectionTabBtn(
                label: 'Feed (${visiblePosts.length})',
                active: _activeSection == 'feed',
                onTap: () => setState(() => _activeSection = 'feed'),
              ),
              const SizedBox(width: 8),
              _SectionTabBtn(
                label: 'People (${visiblePeople.length})',
                active: _activeSection == 'people',
                onTap: () => setState(() => _activeSection = 'people'),
              ),
              const SizedBox(width: 8),
              _SectionTabBtn(
                label: 'Matching',
                active: _activeSection == 'matching',
                onTap: () => setState(() => _activeSection = 'matching'),
              ),
            ],
          ),
          if (_hiddenPostIds.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _unhideAllPosts,
                child: Text(
                  'Unhide ${_hiddenPostIds.length} hidden post(s)',
                  style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 12),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (_activeSection == 'feed') ...[
            if (_liveRooms.isNotEmpty) ...[
              const Text(
                'Active Live Rooms',
                style: TextStyle(
                    color: Color(0xFFFDE68A),
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
              ),
              const SizedBox(height: 8),
              ..._liveRooms.map((room) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF11223A),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: const Color(0xFF34D399).withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundImage:
                              NetworkImage(room['avatar'].toString()),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                room['title'].toString(),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13),
                              ),
                              Text(
                                '${room['hostName']} • ${room['country']} • ${room['viewers']} watching',
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0E6B50),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () =>
                              _goToLive(isHost: false, room: room),
                          child: const Text('Join',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 6),
            ],
            ...visiblePosts.map((post) {
              final postId = post['id'].toString();
              final authorId = post['authorId'].toString();
              final handle = post['authorHandle'].toString();
              final comments =
                  (post['commentsList'] as List?)?.cast>() ??
                      [];

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B192C),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () => _openMemberProfileModal(authorId, handle),
                          child: Text(
                            '$handle • ${post['country']}',
                            style: const TextStyle(
                                color: Color(0xFFFDE68A),
                                fontWeight: FontWeight.bold,
                                fontSize: 12),
                          ),
                        ),
                        PopupMenuButton<String>(
                          color: const Color(0xFF1E293B),
                          iconColor: Colors.white70,
                          onSelected: (val) {
                            if (val == 'hide') _hidePost(postId);
                            if (val == 'report') _openReportModal(post);
                            if (val == 'delete') _deletePost(postId);
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'hide',
                              child: Text('Hide Post',
                                  style: TextStyle(color: Colors.white)),
                            ),
                            const PopupMenuItem(
                              value: 'report',
                              child: Text('Report Post',
                                  style: TextStyle(color: Colors.white)),
                            ),
                            if (_canManagePost(post))
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete Post',
                                    style: TextStyle(color: Colors.redAccent)),
                              ),
                          ],
                        ),
                      ],
                    ),
                    Text(
                      '${post['category']} • ${post['time']}',
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      post['text'].toString(),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 13.5, height: 1.45),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              post['likes'] = (post['likes'] as int) + 1;
                            });
                          },
                          icon: const Icon(Icons.favorite,
                              color: Color(0xFF34D399), size: 16),
                          label: Text(
                            '${post['likes']}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () {
                            if (_userPoints < _commentPointCost) {
                              _showSnack(
                                  'Need $_commentPointCost points to comment.');
                              return;
                            }
                            setState(() {
                              _userPoints -= _commentPointCost;
                              post['commentsCount'] =
                                  (post['commentsCount'] as int) + 1;
                              comments.add({
                                'author': widget.currentUserName,
                                'text': 'MashaAllah, great reminder!',
                              });
                            });
                            _showSnack(
                                'Comment posted (-$_commentPointCost Pts).');
                          },
                          icon: const Icon(Icons.chat_bubble_outline,
                              color: Color(0xFFFDE68A), size: 16),
                          label: Text(
                            '${post['commentsCount']} (-${_commentPointCost}p)',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ] else if (_activeSection == 'people') ...[
            ...visiblePeople.map((person) {
              final id = person['id'].toString();
              final isFollowing = _followingIds.contains(id);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B192C),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _openMemberProfileModal(
                          id, person['username'].toString()),
                      child: CircleAvatar(
                        radius: 24,
                        backgroundImage:
                            NetworkImage(person['avatar'].toString()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${person['name']}, ${person['age']}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14),
                          ),
                          Text(
                            '${person['country']} • ${person['roleTitle']}',
                            style: const TextStyle(
                                color: Color(0xFFFDE68A), fontSize: 11.5),
                          ),
                          Text(
                            person['bio'].toString(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isFollowing
                            ? Colors.white12
                            : const Color(0xFF0E6B50),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _toggleFollow(id),
                      child: Text(
                        isFollowing ? 'Following' : 'Follow',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ] else ...[
            Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _matchTierFilter == 'all',
                  onSelected: (_) => setState(() => _matchTierFilter = 'all'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Mutual'),
                  selected: _matchTierFilter == 'mutual',
                  onSelected: (_) => setState(() => _matchTierFilter = 'mutual'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Partial'),
                  selected: _matchTierFilter == 'partial',
                  onSelected: (_) => setState(() => _matchTierFilter = 'partial'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...visiblePeople.map((person) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B192C),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${person['name']}, ${person['age']} • ${person['country']}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${person['religiosity']} • ${person['roleTitle']}',
                        style: const TextStyle(
                            color: Color(0xFFFDE68A), fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        person['bio'].toString(),
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

class _SectionTabBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SectionTabBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? const Color(0xFF0E6B50) : const Color(0xFF11223A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? const Color(0xFF34D399) : Colors.white12,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : Colors.white70,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}