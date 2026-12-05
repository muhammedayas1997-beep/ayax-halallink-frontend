import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'filter_modal.dart';

class DiscoveryScreen extends StatefulWidget {
  final String apiBaseUrl;
  final String? authToken;

  const DiscoveryScreen({
    super.key,
    this.apiBaseUrl = 'https://ayax-halallink-backend.onrender.com',
    this.authToken,
  });

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  final List> _allProfiles = [
    {
      'userId': 101,
      'full_name': 'Fatima Al-Mansoor',
      'age': 24,
      'country': 'Saudi Arabia',
      'city': 'Riyadh',
      'sect_or_madhab': 'Sunni / Salafi',
      'religiosity_level': 'Practicing Daily Prayers & Hijab',
      'marital_status': 'single',
      'marriage_timeline': 'Within 6 months',
      'profession': 'Software Engineer',
      'bio':
          'Looking for a pious partner who values deen, family, and personal growth. Prefers someone supportive of tech career.',
      'photo_url':
          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=80',
      'blur_photo': true,
      'has_wali': true,
      'spoken_languages': ['English', 'Arabic'],
    },
    {
      'userId': 102,
      'full_name': 'Amina Bello',
      'age': 22,
      'country': 'Nigeria',
      'city': 'Abuja',
      'sect_or_madhab': 'Sunni / Maliki',
      'religiosity_level': 'Very Practicing',
      'marital_status': 'single',
      'marriage_timeline': '1 year',
      'profession': 'Medical Student',
      'bio':
          'Seeking a God-fearing husband who prioritizes prayer, kindness, and continuous learning.',
      'photo_url':
          'https://images.unsplash.com/photo-1531746020798-e6953c6e8e04?auto=format&fit=crop&w=800&q=80',
      'blur_photo': false,
      'has_wali': true,
      'spoken_languages': ['English', 'Hausa'],
    },
  ];

  FilterCriteria _activeCriteria = const FilterCriteria();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _fetchRemoteDiscover(_activeCriteria);
  }

  List> get _filteredProfiles {
    return _allProfiles.where((p) {
      final rawAge = p['age'];
      final age = rawAge is int
          ? rawAge
          : int.tryParse(rawAge?.toString() ?? '') ?? 25;
      final inAge = age >= _activeCriteria.ageRange.start.round() &&
          age <= _activeCriteria.ageRange.end.round();
      final matchCountry = _activeCriteria.country == 'All Countries' ||
          p['country'].toString().toLowerCase() ==
              _activeCriteria.country.toLowerCase();
      final matchMadhab = _activeCriteria.madhab == 'All' ||
          p['sect_or_madhab'].toString().toLowerCase() ==
              _activeCriteria.madhab.toLowerCase();
      final matchReligiosity = _activeCriteria.religiosity == 'All' ||
          p['religiosity_level'].toString().toLowerCase() ==
              _activeCriteria.religiosity.toLowerCase();

      final rawLangs = p['spoken_languages'];
      final langs = rawLangs is List
          ? rawLangs.map((e) => e.toString()).toList()
          : const <String>[];
      final matchLang = _activeCriteria.language == 'All' ||
          langs.any((l) =>
              l.toLowerCase() == _activeCriteria.language.toLowerCase());

      return inAge &&
          matchCountry &&
          matchMadhab &&
          matchReligiosity &&
          matchLang;
    }).toList();
  }

  Map<String, String> _headers() {
    final token = widget.authToken?.trim() ?? '';
    return <String, String>{
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<void> _fetchRemoteDiscover(FilterCriteria criteria) async {
    try {
      final base = widget.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      final uri = Uri.parse('$base/api/matches/discover').replace(
        queryParameters: {
          'minAge': criteria.ageRange.start.round().toString(),
          'maxAge': criteria.ageRange.end.round().toString(),
          if (criteria.country != 'All Countries') 'country': criteria.country,
          if (criteria.madhab != 'All') 'madhab': criteria.madhab,
          if (criteria.religiosity != 'All')
            'religiosity': criteria.religiosity,
          if (criteria.language != 'All') 'language': criteria.language,
        },
      );

      final res = await http.get(uri, headers: _headers());

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final list = decoded is List
            ? decoded
            : (decoded is Map && decoded['profiles'] is List
                ? decoded['profiles'] as List
                : const []);
        if (list.isNotEmpty && mounted) {
          setState(() {
            _allProfiles
              ..clear()
              ..addAll(list.map((e) => Map<String, dynamic>.from(e as Map)));
            _currentIndex = 0;
          });
        }
      }
    } catch (_) {
      // Fall back smoothly to local profiles when offline or unreachable
    }
  }

  Future<void> _sendSwipeToBackend(Map<String, dynamic> profile, String action) async {
    final token = widget.authToken?.trim() ?? '';
    if (token.isEmpty) return;

    try {
      final base = widget.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      await http.post(
        Uri.parse('$base/api/matches/swipe'),
        headers: _headers(),
        body: jsonEncode({
          'targetUserId': profile['userId'] ?? profile['id'],
          'action': action,
        }),
      );
    } catch (_) {}
  }

  void _handleSwipe(String action, int totalCount, Map<String, dynamic> profile) {
    if (totalCount <= 0) return;

    _sendSwipeToBackend(profile, action);

    setState(() {
      _currentIndex = (_currentIndex + 1) % totalCount;
    });

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          action == 'liked'
              ? 'Interest sent successfully!'
              : 'Profile skipped.',
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _openFilterModal() async {
    final result = await showModalBottomSheet<FilterCriteria>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FilterModal(initialCriteria: _activeCriteria),
    );

    if (result != null && mounted) {
      setState(() {
        _activeCriteria = result;
        _currentIndex = 0;
      });
      await _fetchRemoteDiscover(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profiles = _filteredProfiles;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'HalalMate',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0E6B50),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Color(0xFF0E6B50)),
            onPressed: _openFilterModal,
          ),
        ],
      ),
      body: profiles.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'No profiles match your selected filters.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0E6B50),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        setState(() {
                          _activeCriteria = const FilterCriteria();
                          _currentIndex = 0;
                        });
                      },
                      child: const Text('Reset Filters'),
                    ),
                  ],
                ),
              ),
            )
          : Builder(
              builder: (context) {
                final safeIndex = _currentIndex % profiles.length;
                final currentProfile = profiles[safeIndex];
                final bool shouldBlur = currentProfile['blur_photo'] == true;
                final photoUrl = (currentProfile['photo_url'] ?? '').toString();

                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Expanded(
                        child: Card(
                          elevation: 6,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (photoUrl.isNotEmpty)
                                Image.network(
                                  photoUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: Colors.grey.shade300,
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.person,
                                      size: 72,
                                      color: Colors.black54,
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  color: Colors.grey.shade300,
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.person,
                                    size: 72,
                                    color: Colors.black54,
                                  ),
                                ),
                              if (shouldBlur)
                                BackdropFilter(
                                  filter:
                                      ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                                  child: Container(
                                    color: Colors.black.withOpacity(0.3),
                                    alignment: Alignment.center,
                                    child: const Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.lock,
                                          color: Colors.white,
                                          size: 48,
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Photo Blurred for Privacy\nMatch to request photo access',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withOpacity(0.85),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(20.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${currentProfile['full_name']}, ${currentProfile['age']}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 26,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.verified,
                                          color: Colors.blueAccent,
                                          size: 22,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${currentProfile['profession']} • ${currentProfile['city']}, ${currentProfile['country']}',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        _buildBadge(
                                          currentProfile['sect_or_madhab']
                                              .toString(),
                                        ),
                                        _buildBadge(
                                          currentProfile['religiosity_level']
                                              .toString(),
                                        ),
                                        _buildBadge(
                                          'Timeline: ${currentProfile['marriage_timeline']}',
                                        ),
                                        if (currentProfile['has_wali'] == true)
                                          _buildBadge(
                                            'Wali Mode Enabled',
                                            color: const Color(0xFFD4AF37),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      currentProfile['bio'].toString(),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          FloatingActionButton(
                            heroTag: 'passBtn',
                            backgroundColor: Colors.white,
                            onPressed: () => _handleSwipe(
                                'passed', profiles.length, currentProfile),
                            child: const Icon(
                              Icons.close,
                              color: Colors.red,
                              size: 32,
                            ),
                          ),
                          FloatingActionButton.large(
                            heroTag: 'likeBtn',
                            backgroundColor: const Color(0xFF0E6B50),
                            onPressed: () => _handleSwipe(
                                'liked', profiles.length, currentProfile),
                            child: const Icon(
                              Icons.favorite,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildBadge(String label, {Color color = const Color(0xFF0E6B50)}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.85),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}