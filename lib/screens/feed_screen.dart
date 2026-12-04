import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'live_stream_screen.dart';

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
    this.currentUserName = 'Ayax Member',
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
      'commentsList': [
        {'author': 'Amina Yusuf', 'text': 'Barakallahu feek for sharing this reminder!'}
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
          'Honesty in contracts and craftsmanship brings barakah to every business partnership. Greetings from Cairo to all Ayax HalalLink members!',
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
        ? 'ayax_${room['id']}'
        : 'ayax_live_${widget.currentUserId}';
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
      await http.delete(
        Uri.parse('${widget.apiBaseUrl}/api/posts/${Uri.encodeComponent(postId)}'),
        headers: {
          if (widget.authToken != null && widget.authToken!.isNotEmpty)
            'Authorization': 'Bearer ${widget.authToken}',
        },
      );
    } catch (_) {}

    _showSnack('Post deleted.');
  }

  void _openReportModal(Map<String, dynamic> post) {
    String selectedReason = 'Inappropriate or immodest content';
    final notesCtrl = TextEditingController();
    final reasons = [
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
                value: selectedReason,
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
        ? {
            'id': 'self_user',
            'name': widget.currentUserName,
            'username': _userHandle,
            'age': '',
            'country': widget.currentUserCountry,
            'city': '',
            'roleTitle': 'Ayax HalalLink Member',
            'followers': _totalFollowers,
            'avatar': _userAvatarUrl,
            'bio': 'Active Ayax HalalLink member.',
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
                                ? const Color(0xFF0E6B50).withOpacity(0.45)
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
                    if (pendingConfirmLang != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4AF37).withOpacity(0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFD4AF37)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Step 2 Check: Selected "$pendingConfirmLang". Change again or Confirm & Apply.',
                              style: const TextStyle(
                                  color: Color(0xFFFDE68A), fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () => setDialogState(
                                      () => pendingConfirmLang = null),
                                  child: const Text('Change Again',
                                      style: TextStyle(color: Colors.white70)),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0E6B50),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () async {
                                    final chosen =
                                        (pendingConfirmLang ?? draftLang).trim();
                                    Navigator.pop(ctx);
                                    setState(() => _activeLanguage = chosen);
                                    _showSnack('Language set to $chosen.');
                                    try {
                                      await http.put(
                                        Uri.parse(
                                            '${widget.apiBaseUrl}/api/profile/update'),
                                        headers: {
                                          'Content-Type': 'application/json',
                                          if (widget.authToken != null &&
                                              widget.authToken!.isNotEmpty)
                                            'Authorization':
                                                'Bearer ${widget.authToken}',
                                        },
                                        body: jsonEncode({'language': chosen}),
                                      );
                                    } catch (_) {}
                                  },
                                  child: const Text('Confirm & Apply'),
                                ),
                              ],
                            ),
                          ],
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
              if (pendingConfirmLang == null)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0E6B50),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final chosen = customCtrl.text.trim().isNotEmpty
                        ? customCtrl.text.trim()
                        : draftLang;
                    setDialogState(() {
                      draftLang = chosen;
                      pendingConfirmLang = chosen;
                    });
                  },
                  child: const Text('Select & Re-Confirm'),
                ),
            ],
          );
        },
      ),
    );
  }

  void _openPostModal({Map<String, dynamic>? existingPost}) {
    final isEditing = existingPost != null;
    final textCtrl = TextEditingController(
      text: isEditing ? (existingPost['text'] ?? '').toString() : '',
    );
    String postCategory = isEditing
        ? (existingPost['category'] ?? 'Community & Adab').toString()
        : 'Community & Adab';
    String postCountry = isEditing
        ? (existingPost['country'] ?? widget.currentUserCountry).toString()
        : (_selectedCountry == 'All Countries'
            ? widget.currentUserCountry
            : _selectedCountry);
    if (!_allCountries.contains(postCountry) || postCountry == 'All Countries') {
      postCountry = 'Nigeria';
    }

    File? localFile = (isEditing && existingPost['localFilePath'] != null)
        ? File(existingPost['localFilePath'].toString())
        : null;
    String? imageUrl = (isEditing && existingPost['imageUrl'] != null)
        ? existingPost['imageUrl'].toString()
        : null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> pickGalleryPhoto() async {
              try {
                final XFile? file = await _picker.pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 80,
                );
                if (file == null) return;
                final bytes = await file.readAsBytes();
                setModalState(() {
                  localFile = File(file.path);
                  imageUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
                });
              } catch (_) {
                _showSnack('Unable to pick photo from gallery.');
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                16,
                18,
                MediaQuery.of(ctx).viewInsets.bottom + 22,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEditing ? 'Edit Post' : 'Create New Post',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: postCountry,
                          dropdownColor: const Color(0xFF1E293B),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                          decoration: const InputDecoration(
                            labelText: 'Country Tag',
                            labelStyle:
                                TextStyle(color: Colors.white70, fontSize: 11),
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: _allCountries
                              .where((c) => c != 'All Countries')
                              .map((c) =>
                                  DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setModalState(() => postCountry = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: postCategory,
                          dropdownColor: const Color(0xFF1E293B),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                          decoration: const InputDecoration(
                            labelText: 'Topic',
                            labelStyle:
                                TextStyle(color: Colors.white70, fontSize: 11),
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                                value: 'Community & Adab',
                                child: Text('Community & Adab')),
                            DropdownMenuItem(
                                value: 'Islamic Reminder',
                                child: Text('Islamic Reminder')),
                            DropdownMenuItem(
                                value: 'Halal Business & Career',
                                child: Text('Halal Business')),
                            DropdownMenuItem(
                                value: 'Marriage & Family',
                                child: Text('Marriage & Family')),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setModalState(() => postCategory = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: textCtrl,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'Write something helpful and respectful...',
                      hintStyle: TextStyle(color: Colors.white54),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (localFile != null ||
                      (imageUrl != null && imageUrl!.isNotEmpty)) ...[
                    const SizedBox(height: 8),
                    Stack(
                      alignment: Alignment.topRight,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image(
                            image: _imageProviderFromString(imageUrl ?? '',
                                localPath: localFile?.path),
                            height: 130,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        IconButton(
                          icon: const CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.black87,
                            child: Icon(Icons.close,
                                size: 15, color: Colors.white),
                          ),
                          onPressed: () => setModalState(() {
                            localFile = null;
                            imageUrl = null;
                          }),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFDE68A)),
                    icon: const Icon(Icons.photo, size: 16),
                    label: const Text('Add Photo from Device',
                        style: TextStyle(fontSize: 11)),
                    onPressed: pickGalleryPhoto,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0E6B50),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        final text = textCtrl.text.trim();
                        if (text.isEmpty &&
                            localFile == null &&
                            (imageUrl == null || imageUrl!.isEmpty)) {
                          return;
                        }

                        if (isEditing) {
                          setState(() {
                            existingPost['text'] = text;
                            existingPost['category'] = postCategory;
                            existingPost['country'] = postCountry;
                            existingPost['imageUrl'] = imageUrl;
                            existingPost['localFilePath'] = localFile?.path;
                            existingPost['edited'] = true;
                          });
                          Navigator.of(ctx).pop();
                          try {
                            await http.put(
                              Uri.parse(
                                  '${widget.apiBaseUrl}/api/posts/${Uri.encodeComponent(existingPost['id'].toString())}'),
                              headers: {
                                'Content-Type': 'application/json',
                                if (widget.authToken != null &&
                                    widget.authToken!.isNotEmpty)
                                  'Authorization':
                                      'Bearer ${widget.authToken}',
                              },
                              body: jsonEncode(existingPost),
                            );
                          } catch (_) {}
                          return;
                        }

                        final newPost = {
                          'id': 'p-${DateTime.now().millisecondsSinceEpoch}',
                          'authorId': 'self_user',
                          'authorHandle': _userHandle,
                          'country': postCountry,
                          'category': postCategory,
                          'time': 'Just now',
                          'text': text,
                          'imageUrl': imageUrl,
                          'localFilePath': localFile?.path,
                          'likes': 0,
                          'commentsCount': 0,
                          'commentsList': >[],
                          'edited': false,
                        };

                        setState(() {
                          _posts.insert(0, newPost);
                          _activeSection = 'feed';
                        });
                        Navigator.of(ctx).pop();

                        try {
                          await http.post(
                            Uri.parse('${widget.apiBaseUrl}/api/posts'),
                            headers: {
                              'Content-Type': 'application/json',
                              if (widget.authToken != null &&
                                  widget.authToken!.isNotEmpty)
                                'Authorization':
                                    'Bearer ${widget.authToken}',
                            },
                            body: jsonEncode(newPost),
                          );
                        } catch (_) {}
                      },
                      child: Text(
                        isEditing ? 'Save Changes' : 'Publish Post',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openCommentsSheet(Map<String, dynamic> post) {
    final ctrl = TextEditingController();
    final List> list = List>.from(
      (post['commentsList'] as List? ?? const [])
          .map((e) => Map<String, String>.from(e as Map)),
    );
    String feedbackText = '';
    bool feedbackIsError = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                16,
                18,
                MediaQuery.of(ctx).viewInsets.bottom + 18,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Comments (${list.length})',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Bal: ${_formatPts(_userPoints)} pts (-$_commentPointCost pts)',
                        style: const TextStyle(
                            color: Color(0xFFFDE68A),
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white24),
                  SizedBox(
                    height: 180,
                    child: list.isEmpty
                        ? const Center(
                            child: Text('No comments yet.',
                                style: TextStyle(color: Colors.white54)),
                          )
                        : ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (_, idx) {
                              final item = list[idx];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white10,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['author'] ?? 'Member',
                                      style: const TextStyle(
                                        color: Color(0xFFFDE68A),
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      item['text'] ?? '',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 13),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  if (feedbackText.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      feedbackText,
                      style: TextStyle(
                        color: feedbackIsError
                            ? const Color(0xFFFECACA)
                            : const Color(0xFFA7F3D0),
                        fontSize: 11,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                          decoration: InputDecoration(
                            hintText:
                                'Write a respectful comment (-$_commentPointCost pts)...',
                            hintStyle: const TextStyle(color: Colors.white54),
                            filled: true,
                            fillColor: Colors.white10,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0E6B50),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          final txt = ctrl.text.trim();
                          if (txt.isEmpty) return;

                          if (_userPoints < _commentPointCost) {
                            setModalState(() {
                              feedbackIsError = true;
                              feedbackText =
                                  'Insufficient points! Need $_commentPointCost pts, balance: ${_formatPts(_userPoints)} pts.';
                            });
                            return;
                          }

                          final nextPts = _userPoints - _commentPointCost;
                          final added = {
                            'author':
                                '${widget.currentUserName} ($_userHandle)',
                            'text': txt,
                          };
                          setModalState(() {
                            list.add(added);
                            feedbackIsError = false;
                            feedbackText =
                                '-$_commentPointCost pts deducted. Balance: ${_formatPts(nextPts)} pts.';
                          });
                          setState(() {
                            _userPoints = nextPts;
                            post['commentsList'] = list;
                            post['commentsCount'] = list.length;
                          });
                          ctrl.clear();
                        },
                        child: const Text('Send (-5)',
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold)),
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

  Map<String, dynamic> _resolveAuthor(Map<String, dynamic> post) {
    if (_canManagePost(post)) {
      return {
        'id': 'self_user',
        'name': widget.currentUserName,
        'username': _userHandle,
        'roleTitle': 'Ayax HalalLink Member',
        'followers': _totalFollowers,
        'avatarProvider': _currentUserAvatarProvider(),
      };
    }
    final authorId = post['authorId'].toString();
    final found = _communityUsers.firstWhere(
      (u) => u['id'] == authorId,
      orElse: () => _communityUsers.first,
    );
    return {
      ...found,
      'avatarProvider': NetworkImage(found['avatar'].toString()),
    };
  }

  Map<String, dynamic> _evaluateMatch(Map<String, dynamic> candidate) {
    int score = 0;
    final reasons = <String>[];

    final uGender = _sessionGender;
    final cGender = (candidate['gender'] ?? '').toString().toLowerCase();
    final genderOpposite = uGender.isEmpty ||
        cGender.isEmpty ||
        (uGender == 'male' && cGender == 'female') ||
        (uGender == 'female' && cGender == 'male');

    if (genderOpposite) {
      score += 30;
      reasons.add('Compatible gender preference');
    }

    final cAge = (candidate['age'] as int?) ?? 25;
    if (cAge >= 18 && cAge <= 45) {
      score += 25;
      reasons.add('Age $cAge fits 18–45 range');
    }

    final cCountry = (candidate['country'] ?? '').toString();
    if (_selectedCountry != 'All Countries' &&
        cCountry.toLowerCase() == _selectedCountry.toLowerCase()) {
      score += 20;
      reasons.add('Matches selected country ($cCountry)');
    } else if (cCountry.toLowerCase() ==
        widget.currentUserCountry.toLowerCase()) {
      score += 15;
      reasons.add('Same country ($cCountry)');
    }

    score += 15;
    reasons.add('Aligned religiosity level');

    final finalScore = score.clamp(35, 99);
    final isMutualMatch = genderOpposite && finalScore >= 70;
    return {
      'score': finalScore,
      'isMutualMatch': isMutualMatch,
      'reasons': reasons,
    };
  }

  @override
  Widget build(BuildContext context) {
    final filteredPosts = _posts.where((p) {
      if (_hiddenPostIds.contains(p['id'])) return false;
      final countryOk = _selectedCountry == 'All Countries' ||
          (p['country'] ?? 'Nigeria')
                  .toString()
                  .toLowerCase() ==
              _selectedCountry.toLowerCase();
      if (!countryOk) return false;
      if (_canManagePost(p)) return true;

      final authorObj = _communityUsers.firstWhere(
        (u) => u['id'] == p['authorId'],
        orElse: () => <String, dynamic>{},
      );
      return _isAllowedByGenderRule(authorObj['gender']?.toString());
    }).toList();

    final query = _searchController.text.trim().toLowerCase();
    final filteredUsers = _communityUsers.where((u) {
      if (!_isAllowedByGenderRule(u['gender']?.toString())) return false;
      final countryMatch = _selectedCountry == 'All Countries' ||
          u['country'].toString().toLowerCase() ==
              _selectedCountry.toLowerCase();
      final searchMatch = query.isEmpty ||
          u['name'].toString().toLowerCase().contains(query) ||
          u['username'].toString().toLowerCase().contains(query) ||
          u['country'].toString().toLowerCase().contains(query) ||
          u['city'].toString().toLowerCase().contains(query);
      return countryMatch && searchMatch;
    }).toList();

    final evaluatedMatches = _communityUsers
        .where((u) => _isAllowedByGenderRule(u['gender']?.toString()))
        .map((person) => {
              'person': person,
              'eval': _evaluateMatch(person),
            })
        .toList()
      ..sort((a, b) => ((b['eval'] as Map)['score'] as int)
          .compareTo(((a['eval'] as Map)['score'] as int)));

    final mutualItems = evaluatedMatches
        .where((m) => (m['eval'] as Map)['isMutualMatch'] == true)
        .toList();
    final partialItems = evaluatedMatches
        .where((m) => (m['eval'] as Map)['isMutualMatch'] != true)
        .toList();

    final genderRooms = _liveRooms
        .where((r) => _isAllowedByGenderRule(r['gender']?.toString()))
        .toList();
    final countryRooms = _selectedCountry == 'All Countries'
        ? genderRooms
        : genderRooms
            .where((r) =>
                r['country'].toString().toLowerCase() ==
                _selectedCountry.toLowerCase())
            .toList();
    final roomsToRender =
        countryRooms.isNotEmpty ? countryRooms : genderRooms;

    return Scaffold(
      backgroundColor: const Color(0xFF070C10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
        title: const Row(
          children: [
            Text('Ayax ',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            Text(
              'HalalLink',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: Color(0xFFFDE68A)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _openLanguageModal,
            child: Text(
              _activeLanguage,
              style: const TextStyle(
                  color: Color(0xFFFDE68A),
                  fontSize: 12,
                  fontWeight: FontWeight.bold),
            ),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            icon: const Icon(Icons.videocam, size: 16),
            label: const Text('Go Live',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            onPressed: () => _goToLive(isHost: true),
          ),
          const SizedBox(width: 6),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFFD4AF37),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            onPressed: () => _openPostModal(),
            child: const Text('+ Post',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: Drawer(
        backgroundColor: const Color(0xFF111827),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              ListTile(
                leading: GestureDetector(
                  onTap: _changeProfileAvatar,
                  child:
                      CircleAvatar(backgroundImage: _currentUserAvatarProvider()),
                ),
                title: Text(
                  widget.currentUserName,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '$_userHandle • $_totalFollowers Followers • $_totalFollowing Following',
                  style:
                      const TextStyle(color: Color(0xFFFDE68A), fontSize: 11),
                ),
              ),
              const Divider(color: Colors.white24),
              ListTile(
                leading: const Icon(Icons.newspaper, color: Colors.white70),
                title: const Text('Global HalalFeed',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  setState(() => _activeSection = 'feed');
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.public, color: Colors.white70),
                title: const Text('People & Countries',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  setState(() => _activeSection = 'people');
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.favorite, color: Colors.white70),
                title: const Text('Smart Matching',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  setState(() => _activeSection = 'matching');
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.language, color: Color(0xFFFDE68A)),
                title: Text('Language ($_activeLanguage)',
                    style: const TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _openLanguageModal();
                },
              ),
              ListTile(
                leading: const Icon(Icons.live_tv, color: Colors.redAccent),
                title: const Text('Start / Join Live Room',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _goToLive(isHost: true);
                },
              ),
            ],
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;

          final mainColumn = ListView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 84),
            children: [
              // Section switcher
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Feed',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                      selected: _activeSection == 'feed',
                      selectedColor: const Color(0xFF0E6B50),
                      onSelected: (_) =>
                          setState(() => _activeSection = 'feed'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('People & Countries',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                      selected: _activeSection == 'people',
                      selectedColor: const Color(0xFF0E6B50),
                      onSelected: (_) =>
                          setState(() => _activeSection = 'people'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Matching (${mutualItems.length})',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                      selected: _activeSection == 'matching',
                      selectedColor: const Color(0xFF0E6B50),
                      onSelected: (_) =>
                          setState(() => _activeSection = 'matching'),
                    ),
                    const SizedBox(width: 8),
                    ActionChip(
                      backgroundColor: Colors.redAccent,
                      label: const Text('Go Live',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold)),
                      onPressed: () => _goToLive(isHost: true),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Gender privacy banner
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E6B50).withOpacity(0.22),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: const Color(0xFFD4AF37).withOpacity(0.45)),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      _sessionGender == 'male'
                          ? 'Male View: Showing sisters only.'
                          : _sessionGender == 'female'
                              ? 'Female View: Showing brothers only.'
                              : 'Gender Rule: Opposite-gender visibility supported.',
                      style: const TextStyle(
                          color: Color(0xFFFDE68A),
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            minimumSize: Size.zero,
                            foregroundColor: _sessionGender == 'male'
                                ? const Color(0xFFFDE68A)
                                : Colors.white70,
                          ),
                          onPressed: () => _setSessionGender('male'),
                          child: const Text('Male View',
                              style: TextStyle(fontSize: 11)),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            minimumSize: Size.zero,
                            foregroundColor: _sessionGender == 'female'
                                ? const Color(0xFFFDE68A)
                                : Colors.white70,
                          ),
                          onPressed: () => _setSessionGender('female'),
                          child: const Text('Female View',
                              style: TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Country filter bar
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF111827),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Country:',
                          style: TextStyle(
                              color: Color(0xFFFDE68A),
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedCountry,
                              isExpanded: true,
                              dropdownColor: const Color(0xFF1E293B),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                              items: _allCountries
                                  .map((c) => DropdownMenuItem(
                                      value: c, child: Text(c)))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) _selectCountry(val);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _quickChips.map((chip) {
                          final norm = _normalizeCountry(chip);
                          final active = _selectedCountry == norm;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(chip,
                                  style: const TextStyle(fontSize: 11)),
                              selected: active,
                              selectedColor: const Color(0xFFD4AF37),
                              onSelected: (_) => _selectCountry(chip),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Live rooms strip
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF111827),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'LIVE NOW ON AYAX HALALLINK',
                          style: TextStyle(
                              color: Colors.redAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w800),
                        ),
                        TextButton(
                          onPressed: () => _goToLive(isHost: true),
                          child: const Text(
                            'Start Your Live',
                            style: TextStyle(
                                color: Color(0xFFFDE68A),
                                fontSize: 11,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(
                      height: 92,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: roomsToRender.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final room = roomsToRender[idx];
                          return InkWell(
                            onTap: () => _goToLive(isHost: false, room: room),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 225,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white10,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 13,
                                        backgroundImage: NetworkImage(
                                            room['avatar'].toString()),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          room['hostName'].toString(),
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const Text(
                                        'LIVE',
                                        style: TextStyle(
                                          color: Colors.redAccent,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    room['title'].toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 11),
                                  ),
                                  Text(
                                    '${room['viewers']} watching • ${room['country']}',
                                    style: const TextStyle(
                                        color: Color(0xFFFDE68A), fontSize: 10),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              if (_hiddenPostIds.isNotEmpty && _activeSection == 'feed')
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFFD4AF37).withOpacity(0.45)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${_hiddenPostIds.length} post(s) hidden by you',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                      TextButton(
                        onPressed: _unhideAllPosts,
                        child: const Text('Unhide All Posts',
                            style: TextStyle(
                                color: Color(0xFFFDE68A), fontSize: 12)),
                      ),
                    ],
                  ),
                ),

              if (_activeSection == 'feed') ...[
                ...filteredPosts.map((post) {
                  final author = _resolveAuthor(post);
                  final authorId = author['id'].toString();
                  final authorHandle = author['username'].toString();
                  final isSelf = _canManagePost(post);
                  final isFollowed = !isSelf && _followingIds.contains(authorId);
                  final commentsCount =
                      (post['commentsCount'] as int?) ?? 0;
                  final localFilePath = post['localFilePath'] as String?;
                  final mediaUrl = (post['imageUrl'] ?? '').toString();
                  final isEdited = post['edited'] == true;

                  return Card(
                    color: const Color(0xFF111827),
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Colors.white12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => _openMemberProfileModal(
                                    authorId, authorHandle),
                                child: CircleAvatar(
                                  backgroundImage:
                                      author['avatarProvider'] as ImageProvider,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _openMemberProfileModal(
                                      authorId, authorHandle),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${author['name']}${isEdited ? ' (Edited)' : ''}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        '$authorHandle • ${post['country']} • ${post['time']}',
                                        style: const TextStyle(
                                            color: Colors.white54,
                                            fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (!isSelf)
                                TextButton(
                                  style: TextButton.styleFrom(
                                    backgroundColor: isFollowed
                                        ? const Color(0xFF0E6B50)
                                        : const Color(0xFFD4AF37),
                                    foregroundColor:
                                        isFollowed ? Colors.white : Colors.black,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    minimumSize: Size.zero,
                                  ),
                                  onPressed: () => _toggleFollow(authorId),
                                  child: Text(
                                    isFollowed ? 'Following' : '+ Follow',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_horiz,
                                    color: Colors.white70),
                                color: const Color(0xFF1E293B),
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _openPostModal(existingPost: post);
                                  } else if (action == 'delete') {
                                    _deletePost(post['id'].toString());
                                  } else if (action == 'hide') {
                                    _hidePost(post['id'].toString());
                                  } else if (action == 'report') {
                                    _openReportModal(post);
                                  }
                                },
                                itemBuilder: (_) => [
                                  if (isSelf) ...[
                                    const PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit Post',
                                            style: TextStyle(
                                                color: Colors.white))),
                                    const PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete Post',
                                            style: TextStyle(
                                                color: Colors.redAccent))),
                                  ],
                                  const PopupMenuItem(
                                      value: 'hide',
                                      child: Text('Hide Post',
                                          style:
                                              TextStyle(color: Colors.white))),
                                  if (!isSelf)
                                    const PopupMenuItem(
                                        value: 'report',
                                        child: Text('Report Post',
                                            style: TextStyle(
                                                color: Colors.amber))),
                                ],
                              ),
                            ],
                          ),
                          if (post['text'].toString().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              post['text'].toString(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  height: 1.4),
                            ),
                          ],
                          if ((localFilePath != null &&
                                  localFilePath.isNotEmpty) ||
                              mediaUrl.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            GestureDetector(
                              onTap: () => _openMemberProfileModal(
                                  authorId, authorHandle),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image(
                                  image: _imageProviderFromString(mediaUrl,
                                      localPath: localFilePath),
                                  width: double.infinity,
                                  height: 220,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ],
                          const Divider(color: Colors.white12, height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              TextButton.icon(
                                icon: const Icon(Icons.favorite_border,
                                    color: Colors.white70, size: 18),
                                label: Text(
                                  '${post['likes']} Likes',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 12),
                                ),
                                onPressed: () {
                                  setState(() {
                                    post['likes'] =
                                        (post['likes'] as int) + 1;
                                  });
                                },
                              ),
                              TextButton.icon(
                                icon: const Icon(Icons.chat_bubble_outline,
                                    color: Colors.white70, size: 18),
                                label: Text(
                                  '$commentsCount Comments',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 12),
                                ),
                                onPressed: () => _openCommentsSheet(post),
                              ),
                              TextButton.icon(
                                icon: const Icon(Icons.favorite,
                                    color: Color(0xFFD4AF37), size: 18),
                                label: const Text(
                                  'Match',
                                  style: TextStyle(
                                      color: Color(0xFFFDE68A), fontSize: 12),
                                ),
                                onPressed: () =>
                                    setState(() => _activeSection = 'matching'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ] else if (_activeSection == 'people') ...[
                TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Search by name, @username, or country...',
                    hintStyle: const TextStyle(color: Colors.white54),
                    prefixIcon:
                        const Icon(Icons.search, color: Colors.white54),
                    filled: true,
                    fillColor: const Color(0xFF111827),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Colors.white12),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                ...filteredUsers.map((person) {
                  final id = person['id'].toString();
                  final isFollowed = _followingIds.contains(id);
                  return Card(
                    color: const Color(0xFF111827),
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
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
                          const SizedBox(width: 10),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _openMemberProfileModal(
                                  id, person['username'].toString()),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${person['name']} (${person['username']})',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    '${person['country']} • ${person['city']}',
                                    style: const TextStyle(
                                        color: Color(0xFFFDE68A), fontSize: 11),
                                  ),
                                  Text(
                                    '${person['followers']} Followers',
                                    style: const TextStyle(
                                        color: Colors.white54, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isFollowed
                                  ? const Color(0xFF0E6B50)
                                  : const Color(0xFFD4AF37),
                              foregroundColor:
                                  isFollowed ? Colors.white : Colors.black,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              minimumSize: Size.zero,
                            ),
                            onPressed: () => _toggleFollow(id),
                            child: Text(
                              isFollowed ? 'Following' : '+ Follow',
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ] else ...[
                // Smart Matching tier filter
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('All', style: TextStyle(fontSize: 11)),
                      selected: _matchTierFilter == 'all',
                      selectedColor: const Color(0xFF0E6B50),
                      onSelected: (_) =>
                          setState(() => _matchTierFilter = 'all'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('Mutual Match',
                          style: TextStyle(fontSize: 11)),
                      selected: _matchTierFilter == 'mutual',
                      selectedColor: const Color(0xFF0E6B50),
                      onSelected: (_) =>
                          setState(() => _matchTierFilter = 'mutual'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('Partial Match',
                          style: TextStyle(fontSize: 11)),
                      selected: _matchTierFilter == 'partial',
                      selectedColor: const Color(0xFF0E6B50),
                      onSelected: (_) =>
                          setState(() => _matchTierFilter = 'partial'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_matchTierFilter == 'all' ||
                    _matchTierFilter == 'mutual') ...[
                  const Text(
                    'Mutual & Strong Matches (Chat Ready)',
                    style: TextStyle(
                        color: Color(0xFFFDE68A),
                        fontSize: 14,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...mutualItems.map((entry) => _buildMatchCard(
                      entry['person'] as Map<String, dynamic>,
                      entry['eval'] as Map<String, dynamic>)),
                ],
                if (_matchTierFilter == 'all' ||
                    _matchTierFilter == 'partial') ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Partial Matches',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...partialItems.map((entry) => _buildMatchCard(
                      entry['person'] as Map<String, dynamic>,
                      entry['eval'] as Map<String, dynamic>)),
                ],
              ],
            ],
          );

          if (!isWide) return mainColumn;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 290,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Card(
                    color: const Color(0xFF111827),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: _changeProfileAvatar,
                            child: Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                CircleAvatar(
                                  radius: 34,
                                  backgroundImage:
                                      _currentUserAvatarProvider(),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFD4AF37),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.camera_alt,
                                      size: 13, color: Colors.black),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            widget.currentUserName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '$_userHandle • ${widget.currentUserCountry}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                          Text(
                            'Language: $_activeLanguage',
                            style: const TextStyle(
                                color: Color(0xFFFDE68A), fontSize: 11),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(
                                children: [
                                  Text('$_totalFollowers',
                                      style: const TextStyle(
                                          color: Color(0xFFFDE68A),
                                          fontWeight: FontWeight.bold)),
                                  const Text('Followers',
                                      style: TextStyle(
                                          color: Colors.white54, fontSize: 11)),
                                ],
                              ),
                              Column(
                                children: [
                                  Text('$_totalFollowing',
                                      style: const TextStyle(
                                          color: Color(0xFFFDE68A),
                                          fontWeight: FontWeight.bold)),
                                  const Text('Following',
                                      style: TextStyle(
                                          color: Colors.white54, fontSize: 11)),
                                ],
                              ),
                              Column(
                                children: [
                                  Text(_formatPts(_userPoints),
                                      style: const TextStyle(
                                          color: Color(0xFFFDE68A),
                                          fontWeight: FontWeight.bold)),
                                  const Text('Points',
                                      style: TextStyle(
                                          color: Colors.white54, fontSize: 11)),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _goToLive(isHost: true),
                              child: const Text('Go Live Now',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: mainColumn),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_box),
        label: const Text('New Post',
            style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () => _openPostModal(),
      ),
    );
  }

  Widget _buildMatchCard(
      Map<String, dynamic> person, Map<String, dynamic> evalResult) {
    final id = person['id'].toString();
    final isFollowed = _followingIds.contains(id);
    final score = (evalResult['score'] as int?) ?? 70;
    final canChat = evalResult['isMutualMatch'] == true;
    final reasons = List<String>.from(evalResult['reasons'] ?? const []);

    return Card(
      color: const Color(0xFF111827),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: canChat
              ? const Color(0xFFD4AF37).withOpacity(0.65)
              : Colors.white12,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () =>
                      _openMemberProfileModal(id, person['username'].toString()),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundImage: NetworkImage(person['avatar'].toString()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _openMemberProfileModal(
                        id, person['username'].toString()),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${person['name']}, ${person['age']}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${person['username']} • ${person['country']}',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: canChat ? const Color(0xFF0E6B50) : Colors.white12,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    canChat ? 'Mutual • $score%' : 'Partial • $score%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              person['bio'].toString(),
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            if (reasons.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                reasons.join(' • '),
                style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 11),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton(
                  onPressed: () => _toggleFollow(id),
                  child: Text(
                    isFollowed ? 'Following' : '+ Follow',
                    style: const TextStyle(
                        color: Color(0xFFFDE68A), fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          canChat ? const Color(0xFF0E6B50) : Colors.white12,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      _showSnack(
                        canChat
                            ? 'Mutual match unlocked with ${person['name']} ($score% Match)'
                            : 'Partial match ($score%) with ${person['name']}',
                      );
                    },
                    child: Text(
                      canChat
                          ? 'Match & Chat ($score%)'
                          : 'Partial Fit ($score%)',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}