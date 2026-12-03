import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'live_stream_screen.dart';

class FeedScreen extends StatefulWidget {
  final String currentUserId;
  final String currentUserName;
  final String currentUserGender;
  final String currentUserCountry;
  final String? currentUserAvatar;

  const FeedScreen({
    super.key,
    this.currentUserId = 'member',
    this.currentUserName = 'Ayax Member',
    this.currentUserGender = '',
    this.currentUserCountry = 'Nigeria',
    this.currentUserAvatar,
  });

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  static const String _defaultAvatarUrl =
      'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=200&q=80';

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

  final TextEditingController _postController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _activeSection = 'feed'; // 'feed' | 'people' | 'matching'
  String _selectedCountry = 'All Countries';
  int _userPoints = 150000;
  int _baseFollowers = 128;
  int _baseFollowing = 42;
  final Set<String> _followingIds = {'u-1'};

  File? _pickedAvatarFile;
  late String _userAvatarUrl;

  File? _pickedImageFile;
  String? _presetMediaUrl;

  final List> _samplePhotoPresets = [
    {
      'label': 'Seminar',
      'url':
          'https://images.unsplash.com/photo-1543269865-cbf427effbad?auto=format&fit=crop&w=800&q=80',
    },
    {
      'label': 'Community',
      'url':
          'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=800&q=80',
    },
  ];

  final List> _communityUsers = [
    {
      'id': 'u-1',
      'name': 'Ibrahim Al-Amin',
      'username': '@ibrahim_amin',
      'gender': 'male',
      'age': 28,
      'country': 'Nigeria',
      'city': 'Kano & Abuja',
      'roleTitle': 'Community Mentor & Tech Lead',
      'followers': 1420,
      'following': 215,
      'avatar':
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
      'bio': 'Sharing reminders on family ethics, halal enterprise, and youth mentorship.',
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
      'roleTitle': 'Clinical Pharmacist',
      'followers': 980,
      'following': 164,
      'avatar':
          'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=200&q=80',
      'bio':
          'Pharmacist & educator passionate about modest living, Qur\'anic study, and marriage readiness.',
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
      'roleTitle': 'Medical Researcher',
      'followers': 1540,
      'following': 275,
      'avatar':
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=200&q=80',
      'bio': 'Researcher in London valuing knowledge, humility, and sincere companionship.',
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
      'postId': 'p-1',
      'authorId': 'u-1',
      'country': 'Nigeria',
      'category': 'Marriage & Family',
      'timeAgo': '2h ago',
      'content':
          'Alhamdulillah, attended the weekend seminar on marriage and family ethics. Mutual respect, Taqwa, and clear communication build lasting homes.',
      'mediaUrl':
          'https://images.unsplash.com/photo-1543269865-cbf427effbad?auto=format&fit=crop&w=800&q=80',
      'localFilePath': null,
      'likes': 24,
      'isLiked': false,
      'comments': >[
        {
          'author': 'Amina Yusuf',
          'text': 'Barakallahu feek for sharing this reminder!',
        },
      ],
    },
    {
      'postId': 'p-2',
      'authorId': 'u-3',
      'country': 'Egypt',
      'category': 'Halal Business & Career',
      'timeAgo': '4h ago',
      'content':
          'Honesty in contracts and craftsmanship brings barakah to every business partnership. Greetings from Cairo to all Ayax HalalLink members!',
      'mediaUrl': null,
      'localFilePath': null,
      'likes': 41,
      'isLiked': true,
      'comments': >[],
    },
    {
      'postId': 'p-3',
      'authorId': 'u-4',
      'country': 'Türkiye',
      'category': 'Islamic Reminder',
      'timeAgo': '6h ago',
      'content':
          'Kindness in everyday speech is an act of charity. May Allah bless our families and grant sincere, righteous companionships.',
      'mediaUrl': null,
      'localFilePath': null,
      'likes': 63,
      'isLiked': false,
      'comments': >[],
    },
    {
      'postId': 'p-4',
      'authorId': 'u-5',
      'country': 'Saudi Arabia',
      'category': 'Community & Adab',
      'timeAgo': '9h ago',
      'content':
          'Clarity of intention from day one saves time and honors everyone involved in halal matchmaking.',
      'mediaUrl': null,
      'localFilePath': null,
      'likes': 52,
      'isLiked': false,
      'comments': >[],
    },
  ];

  final List> _liveRooms = [
    {
      'id': 'live-1',
      'hostName': 'Ibrahim Al-Amin',
      'handle': '@ibrahim_amin',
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
    _userAvatarUrl =
        (widget.currentUserAvatar != null && widget.currentUserAvatar!.trim().isNotEmpty)
            ? widget.currentUserAvatar!.trim()
            : _defaultAvatarUrl;
  }

  @override
  void dispose() {
    _postController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String get _userHandle {
    final clean = widget.currentUserId.replaceAll('@', '').trim();
    return clean.isEmpty ? '@member' : '@$clean';
  }

  int get _totalFollowers => _baseFollowers;
  int get _totalFollowing => _baseFollowing + _followingIds.length;

  ImageProvider _currentUserAvatarProvider() {
    if (_pickedAvatarFile != null) {
      return FileImage(_pickedAvatarFile!);
    }
    if (_userAvatarUrl.startsWith('/') || _userAvatarUrl.contains(':\\')) {
      return FileImage(File(_userAvatarUrl));
    }
    return NetworkImage(_userAvatarUrl);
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile photo updated across your feed!')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open gallery. Please check permissions.')),
      );
    }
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
        person['followers'] = ((person['followers'] as int) - 1).clamp(0, 999999);
      } else {
        _followingIds.add(userId);
        person['followers'] = (person['followers'] as int) + 1;
      }
    });
  }

  void _goToLive({bool isHost = true, Map<String, dynamic>? room}) {
    final roomId = room != null ? 'ayax_${room['id']}' : 'ayax_live_${widget.currentUserId}';
    final displayName = room != null ? (room['hostName'] as String) : widget.currentUserName;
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

  Future<void> _pickImage(StateSetter setModalState) async {
    try {
      final XFile? file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (file != null) {
        setModalState(() {
          _pickedImageFile = File(file.path);
          _presetMediaUrl = null;
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please allow photo permission or pick a preset image.')),
      );
    }
  }

  void _openCreatePostModal() {
    String postCountry =
        _selectedCountry == 'All Countries' ? widget.currentUserCountry : _selectedCountry;
    if (!_allCountries.contains(postCountry) || postCountry == 'All Countries') {
      postCountry = 'Nigeria';
    }
    String postCategory = 'Community & Adab';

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
                MediaQuery.of(ctx).viewInsets.bottom + 22,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Create New Post',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: postCountry,
                          dropdownColor: const Color(0xFF1E293B),
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                          decoration: const InputDecoration(
                            labelText: 'Country Tag',
                            labelStyle: TextStyle(color: Colors.white70, fontSize: 11),
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: _allCountries
                              .where((c) => c != 'All Countries')
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => postCountry = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: postCategory,
                          dropdownColor: const Color(0xFF1E293B),
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                          decoration: const InputDecoration(
                            labelText: 'Topic',
                            labelStyle: TextStyle(color: Colors.white70, fontSize: 11),
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Community & Adab', child: Text('Community & Adab')),
                            DropdownMenuItem(value: 'Islamic Reminder', child: Text('Islamic Reminder')),
                            DropdownMenuItem(value: 'Halal Business & Career', child: Text('Halal Business')),
                            DropdownMenuItem(value: 'Marriage & Family', child: Text('Marriage & Family')),
                          ],
                          onChanged: (v) {
                            if (v != null) setModalState(() => postCategory = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _postController,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'Write something helpful and respectful...',
                      hintStyle: TextStyle(color: Colors.white54),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (_pickedImageFile != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        _pickedImageFile!,
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ] else if (_presetMediaUrl != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        _presetMediaUrl!,
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFFDE68A)),
                        icon: const Icon(Icons.photo, size: 16),
                        label: const Text('Gallery Photo', style: TextStyle(fontSize: 11)),
                        onPressed: () => _pickImage(setModalState),
                      ),
                      for (final p in _samplePhotoPresets)
                        ChoiceChip(
                          label: Text(p['label'] as String, style: const TextStyle(fontSize: 11)),
                          selected: _presetMediaUrl == p['url'],
                          onSelected: (_) {
                            setModalState(() {
                              _presetMediaUrl = p['url'] as String;
                              _pickedImageFile = null;
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0E6B50),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        final text = _postController.text.trim();
                        if (text.isEmpty && _pickedImageFile == null && _presetMediaUrl == null) {
                          return;
                        }
                        setState(() {
                          _posts.insert(0, {
                            'postId': 'p-${DateTime.now().millisecondsSinceEpoch}',
                            'authorId': 'self_user',
                            'country': postCountry,
                            'category': postCategory,
                            'timeAgo': 'Just now',
                            'content': text.isEmpty ? 'Shared a community post.' : text,
                            'mediaUrl': _presetMediaUrl,
                            'localFilePath': _pickedImageFile?.path,
                            'likes': 0,
                            'isLiked': false,
                            'comments': >[],
                          });
                        });
                        _postController.clear();
                        _pickedImageFile = null;
                        _presetMediaUrl = null;
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Publish Post', style: TextStyle(fontWeight: FontWeight.bold)),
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
    final List> list =
        List>.from(post['comments'] ?? >[]);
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
                  Text(
                    'Comments (${list.length})',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Divider(color: Colors.white24),
                  SizedBox(
                    height: 180,
                    child: list.isEmpty
                        ? const Center(
                            child: Text('No comments yet.', style: TextStyle(color: Colors.white54)),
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
                                      style: const TextStyle(color: Colors.white, fontSize: 13),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                          decoration: InputDecoration(
                            hintText: 'Write a respectful comment...',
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
                      IconButton(
                        style: IconButton.styleFrom(backgroundColor: const Color(0xFF0E6B50)),
                        icon: const Icon(Icons.send, color: Colors.white, size: 16),
                        onPressed: () {
                          final txt = ctrl.text.trim();
                          if (txt.isEmpty) return;
                          final added = {'author': widget.currentUserName, 'text': txt};
                          setModalState(() => list.add(added));
                          setState(() => post['comments'] = list);
                          ctrl.clear();
                        },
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

  Map<String, dynamic> _resolveAuthor(String authorId) {
    if (authorId == 'self_user') {
      return {
        'id': 'self_user',
        'name': widget.currentUserName,
        'username': _userHandle,
        'roleTitle': 'Ayax HalalLink Member',
        'followers': _totalFollowers,
        'avatarProvider': _currentUserAvatarProvider(),
      };
    }
    final found = _communityUsers.firstWhere(
      (u) => u['id'] == authorId,
      orElse: () => _communityUsers.first,
    );
    return {
      ...found,
      'avatarProvider': NetworkImage(found['avatar'] as String),
    };
  }

  @override
  Widget build(BuildContext context) {
    final filteredPosts = _selectedCountry == 'All Countries'
        ? _posts
        : _posts
            .where((p) => (p['country'] as String).toLowerCase() == _selectedCountry.toLowerCase())
            .toList();

    final query = _searchController.text.trim().toLowerCase();
    final filteredUsers = _communityUsers.where((u) {
      final countryMatch = _selectedCountry == 'All Countries' ||
          (u['country'] as String).toLowerCase() == _selectedCountry.toLowerCase();
      final searchMatch = query.isEmpty ||
          (u['name'] as String).toLowerCase().contains(query) ||
          (u['username'] as String).toLowerCase().contains(query) ||
          (u['country'] as String).toLowerCase().contains(query) ||
          (u['city'] as String).toLowerCase().contains(query);
      return countryMatch && searchMatch;
    }).toList();

    final matches = _communityUsers.where((u) {
      if (widget.currentUserGender.toLowerCase() == 'male') return u['gender'] == 'female';
      if (widget.currentUserGender.toLowerCase() == 'female') return u['gender'] == 'male';
      return true;
    }).toList();

    final visibleRooms = _selectedCountry == 'All Countries'
        ? _liveRooms
        : _liveRooms
            .where((r) => (r['country'] as String).toLowerCase() == _selectedCountry.toLowerCase())
            .toList();
    final roomsToRender = visibleRooms.isNotEmpty ? visibleRooms : _liveRooms;

    return Scaffold(
      backgroundColor: const Color(0xFF070C10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
        title: const Row(
          children: [
            Text('Ayax ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            Text(
              'HalalLink',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFFFDE68A)),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            icon: const Icon(Icons.videocam, size: 16),
            label: const Text('Go Live', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            onPressed: () => _goToLive(isHost: true),
          ),
          const SizedBox(width: 6),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFFD4AF37),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            onPressed: _openCreatePostModal,
            child: const Text('+ Post', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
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
                  child: CircleAvatar(backgroundImage: _currentUserAvatarProvider()),
                ),
                title: Text(
                  widget.currentUserName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '$_userHandle • $_totalFollowers Followers • $_totalFollowing Following',
                  style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 11),
                ),
              ),
              const Divider(color: Colors.white24),
              ListTile(
                leading: const Icon(Icons.newspaper, color: Colors.white70),
                title: const Text('📰 Global HalalFeed', style: TextStyle(color: Colors.white)),
                onTap: () {
                  setState(() => _activeSection = 'feed');
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.public, color: Colors.white70),
                title: const Text('🌍 People & Countries', style: TextStyle(color: Colors.white)),
                onTap: () {
                  setState(() => _activeSection = 'people');
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.favorite, color: Colors.white70),
                title: const Text('💍 Smart Matching', style: TextStyle(color: Colors.white)),
                onTap: () {
                  setState(() => _activeSection = 'matching');
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.live_tv, color: Colors.redAccent),
                title: const Text('🔴 Start / Join Live Room', style: TextStyle(color: Colors.white)),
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
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('📰 Feed', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      selected: _activeSection == 'feed',
                      selectedColor: const Color(0xFF0E6B50),
                      onSelected: (_) => setState(() => _activeSection = 'feed'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text(
                        '🌍 People & Countries',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      selected: _activeSection == 'people',
                      selectedColor: const Color(0xFF0E6B50),
                      onSelected: (_) => setState(() => _activeSection = 'people'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(
                        '💍 Matching (${matches.length})',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      selected: _activeSection == 'matching',
                      selectedColor: const Color(0xFF0E6B50),
                      onSelected: (_) => setState(() => _activeSection = 'matching'),
                    ),
                    const SizedBox(width: 8),
                    ActionChip(
                      backgroundColor: Colors.redAccent,
                      label: const Text(
                        '🔴 Go Live',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => _goToLive(isHost: true),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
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
                          '🌍 Country:',
                          style: TextStyle(color: Color(0xFFFDE68A), fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedCountry,
                              isExpanded: true,
                              dropdownColor: const Color(0xFF1E293B),
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                              items: _allCountries
                                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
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
                              label: Text(chip, style: const TextStyle(fontSize: 11)),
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
                          '🔴 LIVE NOW ON AYAX HALALLINK',
                          style: TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                        TextButton(
                          onPressed: () => _goToLive(isHost: true),
                          child: const Text(
                            'Start Your Live →',
                            style: TextStyle(color: Color(0xFFFDE68A), fontSize: 11, fontWeight: FontWeight.bold),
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
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 13,
                                        backgroundImage: NetworkImage(room['avatar'] as String),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          room['hostName'] as String,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const Text(
                                        '● LIVE',
                                        style: TextStyle(
                                          color: Colors.redAccent,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    room['title'] as String,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                                  ),
                                  Text(
                                    '👁 ${room['viewers']} watching • ${room['country']}',
                                    style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 10),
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
              if (_activeSection == 'feed') ...[
                ...filteredPosts.map((post) {
                  final author = _resolveAuthor(post['authorId'] as String);
                  final authorId = author['id'] as String;
                  final isSelf = authorId == 'self_user';
                  final isFollowed = _followingIds.contains(authorId);
                  final comments =
                      List>.from(post['comments'] ?? >[]);
                  final isLiked = post['isLiked'] == true;
                  final localFilePath = post['localFilePath'] as String?;
                  final mediaUrl = post['mediaUrl'] as String?;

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
                              CircleAvatar(
                                backgroundImage: author['avatarProvider'] as ImageProvider,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      author['name'] as String,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      '${author['username']} • 🌍 ${post['country']} • ${post['timeAgo']}',
                                      style: const TextStyle(color: Colors.white54, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              if (!isSelf)
                                TextButton(
                                  style: TextButton.styleFrom(
                                    backgroundColor:
                                        isFollowed ? const Color(0xFF0E6B50) : const Color(0xFFD4AF37),
                                    foregroundColor: isFollowed ? Colors.white : Colors.black,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    minimumSize: Size.zero,
                                  ),
                                  onPressed: () => _toggleFollow(authorId),
                                  child: Text(
                                    isFollowed ? '✓ Following' : '+ Follow',
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            post['content'] as String,
                            style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
                          ),
                          if (localFilePath != null && localFilePath.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(localFilePath),
                                width: double.infinity,
                                height: 220,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ] else if (mediaUrl != null && mediaUrl.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                mediaUrl,
                                width: double.infinity,
                                height: 220,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          const Divider(color: Colors.white12, height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              TextButton.icon(
                                icon: Icon(
                                  isLiked ? Icons.favorite : Icons.favorite_border,
                                  color: isLiked ? Colors.redAccent : Colors.white70,
                                  size: 18,
                                ),
                                label: Text(
                                  '${post['likes']} Likes',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                                onPressed: () {
                                  setState(() {
                                    post['isLiked'] = !isLiked;
                                    post['likes'] =
                                        (post['likes'] as int) + (post['isLiked'] == true ? 1 : -1);
                                  });
                                },
                              ),
                              TextButton.icon(
                                icon: const Icon(Icons.chat_bubble_outline, color: Colors.white70, size: 18),
                                label: Text(
                                  '${comments.length} Comments',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                                onPressed: () => _openCommentsSheet(post),
                              ),
                              TextButton.icon(
                                icon: const Icon(Icons.favorite, color: Color(0xFFD4AF37), size: 18),
                                label: const Text(
                                  'Match',
                                  style: TextStyle(color: Color(0xFFFDE68A), fontSize: 12),
                                ),
                                onPressed: () => setState(() => _activeSection = 'matching'),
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
                    prefixIcon: const Icon(Icons.search, color: Colors.white54),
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
                  final id = person['id'] as String;
                  final isFollowed = _followingIds.contains(id);
                  return Card(
                    color: const Color(0xFF111827),
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundImage: NetworkImage(person['avatar'] as String),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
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
                                  '🌍 ${person['country']} • ${person['city']}',
                                  style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 11),
                                ),
                                Text(
                                  '${person['followers']} Followers',
                                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isFollowed ? const Color(0xFF0E6B50) : const Color(0xFFD4AF37),
                              foregroundColor: isFollowed ? Colors.white : Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              minimumSize: Size.zero,
                            ),
                            onPressed: () => _toggleFollow(id),
                            child: Text(
                              isFollowed ? '✓ Following' : '+ Follow',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ] else ...[
                ...matches.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final person = entry.value;
                  final id = person['id'] as String;
                  final score = (86 + ((idx * 3) % 10)).clamp(86, 97);
                  final isFollowed = _followingIds.contains(id);
                  return Card(
                    color: const Color(0xFF111827),
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: const Color(0xFFD4AF37).withOpacity(0.5)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundImage: NetworkImage(person['avatar'] as String),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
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
                                      '${person['username']} • 🌍 ${person['country']}',
                                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0E6B50),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$score% Match',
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
                            person['bio'] as String,
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              OutlinedButton(
                                onPressed: () => _toggleFollow(id),
                                child: Text(
                                  isFollowed ? '✓ Following' : '+ Follow',
                                  style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0E6B50),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Connected with ${person['name']} ($score% Match)'),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    'Connect & Match',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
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
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                                  backgroundImage: _currentUserAvatarProvider(),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFD4AF37),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt,
                                    size: 13,
                                    color: Colors.black,
                                  ),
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
                            '$_userHandle • 🌍 ${widget.currentUserCountry}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(
                                children: [
                                  Text(
                                    '$_totalFollowers',
                                    style: const TextStyle(
                                      color: Color(0xFFFDE68A),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Text('Followers', style: TextStyle(color: Colors.white54, fontSize: 11)),
                                ],
                              ),
                              Column(
                                children: [
                                  Text(
                                    '$_totalFollowing',
                                    style: const TextStyle(
                                      color: Color(0xFFFDE68A),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Text('Following', style: TextStyle(color: Colors.white54, fontSize: 11)),
                                ],
                              ),
                              Column(
                                children: [
                                  Text(
                                    '$_userPoints',
                                    style: const TextStyle(
                                      color: Color(0xFFFDE68A),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Text('Points', style: TextStyle(color: Colors.white54, fontSize: 11)),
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
                              child: const Text('🔴 Go Live Now', style: TextStyle(fontWeight: FontWeight.bold)),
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
        label: const Text('New Post', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: _openCreatePostModal,
      ),
    );
  }
}