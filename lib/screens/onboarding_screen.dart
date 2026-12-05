import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  final String apiBaseUrl;
  final VoidCallback? onCompleted;

  const OnboardingScreen({
    super.key,
    this.apiBaseUrl = const String.fromEnvironment(
      'HALALMATE_API_URL',
      defaultValue: 'https://halalmate-backend.onrender.com',
    ),
    this.onCompleted,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const List<String> _religiosityOptions = [
    'Very Practicing',
    'Practicing Daily Prayers',
    'Moderate',
  ];

  static const List<String> _madhabOptions = [
    'Any / Sunni',
    'Maliki',
    'Hanafi',
    "Shafi'i",
    'Salafi',
  ];

  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isSubmitting = false;

  String _gender = 'male';
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _countryController =
      TextEditingController(text: 'Nigeria');
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _hobbiesController = TextEditingController();
  final TextEditingController _photoUrlController = TextEditingController();

  final TextEditingController _spouseMinAgeController =
      TextEditingController(text: '18');
  final TextEditingController _spouseMaxAgeController =
      TextEditingController(text: '35');
  String _spouseReligiosity = 'Practicing Daily Prayers';
  String _spouseMadhab = 'Any / Sunni';

  @override
  void dispose() {
    _pageController.dispose();
    _fullNameController.dispose();
    _ageController.dispose();
    _countryController.dispose();
    _cityController.dispose();
    _bioController.dispose();
    _hobbiesController.dispose();
    _photoUrlController.dispose();
    _spouseMinAgeController.dispose();
    _spouseMaxAgeController.dispose();
    super.dispose();
  }

  String get _cleanBaseUrl {
    final trimmed = widget.apiBaseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Future<void> _submitOnboarding() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final rawMin = int.tryParse(_spouseMinAgeController.text.trim()) ?? 18;
    final rawMax = int.tryParse(_spouseMaxAgeController.text.trim()) ?? 35;
    final safeMin = rawMin < 18 ? 18 : rawMin;
    final safeMax = rawMax < safeMin ? safeMin : rawMax;

    final payload = {
      'fullName': _fullNameController.text.trim(),
      'gender': _gender,
      'age': int.tryParse(_ageController.text.trim()),
      'country': _countryController.text.trim(),
      'city': _cityController.text.trim(),
      'bio': _bioController.text.trim(),
      'hobbies': _hobbiesController.text.trim(),
      'photoUrl': _photoUrlController.text.trim(),
      'preferences': {
        'minAge': safeMin,
        'maxAge': safeMax,
        'religiosity': _spouseReligiosity,
        'madhab': _spouseMadhab,
      },
    };

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = (prefs.getString('auth_token') ??
              prefs.getString('halalmate_token') ??
              '')
          .trim();
      await prefs.setString('halalmate_onboarding_profile', jsonEncode(payload));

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
      } catch (_) {
        // Keep local onboarding profile saved even if offline
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile setup completed successfully!')),
      );

      if (widget.onCompleted != null) {
        widget.onCompleted!();
        return;
      }

      try {
        Navigator.pushReplacementNamed(context, '/home');
      } catch (_) {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(payload);
        }
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _nextStep() {
    if (_isSubmitting) return;
    if (_currentStep < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _submitOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Setup Profile (Step ${_currentStep + 1} of 3)',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  _pageController.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
              )
            : null,
      ),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (index) => setState(() => _currentStep = index),
        children: [
          _buildStep1(),
          _buildStep2(),
          _buildStep3(),
        ],
      ),
    );
  }

  Widget _buildStep1() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: ListView(
        children: [
          const Text(
            'Personal Information',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E6B50),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _fullNameController,
            decoration: InputDecoration(
              labelText: 'Full Name',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _gender == 'female' ? 'female' : 'male',
            decoration: InputDecoration(
              labelText: 'Gender',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            items: const [
              DropdownMenuItem(value: 'male', child: Text('Male')),
              DropdownMenuItem(value: 'female', child: Text('Female')),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _gender = val);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ageController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Age',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _countryController,
            decoration: InputDecoration(
              labelText: 'Country',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _cityController,
            decoration: InputDecoration(
              labelText: 'City / State',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _photoUrlController,
            decoration: InputDecoration(
              labelText: 'Profile Photo URL',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0E6B50),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(14),
            ),
            onPressed: _nextStep,
            child: const Text(
              'Next: Bio & Hobbies',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: ListView(
        children: [
          const Text(
            'About You & Hobbies',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E6B50),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _bioController,
            maxLines: 4,
            decoration: InputDecoration(
              labelText:
                  'Short Bio (Tell potential spouses about your deen & goals)',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _hobbiesController,
            decoration: InputDecoration(
              labelText: 'Hobbies (e.g., Reading, Traveling, Quran Study)',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0E6B50),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(14),
            ),
            onPressed: _nextStep,
            child: const Text(
              'Next: Spouse Criteria',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3() {
    final safeReligiosity = _religiosityOptions.contains(_spouseReligiosity)
        ? _spouseReligiosity
        : _religiosityOptions.first;
    final safeMadhab = _madhabOptions.contains(_spouseMadhab)
        ? _spouseMadhab
        : _madhabOptions.first;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: ListView(
        children: [
          const Text(
            'Spouse Preferences',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E6B50),
            ),
          ),
          const Text(
            'Define the qualities you are looking for in a partner.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _spouseMinAgeController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Min Age',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _spouseMaxAgeController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Max Age',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: safeReligiosity,
            decoration: InputDecoration(
              labelText: 'Preferred Religiosity Level',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            items: _religiosityOptions
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _spouseReligiosity = val);
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: safeMadhab,
            decoration: InputDecoration(
              labelText: 'Preferred Madhab / Methodology',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            items: _madhabOptions
                .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _spouseMadhab = val);
            },
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0E6B50),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(14),
            ),
            onPressed: _isSubmitting ? null : _nextStep,
            child: _isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5),
                  )
                : const Text(
                    'Complete Profile Setup',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
    );
  }
}