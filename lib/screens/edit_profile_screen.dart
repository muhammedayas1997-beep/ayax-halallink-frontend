import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EditProfileScreen extends StatefulWidget {
  final String? initialAvatar;

  const EditProfileScreen({super.key, this.initialAvatar});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const String _defaultAvatarUrl =
      'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=240&q=80';

  static const String _apiBaseUrl = String.fromEnvironment(
    'HALALMATE_API_BASE_URL',
    defaultValue: 'https://ayax-halallink-backend.onrender.com',
  );

  static const List<String> _countriesList = [
    'Any Country',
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

  final TextEditingController _fullNameController =
      TextEditingController(text: 'HalalMate Member');
  final TextEditingController _usernameController =
      TextEditingController(text: '@member');
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _professionController = TextEditingController();
  final TextEditingController _deedFocusController = TextEditingController();
  final TextEditingController _waliContactController = TextEditingController();
  final TextEditingController _bioController = TextEditingController(
    text: 'Seeking a righteous spouse for a blessed Halal marriage.',
  );

  // Ideal Spouse controllers
  final TextEditingController _partnerDescController = TextEditingController();
  final TextEditingController _partnerAgeMinController = TextEditingController();
  final TextEditingController _partnerAgeMaxController = TextEditingController();
  final TextEditingController _partnerKeyTraitsController =
      TextEditingController();

  // Gallery caption controller
  final TextEditingController _galleryCaptionController =
      TextEditingController();

  final ImagePicker _picker = ImagePicker();

  String _gender = '';
  String _country = 'Nigeria';
  String _maritalStatus = 'Single (Never Married)';
  String _partnerCountry = 'Any Country';

  String _avatarValue = _defaultAvatarUrl;
  File? _pickedAvatarFile;
  List> _galleryPhotos = [];

  int _followers = 128;
  int _following = 42;
  int _points = 150000;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialAvatar != null &&
        widget.initialAvatar!.trim().isNotEmpty) {
      _avatarValue = widget.initialAvatar!.trim();
    }
    for (final c in [
      _fullNameController,
      _usernameController,
      _ageController,
      _cityController,
      _professionController,
      _deedFocusController,
      _waliContactController,
      _bioController,
      _partnerDescController,
      _partnerAgeMinController,
      _partnerAgeMaxController,
      _partnerKeyTraitsController,
    ]) {
      c.addListener(() {
        if (mounted) setState(() {});
      });
    }
    _loadSavedProfile();
  }

  Future<void> _loadSavedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    final rawUser = prefs.getString('halalmate_user');
    Map<String, dynamic> userMap = {};
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawUser);
        if (decoded is Map<String, dynamic>) userMap = decoded;
      } catch (_) {}
    }

    final rawCriteria = prefs.getString('halalmate_spouse_criteria');
    Map<String, dynamic> criteriaMap = {};
    if (rawCriteria != null && rawCriteria.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCriteria);
        if (decoded is Map<String, dynamic>) criteriaMap = decoded;
      } catch (_) {}
    }

    final rawGallery = prefs.getString('halalmate_profile_gallery');
    List> loadedGallery = [];
    if (rawGallery != null && rawGallery.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawGallery);
        if (decoded is List) {
          loadedGallery = decoded
              .whereType()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } catch (_) {}
    }

    setState(() {
      _fullNameController.text =
          (userMap['name'] ?? userMap['fullName'] ?? 'HalalMate Member')
              .toString();
      final rawHandle =
          (userMap['username'] ?? prefs.getString('user_handle') ?? '@member')
              .toString()
              .trim();
      _usernameController.text =
          rawHandle.startsWith('@') ? rawHandle : '@$rawHandle';

      _gender = (userMap['gender'] ?? '').toString();
      _ageController.text = (userMap['age'] ?? '').toString();

      final savedCountry =
          (userMap['country'] ?? prefs.getString('user_country') ?? 'Nigeria')
              .toString();
      _country =
          _countriesList.contains(savedCountry) && savedCountry != 'Any Country'
              ? savedCountry
              : 'Nigeria';

      _cityController.text =
          (userMap['city'] ?? prefs.getString('user_city') ?? '').toString();
      _professionController.text = (userMap['profession'] ?? '').toString();
      _maritalStatus =
          (userMap['maritalStatus'] ?? 'Single (Never Married)').toString();
      _deedFocusController.text = (userMap['deedFocus'] ?? '').toString();
      _waliContactController.text = (userMap['waliContact'] ?? '').toString();
      _bioController.text = (userMap['bio'] ??
              prefs.getString('user_bio') ??
              'Seeking a righteous spouse for a blessed Halal marriage.')
          .toString();

      _partnerDescController.text =
          (criteriaMap['description'] ?? '').toString();
      _partnerAgeMinController.text = (criteriaMap['ageMin'] ?? '').toString();
      _partnerAgeMaxController.text = (criteriaMap['ageMax'] ?? '').toString();
      final savedPartnerCountry =
          (criteriaMap['country'] ?? 'Any Country').toString();
      _partnerCountry = _countriesList.contains(savedPartnerCountry)
          ? savedPartnerCountry
          : 'Any Country';
      _partnerKeyTraitsController.text =
          (criteriaMap['keyTraits'] ?? '').toString();

      _followers = (userMap['followers'] as int?) ?? 128;
      _following = (userMap['following'] as int?) ?? 42;
      _points = prefs.getInt('halalmate_live_points') ??
          (userMap['points'] as int?) ??
          150000;

      final savedAvatar =
          (userMap['avatar'] ?? prefs.getString('user_avatar') ?? '').toString();
      if (savedAvatar.trim().isNotEmpty) {
        _avatarValue = savedAvatar.trim();
        if (_avatarValue.startsWith('/') || _avatarValue.contains(':\\')) {
          final f = File(_avatarValue);
          if (f.existsSync()) _pickedAvatarFile = f;
        }
      }

      _galleryPhotos = loadedGallery;
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _ageController.dispose();
    _cityController.dispose();
    _professionController.dispose();
    _deedFocusController.dispose();
    _waliContactController.dispose();
    _bioController.dispose();
    _partnerDescController.dispose();
    _partnerAgeMinController.dispose();
    _partnerAgeMaxController.dispose();
    _partnerKeyTraitsController.dispose();
    _galleryCaptionController.dispose();
    super.dispose();
  }

  ImageProvider _imageProviderFromValue(String val, {File? localFile}) {
    if (localFile != null && localFile.existsSync()) {
      return FileImage(localFile);
    }
    if (val.startsWith('/') || val.contains(':\\')) {
      final f = File(val);
      if (f.existsSync()) return FileImage(f);
    }
    if (val.startsWith('data:image')) {
      final base64Part = val.split(',').last;
      return MemoryImage(base64Decode(base64Part));
    }
    return NetworkImage(val);
  }

  Future<void> _pickAvatar() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_avatar', file.path);

      if (!mounted) return;
      setState(() {
        _pickedAvatarFile = File(file.path);
        _avatarValue = file.path;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Profile photo updated! Tap Save Profile to sync.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Unable to open gallery. Please check permissions.')),
      );
    }
  }

  Future<void> _resetAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_avatar', _defaultAvatarUrl);
    if (!mounted) return;
    setState(() {
      _pickedAvatarFile = null;
      _avatarValue = _defaultAvatarUrl;
    });
  }

  Future<void> _addGalleryPhotos() async {
    try {
      final List<XFile> files = await _picker.pickMultiImage(imageQuality: 80);
      if (files.isEmpty) return;

      final baseCaption = _galleryCaptionController.text.trim();
      final List> added = [];

      for (int i = 0; i < files.length; i++) {
        final f = files[i];
        final bytes = await f.readAsBytes();
        final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        final label = baseCaption.isNotEmpty
            ? (files.length > 1 ? '$baseCaption (${i + 1})' : baseCaption)
            : f.name;
        added.add({
          'id': 'gal-${DateTime.now().millisecondsSinceEpoch}-$i',
          'url': dataUrl,
          'caption': label,
        });
      }

      final updatedGallery = [...added, ..._galleryPhotos];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'halalmate_profile_gallery', jsonEncode(updatedGallery));

      if (!mounted) return;
      setState(() {
        _galleryPhotos = updatedGallery;
        _galleryCaptionController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('${added.length} photo(s) added to your gallery!')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to select gallery photos.')),
      );
    }
  }

  Future<void> _deleteGalleryPhoto(String id) async {
    final updated = _galleryPhotos.where((p) => p['id'] != id).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('halalmate_profile_gallery', jsonEncode(updated));
    if (!mounted) return;
    setState(() => _galleryPhotos = updated);
  }

  void _openGalleryLightbox(Map<String, dynamic> item) {
    final url = (item['url'] ?? '').toString();
    final caption = (item['caption'] ?? 'Saved Photo').toString();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF111827),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image(
                  image: _imageProviderFromValue(url),
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                caption,
                style: const TextStyle(
                    color: Color(0xFFFDE68A),
                    fontSize: 13,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD4AF37),
                  foregroundColor: const Color(0xFF073D2D),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _calculateProfileStrength() {
    final checks = [
      _fullNameController.text.trim().isNotEmpty,
      _usernameController.text.trim().isNotEmpty,
      _gender.trim().isNotEmpty,
      _ageController.text.trim().isNotEmpty,
      _country.trim().isNotEmpty,
      _cityController.text.trim().isNotEmpty,
      _professionController.text.trim().isNotEmpty,
      _bioController.text.trim().isNotEmpty,
      _partnerDescController.text.trim().isNotEmpty,
      _avatarValue.isNotEmpty && _avatarValue != _defaultAvatarUrl,
      _galleryPhotos.isNotEmpty,
    ];
    final passed = checks.where((b) => b).length;
    return ((passed / checks.length) * 100).round();
  }

  Future<void> _saveCompleteProfile() async {
    final fullName = _fullNameController.text.trim();
    if (fullName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your full name.')),
      );
      return;
    }

    String handle = _usernameController.text.trim();
    if (handle.isEmpty) handle = '@member';
    if (!handle.startsWith('@')) handle = '@$handle';

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ??
          prefs.getString('halalmate_token') ??
          '';

      String? avatarPayload;
      if (_pickedAvatarFile != null && _pickedAvatarFile!.existsSync()) {
        final bytes = await _pickedAvatarFile!.readAsBytes();
        avatarPayload = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      } else if (_avatarValue.isNotEmpty) {
        avatarPayload = _avatarValue;
      }

      final updatedUser = {
        'name': fullName,
        'fullName': fullName,
        'username': handle,
        'avatar': avatarPayload ?? _defaultAvatarUrl,
        'gender': _gender,
        'age': _ageController.text.trim(),
        'country': _country,
        'city': _cityController.text.trim(),
        'profession': _professionController.text.trim(),
        'maritalStatus': _maritalStatus,
        'deedFocus': _deedFocusController.text.trim(),
        'waliContact': _waliContactController.text.trim(),
        'bio': _bioController.text.trim(),
        'followers': _followers,
        'following': _following,
        'points': _points,
      };

      final spouseCriteria = {
        'description': _partnerDescController.text.trim(),
        'ageMin': _partnerAgeMinController.text.trim(),
        'ageMax': _partnerAgeMaxController.text.trim(),
        'country': _partnerCountry,
        'keyTraits': _partnerKeyTraitsController.text.trim(),
        'updatedAt': DateTime.now().toIso8601String(),
      };

      await prefs.setString('halalmate_user', jsonEncode(updatedUser));
      await prefs.setString('halalmate_spouse_criteria', jsonEncode(spouseCriteria));
      await prefs.setString(
          'halalmate_profile_gallery', jsonEncode(_galleryPhotos));
      await prefs.setString('user_bio', _bioController.text.trim());
      await prefs.setString('user_city', _cityController.text.trim());
      await prefs.setString('user_country', _country);
      await prefs.setString('user_avatar', _avatarValue);

      final headers = {
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final bodyPayload = jsonEncode({
        'profile': updatedUser,
        'idealPartner': spouseCriteria,
        'gallery': _galleryPhotos,
      });

      final res = await http.put(
        Uri.parse('$_apiBaseUrl/api/profile/profile'),
        headers: headers,
        body: bodyPayload,
      );

      if (!mounted) return;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Your complete profile, gallery, and ideal spouse requirements have been saved!'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Saved locally. Server response failed.')),
        );
      }
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved locally (Network notice: $err)')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteAccount() async {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Account Permanently?'),
        content: const Text(
          'Permanently remove your local session and account data from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              final prefs = await SharedPreferences.getInstance();
              final token = prefs.getString('auth_token') ??
                  prefs.getString('halalmate_token') ??
                  '';

              try {
                await http.delete(
                  Uri.parse('$_apiBaseUrl/api/profile/delete-account'),
                  headers: {
                    'Content-Type': 'application/json',
                    if (token.isNotEmpty) 'Authorization': 'Bearer $token',
                  },
                );
              } catch (_) {}

              await prefs.clear();
              if (!mounted) return;
              Navigator.pushReplacementNamed(context, '/login');
            },
            child: const Text('Delete Account Permanently'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strength = _calculateProfileStrength();
    final rawHandle = _usernameController.text.trim();
    final handleDisplay = rawHandle.isEmpty
        ? '@member'
        : (rawHandle.startsWith('@') ? rawHandle : '@$rawHandle');
    final cityPart = _cityController.text.trim().isNotEmpty
        ? ', ${_cityController.text.trim()}'
        : '';

    String spouseSummaryText =
        'No partner description saved yet. Describe the spouse you want below.';
    if (_partnerDescController.text.trim().isNotEmpty) {
      final agePart = (_partnerAgeMinController.text.trim().isNotEmpty ||
              _partnerAgeMaxController.text.trim().isNotEmpty)
          ? ' (Age: ${_partnerAgeMinController.text.trim().isEmpty ? '18' : _partnerAgeMinController.text.trim()}–${_partnerAgeMaxController.text.trim().isEmpty ? 'Any' : _partnerAgeMaxController.text.trim()})'
          : '';
      final countryPart =
          _partnerCountry.isNotEmpty && _partnerCountry != 'Any Country'
              ? ' • $_partnerCountry'
              : '';
      spouseSummaryText =
          '${_partnerDescController.text.trim()}$agePart$countryPart';
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        title: const Text(
          'Edit Profile & Spouse Criteria',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveCompleteProfile,
            child: const Text(
              'Save',
              style: TextStyle(
                color: Color(0xFFFDE68A),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile Strength & Summary Card
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundImage: _imageProviderFromValue(
                          _avatarValue,
                          localFile: _pickedAvatarFile,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _fullNameController.text.trim().isEmpty
                                  ? 'HalalMate Member'
                                  : _fullNameController.text.trim(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF073D2D),
                              ),
                            ),
                            Text(
                              '$handleDisplay • $_country$cityPart',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Profile Strength: $strength% • $_points Pts',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0E6B50),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: strength / 100,
                    backgroundColor: Colors.grey.shade200,
                    color: const Color(0xFF0E6B50),
                    minHeight: 6,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0E6B50),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _pickAvatar,
                        icon: const Icon(Icons.photo_camera, size: 18),
                        label: const Text('Change Photo'),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _resetAvatar,
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Personal & Halal Nikah Details
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Personal & Halal Nikah Details',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF073D2D),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _fullNameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _usernameController,
                    decoration: const InputDecoration(
                      labelText: 'Username (@handle)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _gender.isEmpty ? null : _gender,
                          decoration: const InputDecoration(
                            labelText: 'Gender',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Male', child: Text('Male')),
                            DropdownMenuItem(
                                value: 'Female', child: Text('Female')),
                          ],
                          onChanged: (v) =>
                              setState(() => _gender = v ?? ''),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _ageController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Age',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _country,
                    decoration: const InputDecoration(
                      labelText: 'Country',
                      border: OutlineInputBorder(),
                    ),
                    items: _countriesList
                        .where((c) => c != 'Any Country')
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _country = v ?? 'Nigeria'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _cityController,
                    decoration: const InputDecoration(
                      labelText: 'City',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _professionController,
                    decoration: const InputDecoration(
                      labelText: 'Profession',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _maritalStatus,
                    decoration: const InputDecoration(
                      labelText: 'Marital Status',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Single (Never Married)',
                        child: Text('Single (Never Married)'),
                      ),
                      DropdownMenuItem(
                        value: 'Divorced',
                        child: Text('Divorced'),
                      ),
                      DropdownMenuItem(
                        value: 'Widowed',
                        child: Text('Widowed'),
                      ),
                    ],
                    onChanged: (v) => setState(
                        () => _maritalStatus = v ?? 'Single (Never Married)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _deedFocusController,
                    decoration: const InputDecoration(
                      labelText: 'Deen / Worship Focus',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _waliContactController,
                    decoration: const InputDecoration(
                      labelText: 'Wali Contact (Optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _bioController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Bio',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Ideal Spouse Criteria
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ideal Spouse Preferences',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF073D2D),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    spouseSummaryText,
                    style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _partnerDescController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Spouse Description',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _partnerAgeMinController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Min Age',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _partnerAgeMaxController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Max Age',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _partnerCountry,
                    decoration: const InputDecoration(
                      labelText: 'Preferred Spouse Country',
                      border: OutlineInputBorder(),
                    ),
                    items: _countriesList
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _partnerCountry = v ?? 'Any Country'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _partnerKeyTraitsController,
                    decoration: const InputDecoration(
                      labelText: 'Key Traits (e.g. Practicing, Kind, Honest)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Photo Gallery Section
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gallery Photos (${_galleryPhotos.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF073D2D),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _galleryCaptionController,
                          decoration: const InputDecoration(
                            hintText: 'Photo caption (optional)...',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0E6B50),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _addGalleryPhotos,
                        icon: const Icon(Icons.add_photo_alternate, size: 18),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  if (_galleryPhotos.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _galleryPhotos.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemBuilder: (ctx, idx) {
                        final item = _galleryPhotos[idx];
                        final id = (item['id'] ?? '$idx').toString();
                        final url = (item['url'] ?? '').toString();
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            GestureDetector(
                              onTap: () => _openGalleryLightbox(item),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image(
                                  image: _imageProviderFromValue(url),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: GestureDetector(
                                onTap: () => _deleteGalleryPhoto(id),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  padding: const EdgeInsets.all(2),
                                  child: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0E6B50),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _isLoading ? null : _saveCompleteProfile,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text(
                    'Save Complete Profile',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: _deleteAccount,
            icon: const Icon(Icons.delete_forever),
            label: const Text('Delete Account Permanently'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}