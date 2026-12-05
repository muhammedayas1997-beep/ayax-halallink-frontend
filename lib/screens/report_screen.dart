import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ReportScreen extends StatefulWidget {
  final String reportedUser;
  final String apiBaseUrl;

  const ReportScreen({
    super.key,
    this.reportedUser = 'Community Member',
    this.apiBaseUrl = const String.fromEnvironment(
      'HALALMATE_API_URL',
      defaultValue: 'https://halalmate-backend.onrender.com',
    ),
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const List<String> _reasons = [
    'Inappropriate Behavior',
    'Fake Profile / Catfishing',
    'Harassment or Disrespect',
    'Not Halal Compliant',
    'Spam or Scam',
  ];

  final TextEditingController _detailsController = TextEditingController();
  String _selectedReason = _reasons.first;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  String get _cleanBaseUrl {
    final trimmed = widget.apiBaseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Future<void> _submitReport() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final safeReason =
        _reasons.contains(_selectedReason) ? _selectedReason : _reasons.first;

    final reportPayload = {
      'id': 'report-${DateTime.now().millisecondsSinceEpoch}',
      'reportedUser': widget.reportedUser.trim().isEmpty
          ? 'Community Member'
          : widget.reportedUser.trim(),
      'reason': safeReason,
      'details': _detailsController.text.trim().isEmpty
          ? 'Submitted via safety report form.'
          : _detailsController.text.trim(),
    };

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = (prefs.getString('auth_token') ??
              prefs.getString('halalmate_token') ??
              '')
          .trim();

      List<dynamic> existingReports = [];
      final rawReports = prefs.getString('halalmate_reports');
      if (rawReports != null && rawReports.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawReports);
          if (decoded is List) existingReports = decoded;
        } catch (_) {}
      }
      existingReports.insert(0, reportPayload);
      await prefs.setString('halalmate_reports', jsonEncode(existingReports));

      try {
        await http
            .post(
              Uri.parse('$_cleanBaseUrl/api/reports'),
              headers: {
                'Content-Type': 'application/json',
                if (token.isNotEmpty) 'Authorization': 'Bearer $token',
              },
              body: jsonEncode(reportPayload),
            )
            .timeout(const Duration(seconds: 15));
      } catch (_) {}

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Report submitted. Thank you for keeping HalalMate safe.'),
        ),
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(reportPayload);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetName = widget.reportedUser.trim().isEmpty
        ? 'Community Member'
        : widget.reportedUser.trim();
    final headingText = targetName == 'Community Member'
        ? 'Report User'
        : 'Report $targetName';
    final dropdownValue =
        _reasons.contains(_selectedReason) ? _selectedReason : _reasons.first;

    return Scaffold(
      backgroundColor: Colors.black.withOpacity(0.6),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headingText,
                  style: const TextStyle(
                    color: Color(0xFF0E6B50),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Select a reason for reporting this user:',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: dropdownValue,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _reasons
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedReason = val);
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _detailsController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Additional Details (Optional)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE2E8F0),
                          foregroundColor: const Color(0xFF334155),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isSubmitting
                            ? null
                            : () {
                                if (Navigator.of(context).canPop()) {
                                  Navigator.of(context).pop();
                                }
                              },
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isSubmitting ? null : _submitReport,
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Submit Report',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}