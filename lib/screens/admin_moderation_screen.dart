import 'package:flutter/material.dart';

class AdminModerationScreen extends StatefulWidget {
  const AdminModerationScreen({super.key});

  @override
  State<AdminModerationScreen> createState() => _AdminModerationScreenState();
}

class _AdminModerationScreenState extends State<AdminModerationScreen> {
  final List> _reports = [
    {
      'id': 'report-101',
      'reportedUser': 'Tariq Mansoor (@tariq_mansoor)',
      'reason': 'Inappropriate Behavior',
      'reporter': 'Amina Bello',
      'date': 'Nov 13, 2026',
      'details': 'Sent disrespectful messages ignoring Halal boundaries.',
      'suspended': false,
    },
    {
      'id': 'report-102',
      'reportedUser': 'Fake Profile Example',
      'reason': 'Fake Profile / Catfishing',
      'reporter': 'Fatima Al-Mansoor',
      'date': 'Nov 12, 2026',
      'details': 'Using stolen celebrity photos.',
      'suspended': false,
    },
  ];

  void _dismissReport(String id) {
    setState(() {
      _reports.removeWhere((r) => r['id'] == id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report dismissed and archived.')),
    );
  }

  void _toggleSuspendReport(String id) {
    final index = _reports.indexWhere((r) => r['id'] == id);
    if (index == -1) return;

    final bool nextSuspended = !(_reports[index]['suspended'] == true);
    setState(() {
      _reports[index]['suspended'] = nextSuspended;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nextSuspended
              ? 'User has been suspended.'
              : 'User suspension lifted.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ayax HalalLink • Admin Moderation',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
        actions: [
          TextButton.icon(
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/feed');
              }
            },
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 18),
            label: const Text(
              'Back to Feed',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Text('🛡️', style: TextStyle(fontSize: 30)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Moderation Control Center',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFFB91C1C),
                              ),
                            ),
                            const SizedBox(height: 2),
                            RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF334155),
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'Pending Reports requiring review: ',
                                  ),
                                  TextSpan(
                                    text: '${_reports.length}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Community Reports Queue',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E6B50),
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: _reports.isEmpty
                      ? Container(
                          width: double.infinity,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(40),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Text(
                            'No pending reports. All clear, Alhamdulillah!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 15,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _reports.length,
                          itemBuilder: (context, index) {
                            final report = _reports[index];
                            final String id = report['id'].toString();
                            final bool isSuspended = report['suspended'] == true;
                            final String detailsText =
                                (report['details'] ?? '').toString().trim().isEmpty
                                    ? 'No extra details provided.'
                                    : report['details'].toString();

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(20.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Reported: ${report['reportedUser']}',
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFFB91C1C),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSuspended
                                                ? const Color(0xFFFEE2E2)
                                                : const Color(0xFFFEF3C7),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            report['reason'].toString(),
                                            style: TextStyle(
                                              color: isSuspended
                                                  ? const Color(0xFF991B1B)
                                                  : const Color(0xFF92400E),
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Reported by: ${report['reporter']} on ${report['date']}',
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 13,
                                      ),
                                    ),
                                    const Divider(
                                      height: 20,
                                      color: Color(0xFFE2E8F0),
                                    ),
                                    Text(
                                      '"$detailsText"',
                                      style: const TextStyle(
                                        fontStyle: FontStyle.italic,
                                        color: Color(0xFF334155),
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                const Color(0xFF334155),
                                            side: const BorderSide(
                                              color: Color(0xFFCBD5E1),
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                          onPressed: () => _dismissReport(id),
                                          child: const Text('Dismiss'),
                                        ),
                                        const SizedBox(width: 12),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: isSuspended
                                                ? const Color(0xFF16A34A)
                                                : const Color(0xFFDC2626),
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                          onPressed: () =>
                                              _toggleSuspendReport(id),
                                          child: Text(
                                            isSuspended
                                                ? 'Lift Suspension'
                                                : 'Suspend User',
                                          ),
                                        ),
                                      ],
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
        ),
      ),
    );
  }
}