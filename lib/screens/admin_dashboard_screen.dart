import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminDashboardScreen extends StatefulWidget {
  final String apiBaseUrl;
  final String? bearerToken;

  const AdminDashboardScreen({
    super.key,
    this.apiBaseUrl = 'https://ayax-halallink-backend.onrender.com',
    this.bearerToken,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedSection = 0; // 0: Users, 1: Withdrawals, 2: Notifications, 3: Chats & Posts, 4: Moderation
  String _userSearchQuery = '';
  String _userStatusFilter = 'all';
  String _withdrawalFilter = 'all';
  bool _isSyncing = false;
  String? _activeToken;

  final List> _users = [
    {
      'id': 'usr-1',
      'name': 'Fatima Al-Mansoor',
      'username': '@fatima_m',
      'email': 'fatima@gmail.com',
      'phone': '+966 50 412 8891',
      'country': 'Saudi Arabia',
      'bio': 'Modest fashion curator & HalalMate community mentor.',
      'points': 1450,
      'status': 'Active',
      'joined': '2026-08-14',
      'bankName': 'Al Rajhi Bank',
      'accountNumber': 'SA4480000123608010167519',
    },
    {
      'id': 'usr-2',
      'name': 'Ibrahim Al-Amin',
      'username': '@ibrahim_amin',
      'email': 'ibrahim@gmail.com',
      'phone': '+234 803 551 9021',
      'country': 'Nigeria',
      'bio': 'Software engineer & Halal trade entrepreneur in Kano.',
      'points': 820,
      'status': 'Active',
      'joined': '2026-09-02',
      'bankName': 'GTBank Nigeria',
      'accountNumber': '0129485761',
    },
    {
      'id': 'usr-3',
      'name': 'Tariq Mansoor',
      'username': '@tariq_m',
      'email': 'tariq@gmail.com',
      'phone': '+971 55 819 3320',
      'country': 'UAE',
      'bio': 'Community member under moderation review.',
      'points': 50,
      'status': 'Suspended',
      'joined': '2026-10-11',
      'bankName': 'Emirates NBD',
      'accountNumber': 'AE070331234567890123456',
    },
  ];

  final List> _withdrawals = [
    {
      'id': 'wd-101',
      'userId': 'usr-2',
      'userName': 'Ibrahim Al-Amin',
      'userHandle': '@ibrahim_amin',
      'amountUsd': 120,
      'pointsRedeemed': 12000,
      'bankName': 'GTBank Nigeria',
      'accountHolder': 'Ibrahim Al-Amin',
      'accountNumber': '0129485761',
      'requestedAt': '2026-12-04 08:45 AM',
      'status': 'Pending',
      'paidAt': null,
      'txRef': null,
    },
    {
      'id': 'wd-102',
      'userId': 'usr-1',
      'userName': 'Fatima Al-Mansoor',
      'userHandle': '@fatima_m',
      'amountUsd': 250,
      'pointsRedeemed': 25000,
      'bankName': 'Al Rajhi Bank',
      'accountHolder': 'Fatima Al-Mansoor',
      'accountNumber': 'SA4480000123608010167519',
      'requestedAt': '2026-12-03 04:20 PM',
      'status': 'Pending',
      'paidAt': null,
      'txRef': null,
    },
  ];

  final List> _notificationsLog = [];

  final List> _reports = [
    {
      'id': 'rep-1',
      'userId': 'usr-3',
      'reportedUser': 'Tariq Mansoor',
      'reportedHandle': '@tariq_m',
      'category': 'Inappropriate Behavior',
      'reportedBy': 'Amina Bello',
      'date': 'Nov 13, 2026',
      'reason': 'Sent disrespectful messages ignoring Halal boundaries.',
      'status': 'Pending',
    },
  ];

  final List> _chatThreads = [
    {
      'partnerHandle': '@amina_yusuf',
      'messages': [
        {
          'sender': '@member',
          'recipient': '@amina_yusuf',
          'text': 'Assalamu Alaikum! Checking availability for Halal trade mentorship.',
          'pointsDeducted': 10,
          'time': '09:15 AM',
        },
      ],
    },
  ];

  final List> _posts = [
    {
      'id': 'post-1',
      'author': 'Ibrahim Al-Amin',
      'handle': '@ibrahim_amin',
      'category': 'Trade',
      'time': 'Today',
      'content': 'Halal sourcing & cross-border logistics between Kano and Gulf markets.',
      'likes': 24,
      'comments': 5,
    },
  ];

  int _selectedThreadIndex = 0;

  @override
  void initState() {
    super.initState();
    _activeToken = widget.bearerToken;
    _syncBackendAdminData(silent: true);
  }

  Map<String, String> _headers() {
    final h = <String, String>{'Content-Type': 'application/json'};
    if (_activeToken != null && _activeToken!.trim().isNotEmpty) {
      h['Authorization'] = 'Bearer ${_activeToken!.trim()}';
    }
    return h;
  }

  Future<void> _syncBackendAdminData({bool silent = false}) async {
    if (_activeToken == null || _activeToken!.trim().isEmpty) {
      if (!silent) _showToast('Using local preview state (no Bearer token set).');
      return;
    }

    setState(() => _isSyncing = true);
    try {
      final base = widget.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      final usersRes = await http.get(Uri.parse('$base/api/admin/users'), headers: _headers());

      if (usersRes.statusCode == 200) {
        final decoded = jsonDecode(usersRes.body);
        final rawUsers = (decoded is Map && decoded['users'] is List)
            ? decoded['users'] as List
            : (decoded is List ? decoded : []);

        if (rawUsers.isNotEmpty) {
          final parsedUsers = rawUsers.map>((u) {
            final map = Map<String, dynamic>.from(u as Map);
            final suspended = map['is_suspended'] == true || map['status'] == 'Suspended';
            return {
              'id': '${map['id'] ?? map['user_id'] ?? ''}',
              'name': '${map['full_name'] ?? map['name'] ?? 'Member'}',
              'username': '${map['username'] ?? '@member'}',
              'email': '${map['email'] ?? ''}',
              'phone': '${map['phone_number'] ?? map['phone'] ?? ''}',
              'country': '${map['country'] ?? 'Nigeria'}',
              'bio': '${map['bio'] ?? ''}',
              'points': int.tryParse('${map['points_balance'] ?? map['points'] ?? 0}') ?? 0,
              'status': suspended ? 'Suspended' : 'Active',
              'joined': '${map['created_at'] ?? map['joined'] ?? ''}',
              'bankName': '${map['bank_name'] ?? map['bankName'] ?? 'N/A'}',
              'accountNumber': '${map['account_number'] ?? map['accountNumber'] ?? 'N/A'}',
            };
          }).toList();

          setState(() {
            _users
              ..clear()
              ..addAll(parsedUsers);
          });
        }
      }

      final bootRes = await http.get(
        Uri.parse('$base/api/admin/history/bootstrap'),
        headers: _headers(),
      );
      if (bootRes.statusCode == 200) {
        final boot = jsonDecode(bootRes.body);
        if (boot is Map) {
          setState(() {
            if (boot['posts'] is List && (boot['posts'] as List).isNotEmpty) {
              _posts
                ..clear()
                ..addAll((boot['posts'] as List).map((e) => Map<String, dynamic>.from(e as Map)));
            }
            if (boot['withdrawals'] is List && (boot['withdrawals'] as List).isNotEmpty) {
              _withdrawals
                ..clear()
                ..addAll((boot['withdrawals'] as List).map((e) => Map<String, dynamic>.from(e as Map)));
            }
            if (boot['notifications'] is List && (boot['notifications'] as List).isNotEmpty) {
              _notificationsLog
                ..clear()
                ..addAll((boot['notifications'] as List).map((e) => Map<String, dynamic>.from(e as Map)));
            }
          });
        }
      }

      if (!silent) _showToast('Synced with HalalMate backend API');
    } catch (e) {
      if (!silent) _showToast('Backend sync fallback active: $e');
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _apiPost(String path, Map<String, dynamic> body) async {
    if (_activeToken == null || _activeToken!.trim().isEmpty) return;
    try {
      final base = widget.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      await http.post(
        Uri.parse('$base$path'),
        headers: _headers(),
        body: jsonEncode(body),
      );
    } catch (_) {}
  }

  Future<void> _apiPut(String path, Map<String, dynamic> body) async {
    if (_activeToken == null || _activeToken!.trim().isEmpty) return;
    try {
      final base = widget.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      await http.put(
        Uri.parse('$base$path'),
        headers: _headers(),
        body: jsonEncode(body),
      );
    } catch (_) {}
  }

  void _showToast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  void _pushNotification({
    required String targetUserId,
    required String targetLabel,
    required String title,
    required String type,
    required String message,
  }) {
    setState(() {
      _notificationsLog.insert(0, {
        'id': 'notif-${DateTime.now().millisecondsSinceEpoch}',
        'targetUserId': targetUserId,
        'targetLabel': targetLabel,
        'title': title,
        'type': type,
        'message': message,
        'createdAt': DateTime.now().toString().substring(0, 16),
      });
    });
  }

  void _inspectUserDossier(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Full User Dossier • ${user['name']}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Handle: ${user['username']}'),
              Text('Email: ${user['email']}'),
              Text('Phone: ${user['phone']}'),
              Text('Country: ${user['country']}'),
              Text('Points Balance: ${user['points']} Pts'),
              Text('Status: ${user['status']}'),
              Text('Joined: ${user['joined']}'),
              Text('Bank: ${user['bankName']}'),
              Text('Account #: ${user['accountNumber']}'),
              const SizedBox(height: 8),
              Text('Bio: ${user['bio']}'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  void _grantPointsToUser(Map<String, dynamic> user) {
    final ptsCtrl = TextEditingController(text: '500');
    final reasonCtrl = TextEditingController(text: 'Admin Bonus Reward');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Grant Points to ${user['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ptsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Points to Add', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Reason', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E6B50), foregroundColor: Colors.white),
            onPressed: () async {
              final delta = int.tryParse(ptsCtrl.text.trim()) ?? 0;
              if (delta <= 0) return;
              setState(() {
                user['points'] = (user['points'] as int) + delta;
              });
              await _apiPost('/api/admin/grant-points', {
                'userId': user['id'],
                'points': delta,
                'reason': reasonCtrl.text.trim(),
              });
              _pushNotification(
                targetUserId: '${user['id']}',
                targetLabel: '${user['name']} (${user['username']})',
                title: 'Points Balance Updated by Master Admin',
                type: 'points',
                message: 'Master Admin added +$delta pts (${reasonCtrl.text.trim()}). New balance: ${user['points']} pts.',
              );
              if (!context.mounted) return;
              Navigator.pop(context);
              _showToast('Granted +$delta pts to ${user['name']}');
            },
            child: const Text('Grant Points'),
          ),
        ],
      ),
    );
  }

  void _grantBonusToAllUsers() {
    final ptsCtrl = TextEditingController(text: '250');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Grant Bonus Points to All Users'),
        content: TextField(
          controller: ptsCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Bonus Points per User', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E6B50), foregroundColor: Colors.white),
            onPressed: () async {
              final bonus = int.tryParse(ptsCtrl.text.trim()) ?? 0;
              if (bonus <= 0) return;
              setState(() {
                for (final u in _users) {
                  u['points'] = (u['points'] as int) + bonus;
                }
              });
              for (final u in _users) {
                await _apiPost('/api/admin/grant-points', {
                  'userId': u['id'],
                  'points': bonus,
                  'reason': 'Community Bonus',
                });
              }
              _pushNotification(
                targetUserId: 'ALL_USERS',
                targetLabel: 'All Users',
                title: 'Community Bonus: +$bonus Points',
                type: 'points',
                message: 'Master Admin awarded +$bonus bonus points to all users.',
              );
              if (!context.mounted) return;
              Navigator.pop(context);
              _showToast('Granted +$bonus pts to all ${_users.length} users');
            },
            child: const Text('Send to All'),
          ),
        ],
      ),
    );
  }

  void _toggleSuspendUser(Map<String, dynamic> user) async {
    final nextStatus = user['status'] == 'Suspended' ? 'Active' : 'Suspended';
    final isSuspended = nextStatus == 'Suspended';
    setState(() {
      user['status'] = nextStatus;
    });
    await _apiPut('/api/admin/users/override', {
      'userId': user['id'],
      'isSuspended': isSuspended,
      'is_suspended': isSuspended,
    });
    _pushNotification(
      targetUserId: '${user['id']}',
      targetLabel: '${user['name']} (${user['username']})',
      title: isSuspended ? 'Account Suspended by Admin' : 'Account Suspension Lifted',
      type: 'warning',
      message: isSuspended
          ? 'Your account has been suspended by Master Admin.'
          : 'Your account suspension has been lifted.',
    );
    _showToast('${user['name']} is now $nextStatus');
  }

  void _openAddUserDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final countryCtrl = TextEditingController(text: 'Nigeria');
    final acctCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add / Register User'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: countryCtrl, decoration: const InputDecoration(labelText: 'Country', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: acctCtrl, decoration: const InputDecoration(labelText: 'Account Number', border: OutlineInputBorder())),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E6B50), foregroundColor: Colors.white),
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final cleanHandle = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
              setState(() {
                _users.insert(0, {
                  'id': 'usr-${DateTime.now().millisecondsSinceEpoch}',
                  'name': name,
                  'username': '@$cleanHandle',
                  'email': emailCtrl.text.trim().isEmpty ? '$cleanHandle@gmail.com' : emailCtrl.text.trim(),
                  'phone': '+234 800 000 0000',
                  'country': countryCtrl.text.trim().isEmpty ? 'Nigeria' : countryCtrl.text.trim(),
                  'bio': 'Added directly by Master Admin.',
                  'points': 1000,
                  'status': 'Active',
                  'joined': '2026-12-05',
                  'bankName': 'HalalMate Settlement Bank',
                  'accountNumber': acctCtrl.text.trim().isEmpty ? '0192837465' : acctCtrl.text.trim(),
                });
              });
              Navigator.pop(context);
              _showToast('Added $name');
            },
            child: const Text('Save User'),
          ),
        ],
      ),
    );
  }

  void _confirmPayout(Map<String, dynamic> wd) {
    final refCtrl = TextEditingController(
      text: 'TX-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
    );
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm Payout: \$${wd['amountUsd']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recipient: ${wd['userName']} (${wd['userHandle']})'),
            Text('Bank: ${wd['bankName']}'),
            Text('Account #: ${wd['accountNumber']}'),
            const SizedBox(height: 10),
            TextField(
              controller: refCtrl,
              decoration: const InputDecoration(labelText: 'Transfer Reference', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E6B50), foregroundColor: Colors.white),
            onPressed: () async {
              final paidTime = DateTime.now().toString().substring(0, 16);
              final ref = refCtrl.text.trim();
              setState(() {
                wd['status'] = 'Paid';
                wd['paidAt'] = paidTime;
                wd['txRef'] = ref;
              });
              await _apiPost('/api/admin/payouts/${wd['id']}/paid-alert', {'txRef': ref});
              _pushNotification(
                targetUserId: '${wd['userId']}',
                targetLabel: '${wd['userName']} (${wd['userHandle']})',
                title: 'Payment Sent: \$${wd['amountUsd']} Paid',
                type: 'payment',
                message: 'Withdrawal of \$${wd['amountUsd']} paid to ${wd['bankName']} (${wd['accountNumber']}). Ref: $ref',
              );
              if (!context.mounted) return;
              Navigator.pop(context);
              _showToast('Paid \$${wd['amountUsd']} to ${wd['userName']}');
            },
            child: const Text('Mark Paid & Notify'),
          ),
        ],
      ),
    );
  }

  void _openComposeNotificationDialog({String? presetTargetId}) {
    String selectedTarget = presetTargetId ?? 'ALL_USERS';
    String selectedType = 'system';
    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: const Text('Dispatch Notification'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedTarget,
                  decoration: const InputDecoration(labelText: 'Target Recipient', border: OutlineInputBorder()),
                  items: [
                    const DropdownMenuItem(value: 'ALL_USERS', child: Text('All Users (Broadcast)')),
                    ..._users.map(
                      (u) => DropdownMenuItem(
                        value: '${u['id']}',
                        child: Text('${u['name']} (${u['username']})'),
                      ),
                    ),
                  ],
                  onChanged: (val) => setModalState(() => selectedTarget = val ?? 'ALL_USERS'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(labelText: 'Notification Type', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'payment', child: Text('Payment / Payout Alert')),
                    DropdownMenuItem(value: 'system', child: Text('Official Announcement')),
                    DropdownMenuItem(value: 'points', child: Text('Points / Reward Update')),
                    DropdownMenuItem(value: 'warning', child: Text('Moderation Warning')),
                  ],
                  onChanged: (val) => setModalState(() => selectedType = val ?? 'system'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: msgCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Message Body', border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E6B50), foregroundColor: Colors.white),
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty || msgCtrl.text.trim().isEmpty) return;
                final matched = _users.where((u) => '${u['id']}' == selectedTarget).toList();
                final targetLabel = selectedTarget == 'ALL_USERS'
                    ? 'All Users'
                    : '${matched.first['name']} (${matched.first['username']})';

                _pushNotification(
                  targetUserId: selectedTarget,
                  targetLabel: targetLabel,
                  title: titleCtrl.text.trim(),
                  type: selectedType,
                  message: msgCtrl.text.trim(),
                );
                Navigator.pop(context);
                _showToast('Sent notification to $targetLabel');
              },
              child: const Text('Send Live'),
            ),
          ],
        ),
      ),
    );
  }

  void _logout() {
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final activeUsers = _users.where((u) => u['status'] == 'Active').length;
    final suspendedUsers = _users.where((u) => u['status'] == 'Suspended').length;
    final pendingWd = _withdrawals.where((w) => w['status'] == 'Pending').toList();
    final paidWdTotal = _withdrawals
        .where((w) => w['status'] == 'Paid')
        .fold<int>(0, (sum, item) => sum + ((item['amountUsd'] as num?)?.toInt() ?? 0));

    return Scaffold(
      appBar: AppBar(
        title: const Text('HalalMate • Master Admin Control Center', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Sync Backend',
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.sync),
            onPressed: () => _syncBackendAdminData(),
          ),
          IconButton(
            tooltip: 'Send Notification',
            icon: const Icon(Icons.notifications_active),
            onPressed: () => _openComposeNotificationDialog(),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const UserAccountsDrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF0E6B50)),
              accountName: Text('Abdulrahman Mohammed Ayas', style: TextStyle(fontWeight: FontWeight.bold)),
              accountEmail: Text('mohammedayas1997@gmail.com'),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.admin_panel_settings, color: Color(0xFF0E6B50), size: 36),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.people, color: Color(0xFF0E6B50)),
              title: Text('Manage Users (${_users.length})'),
              selected: _selectedSection == 0,
              onTap: () {
                setState(() => _selectedSection = 0);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.payments, color: Color(0xFF0E6B50)),
              title: Text('Withdrawals & Payouts (${pendingWd.length})'),
              selected: _selectedSection == 1,
              onTap: () {
                setState(() => _selectedSection = 1);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications, color: Color(0xFF0E6B50)),
              title: Text('Notifications (${_notificationsLog.length})'),
              selected: _selectedSection == 2,
              onTap: () {
                setState(() => _selectedSection = 2);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.forum, color: Color(0xFF0E6B50)),
              title: const Text('Chats & Posts Inspector'),
              selected: _selectedSection == 3,
              onTap: () {
                setState(() => _selectedSection = 3);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.shield, color: Color(0xFF0E6B50)),
              title: Text('Moderation Reports (${_reports.where((r) => r['status'] == 'Pending').length})'),
              selected: _selectedSection == 4,
              onTap: () {
                setState(() => _selectedSection = 4);
                Navigator.pop(context);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              onTap: _logout,
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _KpiChip(label: 'Users', value: '${_users.length}', sub: '$activeUsers Active • $suspendedUsers Susp.'),
                _KpiChip(label: 'Pending Payouts', value: '${pendingWd.length}', sub: 'Paid: \$$paidWdTotal'),
                _KpiChip(label: 'Posts', value: '${_posts.length}', sub: 'Threads: ${_chatThreads.length}'),
                _KpiChip(label: 'Alerts Sent', value: '${_notificationsLog.length}', sub: 'Live Sync'),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _SectionTabBtn(label: 'Users', active: _selectedSection == 0, onTap: () => setState(() => _selectedSection = 0)),
                  const SizedBox(width: 8),
                  _SectionTabBtn(label: 'Withdrawals', active: _selectedSection == 1, onTap: () => setState(() => _selectedSection = 1)),
                  const SizedBox(width: 8),
                  _SectionTabBtn(label: 'Notifications', active: _selectedSection == 2, onTap: () => setState(() => _selectedSection = 2)),
                  const SizedBox(width: 8),
                  _SectionTabBtn(label: 'Chats & Posts', active: _selectedSection == 3, onTap: () => setState(() => _selectedSection = 3)),
                  const SizedBox(width: 8),
                  _SectionTabBtn(label: 'Moderation', active: _selectedSection == 4, onTap: () => setState(() => _selectedSection = 4)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(child: _buildCurrentSection()),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentSection() {
    switch (_selectedSection) {
      case 1:
        return _buildWithdrawalsSection();
      case 2:
        return _buildNotificationsSection();
      case 3:
        return _buildChatsAndPostsSection();
      case 4:
        return _buildModerationSection();
      default:
        return _buildUsersSection();
    }
  }

  Widget _buildUsersSection() {
    final filtered = _users.where((u) {
      final matchesStatus = _userStatusFilter == 'all' || u['status'] == _userStatusFilter;
      final q = _userSearchQuery.trim().toLowerCase();
      final hay = '${u['name']} ${u['email']} ${u['username']} ${u['country']} ${u['phone']}'.toLowerCase();
      return matchesStatus && (q.isEmpty || hay.contains(q));
    }).toList();

    return Column(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 220,
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search name, email, handle...',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _userSearchQuery = v),
              ),
            ),
            DropdownButton<String>(
              value: _userStatusFilter,
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All Statuses')),
                DropdownMenuItem(value: 'Active', child: Text('Active')),
                DropdownMenuItem(value: 'Suspended', child: Text('Suspended')),
              ],
              onChanged: (v) => setState(() => _userStatusFilter = v ?? 'all'),
            ),
            ElevatedButton.icon(
              onPressed: _openAddUserDialog,
              icon: const Icon(Icons.person_add, size: 18),
              label: const Text('Add User'),
            ),
            OutlinedButton.icon(
              onPressed: _grantBonusToAllUsers,
              icon: const Icon(Icons.card_giftcard, size: 18),
              label: const Text('Bonus All'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ListView.builder(
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final user = filtered[index];
              final isSuspended = user['status'] == 'Suspended';
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text('${user['name']} (${user['username']})', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    '${user['email']} • ${user['country']}\nPoints: ${user['points']} Pts • Bank: ${user['bankName']} (${user['accountNumber']})\nStatus: ${user['status']}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'dossier') _inspectUserDossier(user);
                      if (value == 'grant') _grantPointsToUser(user);
                      if (value == 'suspend') _toggleSuspendUser(user);
                      if (value == 'notify') _openComposeNotificationDialog(presetTargetId: '${user['id']}');
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'dossier', child: Text('View All Data')),
                      const PopupMenuItem(value: 'grant', child: Text('Grant Points')),
                      PopupMenuItem(
                        value: 'suspend',
                        child: Text(isSuspended ? 'Unsuspend User' : 'Suspend User'),
                      ),
                      const PopupMenuItem(value: 'notify', child: Text('Send Notification')),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWithdrawalsSection() {
    final rows = _withdrawals.where((w) => _withdrawalFilter == 'all' || w['status'] == _withdrawalFilter).toList();
    return Column(
      children: [
        Row(
          children: [
            DropdownButton<String>(
              value: _withdrawalFilter,
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All Requests')),
                DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                DropdownMenuItem(value: 'Paid', child: Text('Paid')),
              ],
              onChanged: (v) => setState(() => _withdrawalFilter = v ?? 'all'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: rows.length,
            itemBuilder: (context, idx) {
              final w = rows[idx];
              final isPending = w['status'] == 'Pending';
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text('${w['userName']} • \$${w['amountUsd']} (${w['status']})', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    'Bank: ${w['bankName']} • Acct #: ${w['accountNumber']}\nRequested: ${w['requestedAt']}${w['txRef'] != null ? ' • Ref: ${w['txRef']}' : ''}',
                  ),
                  isThreeLine: true,
                  trailing: isPending
                      ? ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E6B50), foregroundColor: Colors.white),
                          onPressed: () => _confirmPayout(w),
                          child: const Text('Pay User'),
                        )
                      : const Icon(Icons.check_circle, color: Colors.green),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationsSection() {
    return Column(
      children: [
        ElevatedButton.icon(
          onPressed: () => _openComposeNotificationDialog(),
          icon: const Icon(Icons.send),
          label: const Text('Compose & Send Notification'),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _notificationsLog.isEmpty
              ? const Center(child: Text('No notifications dispatched yet.'))
              : ListView.builder(
                  itemCount: _notificationsLog.length,
                  itemBuilder: (context, idx) {
                    final n = _notificationsLog[idx];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text('${n['title']} → ${n['targetLabel']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${n['message']}\n${n['type']} • ${n['createdAt']}'),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildChatsAndPostsSection() {
    final safeIdx = _selectedThreadIndex < _chatThreads.length ? _selectedThreadIndex : 0;
    final thread = _chatThreads.isNotEmpty ? _chatThreads[safeIdx] : null;
    final msgs = (thread?['messages'] as List?) ?? const [];

    return ListView(
      children: [
        const Text('Chat Threads Inspector', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: List.generate(_chatThreads.length, (i) {
            return ChoiceChip(
              label: Text('${_chatThreads[i]['partnerHandle']}'),
              selected: safeIdx == i,
              onSelected: (_) => setState(() => _selectedThreadIndex = i),
            );
          }),
        ),
        const SizedBox(height: 8),
        ...msgs.map((m) {
          final msg = Map<String, dynamic>.from(m as Map);
          return Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              title: Text('${msg['sender']} → ${msg['recipient']}'),
              subtitle: Text('${msg['text']}\n${msg['time']} • ${msg['pointsDeducted'] ?? 0} pts'),
              isThreeLine: true,
            ),
          );
        }),
        const SizedBox(height: 16),
        const Text('Community Posts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        ..._posts.map((p) {
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${p['author']} (${p['handle']}) • ${p['category']}'),
              subtitle: Text('${p['content']}\nLikes: ${p['likes']} • Comments: ${p['comments']}'),
              isThreeLine: true,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildModerationSection() {
    return ListView.builder(
      itemCount: _reports.length,
      itemBuilder: (context, idx) {
        final rep = _reports[idx];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text('${rep['reportedUser']} (${rep['reportedHandle']}) • ${rep['status']}'),
            subtitle: Text('${rep['category']} • By ${rep['reportedBy']} (${rep['date']})\n${rep['reason']}'),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => setState(() => rep['status'] = 'Dismissed'),
                  child: const Text('Dismiss'),
                ),
                const SizedBox(width: 4),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                  onPressed: () {
                    final targetUser = _users.where((u) => u['username'] == rep['reportedHandle']).toList();
                    if (targetUser.isNotEmpty) {
                      _toggleSuspendUser(targetUser.first);
                    }
                    setState(() => rep['status'] = 'Reviewed');
                  },
                  child: const Text('Suspend'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _KpiChip extends StatelessWidget {
  final String label;
  final String value;
  final String sub;

  const _KpiChip({required this.label, required this.value, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0E6B50))),
          Text(sub, style: const TextStyle(fontSize: 11, color: Colors.black45)),
        ],
      ),
    );
  }
}

class _SectionTabBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SectionTabBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: active,
      selectedColor: const Color(0xFF0E6B50),
      labelStyle: TextStyle(color: active ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
      onSelected: (_) => onTap(),
    );
  }
}