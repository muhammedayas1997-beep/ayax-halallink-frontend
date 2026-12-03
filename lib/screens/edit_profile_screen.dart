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
      'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=200&q=80';

  static const String _apiBaseUrl = String.fromEnvironment(
    'AYAX_API_BASE_URL',
    defaultValue: 'https://ayax-halallink-backend.onrender.com',
  );

  final TextEditingController _bioController = TextEditingController(
    text: 'Seeking a righteous spouse for a blessed Halal marriage.',
  );
  final TextEditingController _cityController = TextEditingController(text: 'Abuja');
  final TextEditingController _countryController = TextEditingController(text: 'Nigeria');
  final TextEditingController _hobbiesController = TextEditingController(
    text: 'Reading, Quran, Traveling',
  );
  final ImagePicker _picker = ImagePicker();

  String _avatarValue = _defaultAvatarUrl;
  File? _pickedAvatarFile;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialAvatar != null && widget.initialAvatar!.trim().isNotEmpty) {
      _avatarValue = widget.initialAvatar!.trim();
    }
    _loadSavedProfile();
  }

  Future<void> _loadSavedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _bioController.text = prefs.getString('user_bio') ?? _bioController.text;
      _cityController.text = prefs.getString('user_city') ?? _cityController.text;
      _countryController.text = prefs.getString('user_country') ?? _countryController.text;
      _hobbiesController.text = prefs.getString('user_hobbies') ?? _hobbiesController.text;
      final savedAvatar = prefs.getString('user_avatar');
      if (savedAvatar != null && savedAvatar.trim().isNotEmpty) {
        _avatarValue = savedAvatar.trim();
        if (_avatarValue.startsWith('/') || _avatarValue.contains(':\\')) {
          final f = File(_avatarValue);
          if (f.existsSync()) {
            _pickedAvatarFile = f;
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _bioController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    _hobbiesController.dispose();
    super.dispose();
  }

  ImageProvider _avatarProvider() {
    if (_pickedAvatarFile != null) {
      return FileImage(_pickedAvatarFile!);
    }
    if (_avatarValue.startsWith('/') || _avatarValue.contains(':\\')) {
      return FileImage(File(_avatarValue));
    }
    if (_avatarValue.startsWith('data:image')) {
      final base64Part = _avatarValue.split(',').last;
      return MemoryImage(base64Decode(base64Part));
    }
    return NetworkImage(_avatarValue);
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
        const SnackBar(content: Text('Profile photo selected! Tap Save Changes to sync.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open gallery. Please check permissions.')),
      );
    }
  }

  Future<void> _updateProfile() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      String? avatarPayload;
      if (_pickedAvatarFile != null && _pickedAvatarFile!.existsSync()) {
        final bytes = await _pickedAvatarFile!.readAsBytes();
        avatarPayload = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      } else if (_avatarValue.isNotEmpty) {
        avatarPayload = _avatarValue;
      }

      await prefs.setString('user_bio', _bioController.text.trim());
      await prefs.setString('user_city', _cityController.text.trim());
      await prefs.setString('user_country', _countryController.text.trim());
      await prefs.setString('user_hobbies', _hobbiesController.text.trim());
      await prefs.setString('user_avatar', _avatarValue);

      final response = await http.put(
        Uri.parse('$_apiBaseUrl/api/profile/update'),
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'city': _cityController.text.trim(),
          'country': _countryController.text.trim(),
          'bio': _bioController.text.trim(),
          'hobbies': _hobbiesController.text.trim(),
          'avatar': avatarPayload,
        }),
      );

      if (!mounted) return;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
        Navigator.of(context).pop(_avatarValue);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved locally. Server response failed.')),
        );
      }
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved locally (Network notice: $err)')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteAccount() async {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Account Permanently?'),
        content: const Text(
          'This will erase all your profile data, points, and chat history. This action cannot be undone.',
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
              final token = prefs.getString('auth_token') ?? '';

              try {
                await http.delete(
                  Uri.parse('$_apiBaseUrl/api/account'),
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
            child: const Text('Delete My Account'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Edit Profile & Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundImage: _avatarProvider(),
                  ),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Color(0xFFD4AF37),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      size: 18,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Tap photo to change avatar',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Update Your Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E6B50),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _bioController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Bio',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _cityController,
            decoration: InputDecoration(
              labelText: 'City',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _countryController,
            decoration: InputDecoration(
              labelText: 'Country',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _hobbiesController,
            decoration: InputDecoration(
              labelText: 'Hobbies',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0E6B50),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _isLoading ? null : _updateProfile,
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                  )
                : const Text(
                    'Save Changes',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
          ),
          const Divider(height: 40),
          const Text(
            'Danger Zone',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.delete_forever),
            label: const Text(
              'Delete Account Permanently',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            onPressed: _deleteAccount,
          ),
        ],
      ),
    );
  }
}