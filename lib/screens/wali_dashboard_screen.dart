import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class WaliDashboardScreen extends StatefulWidget {
  final String guardianName;
  final String wardName;
  final String apiBaseUrl;
  final String? authToken;

  const WaliDashboardScreen({
    super.key,
    required this.guardianName,
    required this.wardName,
    this.apiBaseUrl = 'https://ayax-halallink-backend.onrender.com',
    this.authToken,
  });

  @override
  State<WaliDashboardScreen> createState() => _WaliDashboardScreenState();
}

class _WaliDashboardScreenState extends State<WaliDashboardScreen> {
  final List> _monitoredMatches = [
    {
      'matchId': 201,
      'suitorName': 'Ibrahim Al-Amin',
      'suitorAge': 28,
      'suitorProfession': 'Civil Engineer',
      'suitorCountry': 'United Kingdom',
      'matchDate': 'Nov 10, 2026',
      'status': 'Active Chaperoned Discussion',
      'lastMessage':
          'I would love to arrange a formal meeting with you and your family.',
      'safetyScore': '100% Halal Compliant',
    },
    {
      'matchId': 202,
      'suitorName': 'Tariq Mansoor',
      'suitorAge': 30,
      'suitorProfession': 'Data Architect',
      'suitorCountry': 'Saudi Arabia',
      'matchDate': 'Nov 05, 2026',
      'status': 'Pending Wali Approval',
      'lastMessage':
          'Assalamu Alaikum uncle, I am writing to formally express my marriage intent.',
      'safetyScore': '100% Halal Compliant',
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchMonitoredMatches();
  }

  Map<String, String> _headers() {
    final token = widget.authToken?.trim() ?? '';
    return <String, String>{
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<void> _fetchMonitoredMatches() async {
    try {
      final base = widget.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      final res = await http.get(
        Uri.parse('$base/api/wali/matches'),
        headers: _headers(),
      );
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final list = decoded is List
            ? decoded
            : (decoded is Map && decoded['matches'] is List
                ? decoded['matches'] as List
                : const []);
        if (list.isNotEmpty && mounted) {
          setState(() {
            _monitoredMatches
              ..clear()
              ..addAll(list.map((e) => Map<String, dynamic>.from(e as Map)));
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _updateMatchStatus(
      int matchId, String newStatus, String snackMessage) async {
    setState(() {
      for (final match in _monitoredMatches) {
        if (match['matchId'] == matchId) {
          match['status'] = newStatus;
          break;
        }
      }
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(snackMessage)),
    );

    try {
      final base = widget.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      await http.post(
        Uri.parse('$base/api/wali/matches/$matchId/decision'),
        headers: _headers(),
        body: jsonEncode({'status': newStatus}),
      );
    } catch (_) {}
  }

  void _openConversationTranscript(Map<String, dynamic> match) {
    final rawId = match['matchId'];
    final matchId = rawId is int ? rawId : int.tryParse(rawId.toString()) ?? 0;
    final suitorName = (match['suitorName'] ?? 'Suitor').toString();
    final lastMessage = (match['lastMessage'] ?? '').toString();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Transcript: ${widget.wardName} &$suitorName',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0E6B50),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            const Text(
              'Wali Chaperone Notice: All messages are scanned by AI for respectful dialogue.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: [
                  _buildTranscriptBubble(
                    widget.wardName,
                    'Wa Alaikum Assalam. Thank you for reaching out.',
                    true,
                  ),
                  _buildTranscriptBubble(suitorName, lastMessage, false),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.block),
                    label: const Text('Intervene / End Match'),
                    onPressed: () {
                      Navigator.pop(context);
                      _updateMatchStatus(
                        matchId,
                        'Ended by Wali',
                        'Match intervention recorded. Ward notified.',
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0E6B50),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Approve Suitor'),
                    onPressed: () {
                      Navigator.pop(context);
                      _updateMatchStatus(
                        matchId,
                        'Approved by Wali',
                        'Suitor officially approved by Wali.',
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTranscriptBubble(String sender, String text, bool isWard) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isWard ? const Color(0xFFE8F5E9) : Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sender,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: isWard ? const Color(0xFF0E6B50) : Colors.grey[700],
            ),
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'HalalMate • Wali Portal',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0E6B50).withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF0E6B50).withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.security,
                    color: Color(0xFF0E6B50),
                    size: 36,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Guardian: ${widget.guardianName}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Monitoring Ward: ${widget.wardName}',
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Monitored Suitor Proposals',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E6B50),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: _monitoredMatches.length,
                itemBuilder: (context, index) {
                  final match = _monitoredMatches[index];
                  return Card(
                    elevation: 3,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                match['suitorName'].toString(),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD4AF37)
                                      .withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  match['status'].toString(),
                                  style: const TextStyle(
                                    color: Color(0xFF8C7323),
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${match['suitorProfession']} • ${match['suitorCountry']} (${match['suitorAge']} yrs)',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                          const Divider(height: 16),
                          Text(
                            'Latest: "${match['lastMessage']}"',
                            style: const TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0E6B50),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.visibility, size: 18),
                              label: const Text('Review Chaperoned Transcript'),
                              onPressed: () =>
                                  _openConversationTranscript(match),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),