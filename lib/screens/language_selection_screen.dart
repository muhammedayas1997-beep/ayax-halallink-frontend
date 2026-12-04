import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';

class LanguageModel {
  final String code;
  final String name;
  final String nativeName;
  final bool isRtl;

  const LanguageModel({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.isRtl,
  });
}

class LanguageSelectionScreen extends StatefulWidget {
  final VoidCallback? onContinue;

  const LanguageSelectionScreen({
    super.key,
    this.onContinue,
  });

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  String _selectedCode = 'ha';
  String _searchQuery = '';
  bool _isLoadingPrefs = true;

  static const List<LanguageModel> _languages = [
    LanguageModel(code: 'ha', name: 'Hausa', nativeName: 'Hausa', isRtl: false),
    LanguageModel(code: 'en', name: 'English', nativeName: 'English', isRtl: false),
    LanguageModel(code: 'ar', name: 'Arabic', nativeName: 'العربية', isRtl: true),
    LanguageModel(code: 'fr', name: 'French', nativeName: 'Français', isRtl: false),
    LanguageModel(code: 'ur', name: 'Urdu', nativeName: 'اردو', isRtl: true),
    LanguageModel(code: 'tr', name: 'Turkish', nativeName: 'Türkçe', isRtl: false),
    LanguageModel(code: 'es', name: 'Spanish', nativeName: 'Español', isRtl: false),
    LanguageModel(code: 'pt', name: 'Portuguese', nativeName: 'Português', isRtl: false),
    LanguageModel(code: 'sw', name: 'Swahili', nativeName: 'Kiswahili', isRtl: false),
    LanguageModel(code: 'yo', name: 'Yoruba', nativeName: 'Yorùbá', isRtl: false),
    LanguageModel(code: 'ig', name: 'Igbo', nativeName: 'Ìgbò', isRtl: false),
    LanguageModel(code: 'id', name: 'Indonesian', nativeName: 'Bahasa Indonesia', isRtl: false),
    LanguageModel(code: 'ms', name: 'Malay', nativeName: 'Bahasa Melayu', isRtl: false),
    LanguageModel(code: 'bn', name: 'Bengali', nativeName: 'বাংলা', isRtl: false),
    LanguageModel(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी', isRtl: false),
    LanguageModel(code: 'fa', name: 'Persian', nativeName: 'فارسی', isRtl: true),
    LanguageModel(code: 'ru', name: 'Russian', nativeName: 'Русский', isRtl: false),
    LanguageModel(code: 'de', name: 'German', nativeName: 'Deutsch', isRtl: false),
    LanguageModel(code: 'zh', name: 'Chinese', nativeName: '中文', isRtl: false),
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedLanguage();
  }

  Future<void> _loadSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('selected_language');
      if (saved != null && saved.trim().isNotEmpty && mounted) {
        final exists = _languages.any((l) => l.code == saved.trim());
        if (exists) {
          setState(() => _selectedCode = saved.trim());
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingPrefs = false);
      }
    }
  }

  LanguageModel get _selectedLanguage {
    return _languages.firstWhere(
      (l) => l.code == _selectedCode,
      orElse: () => _languages.first,
    );
  }

  Future<void> _applyLanguage(LanguageModel lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_language', lang.code);
    await prefs.setString('selected_language_name', lang.name);
    await prefs.setBool('selected_language_rtl', lang.isRtl);

    if (!mounted) return;
    setState(() {
      _selectedCode = lang.code;
    });

    AyaxHalalLinkApp.setLocale(context, Locale(lang.code));
  }

  Future<void> _handleContinue() async {
    await _applyLanguage(_selectedLanguage);
    if (!mounted) return;

    if (widget.onContinue != null) {
      widget.onContinue!();
      return;
    }

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(_selectedLanguage);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Language set to ${_selectedLanguage.name}.'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.trim().toLowerCase();
    final filteredLanguages = _languages.where((lang) {
      if (q.isEmpty) return true;
      return lang.name.toLowerCase().contains(q) ||
          lang.nativeName.toLowerCase().contains(q) ||
          lang.code.toLowerCase().contains(q);
    }).toList();

    return Directionality(
      textDirection:
          _selectedLanguage.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Ayax HalalLink',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select Your Preferred Language',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: InputDecoration(
                  hintText: 'Search language (e.g. Hausa, Arabic, French, Urdu)...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _isLoadingPrefs
                    ? const Center(child: CircularProgressIndicator())
                    : filteredLanguages.isEmpty
                        ? const Center(
                            child: Text('No matching language found.'),
                          )
                        : ListView.separated(
                            itemCount: filteredLanguages.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final lang = filteredLanguages[index];
                              final isSelected = lang.code == _selectedCode;

                              return ListTile(
                                title: Text(
                                  lang.nativeName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(lang.name),
                                trailing: isSelected
                                    ? const Icon(
                                        Icons.check_circle,
                                        color: Color(0xFF0E6B50),
                                      )
                                    : const Icon(
                                        Icons.circle_outlined,
                                        color: Colors.grey,
                                      ),
                                onTap: () => _applyLanguage(lang),
                              );
                            },
                          ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0E6B50),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _handleContinue,
                  child: const Text(
                    'Continue',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}