import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  final String apiBaseUrl;
  final VoidCallback? onAccountDeleted;

  const SettingsScreen({
    super.key,
    this.apiBaseUrl = const String.fromEnvironment(
      'HALALMATE_API_URL',
      defaultValue: 'https://halalmate-backend.onrender.com',
    ),
    this.onAccountDeleted,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _defaultAvatarUrl =
      'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=200&q=80';

  final TextEditingController _bioController = TextEditingController(
    text: 'Seeking a righteous spouse for a blessed Halal marriage.',
  );
  final TextEditingController _cityController = TextEditingController(
    text: 'Abuja',
  );
  final TextEditingController _countryController = TextEditingController(
    text: 'Nigeria',
  );
  final TextEditingController _hobbiesController = TextEditingController(
    text: 'Reading, Quran, Traveling',
  );
  final TextEditingController _avatarUrlController = TextEditingController(
    text: _defaultAvatarUrl,
  );

  bool _isSaving = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _hydrateFromStorage();
    _avatarUrlController.addListener(_onAvatarChanged);
  }

  @override
  void dispose() {
    _avatarUrlController.removeListener(_onAvatarChanged);
    _bioController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    _hobbiesController.dispose();
    _avatarUrlController.dispose();
    super.dispose();
  }

  void _onAvatarChanged() {
    if (mounted) setState(() {});
  }

  String get _cleanBaseUrl {
    final trimmed = widget.apiBaseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Future<String> _readToken(SharedPreferences prefs) async {
    return (prefs.getString('auth_token') ??
            prefs.getString('halalmate_token') ??
            '')
        .trim();
  }

  Future<void> _hydrateFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawProfile = prefs.getString('halalmate_onboarding_profile');
      if (rawProfile != null && rawProfile.isNotEmpty) {
        final decoded = jsonDecode(rawProfile);
        if (decoded is Map<String, dynamic> && mounted) {
          if ((decoded['bio'] ?? '').toString().isNotEmpty) {
            _bioController.text = decoded['bio'].toString();
          }
          if ((decoded['city'] ?? '').toString().isNotEmpty) {
            _cityController.text = decoded['city'].toString();
          }
          if ((decoded['country'] ?? '').toString().isNotEmpty) {
            _countryController.text = decoded['country'].toString();
          }
          if ((decoded['hobbies'] ?? '').toString().isNotEmpty) {
            _hobbiesController.text = decoded['hobbies'].toString();
          }
          if ((decoded['photoUrl'] ?? '').toString().isNotEmpty) {
            _avatarUrlController.text = decoded['photoUrl'].toString();
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _saveProfile() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final avatarText = _avatarUrlController.text.trim();
    final payload = {
      'bio': _bioController.text.trim(),
      'city': _cityController.text.trim(),
      'country': _countryController.text.trim().isEmpty
          ? 'Nigeria'
          : _countryController.text.trim(),
      'hobbies': _hobbiesController.text.trim(),
      'photoUrl': avatarText.isEmpty ? _defaultAvatarUrl : avatarText,
    };

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = await _readToken(prefs);

      Map<String, dynamic> existing = {};
      final rawExisting = prefs.getString('halalmate_onboarding_profile');
      if (rawExisting != null && rawExisting.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawExisting);
          if (decoded is Map<String, dynamic>) {
            existing = decoded;
          }
        } catch (_) {}
      }
      await prefs.setString(
        'halalmate_onboarding_profile',
        jsonEncode({...existing, ...payload}),
      );

      try {
        await http
            .put(
              Uri.parse('$_cleanBaseUrl/api/profile/update'),
              headers: {
                'Content-Type': 'application/json',
                if (token.isNotEmpty) 'Authorization': 'Bearer $token',
              },
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 15));
      } catch (_) {}

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully!')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmAndDeleteAccount() async {
    if (_isDeleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account Permanently'),
        content: const Text(
          'This will erase all your profile data, points, and chat history. This action cannot be undone. Proceed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isDeleting = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = await _readToken(prefs);

      try {
        await http
            .delete(
              Uri.parse('$_cleanBaseUrl/api/account/delete'),
              headers: {
                'Content-Type': 'application/json',
                if (token.isNotEmpty) 'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 15));
      } catch (_) {}

      await prefs.clear();
      if (!mounted) return;

      if (widget.onAccountDeleted != null) {
        widget.onAccountDeleted!();
        return;
      }

      try {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      } catch (_) {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Widget _buildAvatarImage(String src) {
    Widget fallback() => Container(
          width: 68,
          height: 68,
          color: const Color(0xFFE2E8F0),
          child: const Icon(
            Icons.person,
            color: Color(0xFF0E6B50),
            size: 32,
          ),
        );

    if (src.startsWith('/') || src.contains(':\\')) {
      final f = File(src);
      if (f.existsSync()) {
        return Image.file(
          f,
          width: 68,
          height: 68,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback(),
        );
      }
    }

    if (src.startsWith('data:image')) {
      try {
        final bytes = base64Decode(src.split(',').last);
        return Image.memory(
          bytes,
          width: 68,
          height: 68,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback(),
        );
      } catch (_) {
        return fallback();
      }
    }

    return Image.network(
      src,
      width: 68,
      height: 68,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewUrl = _avatarUrlController.text.trim().isEmpty
        ? _defaultAvatarUrl
        : _avatarUrlController.text.trim();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Edit Profile & Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600),
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      ClipOval(child: _buildAvatarImage(previewUrl)),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Profile Photo',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF0E6B50),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Syncs across your profile and feed',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _avatarUrlController,
                  decoration: InputDecoration(
                    labelText: 'Profile Photo URL',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _bioController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Bio',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _cityController,
                  decoration: InputDecoration(
                    labelText: 'City',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _countryController,
                  decoration: InputDecoration(
                    labelText: 'Country',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _hobbiesController,
                  decoration: InputDecoration(
                    labelText: 'Hobbies',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0E6B50),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isSaving ? null : _saveProfile,
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Save Changes',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
                const Divider(height: 40),
                const Text(
                  'Danger Zone',
                  style: TextStyle(
                    color: Color(0xFFEF4444),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                      side: const BorderSide(
                        color: Color(0xFFEF4444),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isDeleting ? null : _confirmAndDeleteAccount,
                    child: _isDeleting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Color(0xFFEF4444),
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Delete Account Permanently',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}