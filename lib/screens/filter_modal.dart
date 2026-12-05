import 'package:flutter/material.dart';

class FilterCriteria {
  final RangeValues ageRange;
  final String country;
  final String madhab;
  final String religiosity;
  final String language;

  const FilterCriteria({
    this.ageRange = const RangeValues(18, 70),
    this.country = 'All Countries',
    this.madhab = 'All',
    this.religiosity = 'All',
    this.language = 'All',
  });

  FilterCriteria copyWith({
    RangeValues? ageRange,
    String? country,
    String? madhab,
    String? religiosity,
    String? language,
  }) {
    return FilterCriteria(
      ageRange: ageRange ?? this.ageRange,
      country: country ?? this.country,
      madhab: madhab ?? this.madhab,
      religiosity: religiosity ?? this.religiosity,
      language: language ?? this.language,
    );
  }
}

class FilterModal extends StatefulWidget {
  final FilterCriteria initialCriteria;

  const FilterModal({
    super.key,
    this.initialCriteria = const FilterCriteria(),
  });

  @override
  State<FilterModal> createState() => _FilterModalState();
}

class _FilterModalState extends State<FilterModal> {
  late RangeValues _ageRange;
  late String _selectedCountry;
  late String _selectedMadhab;
  late String _selectedReligiosity;
  late String _selectedLanguage;

  static const List<String> _countries = [
    'All Countries',
    'Nigeria',
    'Saudi Arabia',
    'United Kingdom',
    'United States',
    'UAE',
    'United Arab Emirates',
    'Egypt',
    'Türkiye',
    'Malaysia',
  ];

  static const List<String> _madhabs = [
    'All',
    'Sunni / Salafi',
    'Sunni / Maliki',
    'Sunni / Hanafi',
    "Sunni / Shafi'i",
    'Shia',
  ];

  static const List<String> _religiosityLevels = [
    'All',
    'Very Practicing',
    'Practicing Daily Prayers & Hijab',
    'Moderately Practicing',
  ];

  static const List<String> _languages = [
    'All',
    'English',
    'Arabic',
    'French',
    'Hausa',
    'Urdu',
    'Indonesian',
    'Turkish',
  ];

  String _canonicalCountry(String raw) {
    final trimmed = raw.trim();
    if (trimmed.toUpperCase() == 'UAE') return 'United Arab Emirates';
    return trimmed;
  }

  String _matchOption(List<String> options, String value, String fallback) {
    final normVal = value.replaceAll('’', "'").trim().toLowerCase();
    for (final opt in options) {
      if (opt.replaceAll('’', "'").trim().toLowerCase() == normVal) {
        return opt;
      }
    }
    return fallback;
  }

  @override
  void initState() {
    super.initState();
    _ageRange = widget.initialCriteria.ageRange;
    _selectedCountry = _matchOption(
      _countries,
      _canonicalCountry(widget.initialCriteria.country),
      'All Countries',
    );
    _selectedMadhab =
        _matchOption(_madhabs, widget.initialCriteria.madhab, 'All');
    _selectedReligiosity = _matchOption(
        _religiosityLevels, widget.initialCriteria.religiosity, 'All');
    _selectedLanguage =
        _matchOption(_languages, widget.initialCriteria.language, 'All');
  }

  void _resetFilters() {
    setState(() {
      _ageRange = const RangeValues(18, 70);
      _selectedCountry = 'All Countries';
      _selectedMadhab = 'All';
      _selectedReligiosity = 'All';
      _selectedLanguage = 'All';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      height: MediaQuery.of(context).size.height * 0.8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filter Halal Spouses',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0E6B50),
                ),
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: _resetFilters,
                    child: const Text(
                      'Reset',
                      style: TextStyle(color: Color(0xFF0E6B50)),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: ListView(
              children: [
                Text(
                  'Age Range (${_ageRange.start.round()} - ${_ageRange.end.round()} yrs)',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                RangeSlider(
                  values: _ageRange,
                  min: 18,
                  max: 70,
                  divisions: 52,
                  labels: RangeLabels(
                    _ageRange.start.round().toString(),
                    _ageRange.end.round().toString(),
                  ),
                  activeColor: const Color(0xFF0E6B50),
                  onChanged: (values) => setState(() => _ageRange = values),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Country / Region',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedCountry,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _countries
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCountry = val);
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Sect / Madhab',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedMadhab,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _madhabs
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedMadhab = val);
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Religiosity Level',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedReligiosity,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _religiosityLevels
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedReligiosity = val);
                    }
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Spoken Language',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedLanguage,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _languages
                      .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedLanguage = val);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0E6B50),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.pop(
                  context,
                  FilterCriteria(
                    ageRange: _ageRange,
                    country: _canonicalCountry(_selectedCountry),
                    madhab: _selectedMadhab,
                    religiosity: _selectedReligiosity,
                    language: _selectedLanguage,
                  ),
                );
              },
              child: const Text(
                'Apply Filters',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}