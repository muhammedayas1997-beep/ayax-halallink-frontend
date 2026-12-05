import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class WalletScreen extends StatefulWidget {
  final String apiBaseUrl;

  const WalletScreen({
    super.key,
    this.apiBaseUrl = const String.fromEnvironment(
      'HALALMATE_API_URL',
      defaultValue: 'https://halalmate-backend.onrender.com',
    ),
  });

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final TextEditingController _pointsController = TextEditingController();
  final TextEditingController _accountNumberController = TextEditingController();
  final TextEditingController _accountNameController = TextEditingController();
  final TextEditingController _bankNameController = TextEditingController();
  final TextEditingController _routingNumberController = TextEditingController();

  static const Map<String, double> _ratePer100Pts = {
    'NGN': 1000.0,
    'USD': 1.0,
    'EUR': 0.92,
    'GBP': 0.79,
    'KES': 129.0,
    'GHS': 15.5,
    'CAD': 1.38,
  };

  String _selectedCurrency = 'NGN';
  int _currentPointsBalance = 150000;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSavedState();
    _syncLiveBalance();
  }

  @override
  void dispose() {
    _pointsController.dispose();
    _accountNumberController.dispose();
    _accountNameController.dispose();
    _bankNameController.dispose();
    _routingNumberController.dispose();
    super.dispose();
  }

  String get _cleanBaseUrl {
    final trimmed = widget.apiBaseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  String _formatInt(int value) {
    final neg = value < 0;
    final digits = value.abs().toString();
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return neg ? '-${buf.toString()}' : buf.toString();
  }

  Future<String> _readToken(SharedPreferences prefs) async {
    return (prefs.getString('auth_token') ??
            prefs.getString('halalmate_token') ??
            '')
        .trim();
  }

  Future<void> _loadSavedState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedPts =
          prefs.getInt('halalmate_points_balance') ?? prefs.getInt('halalmate_live_points');
      final savedCurr = (prefs.getString('halalmate_currency') ?? '').toUpperCase();

      Map<String, dynamic>? savedAcc;
      final rawAcc = prefs.getString('halalmate_payout_account');
      if (rawAcc != null && rawAcc.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawAcc);
          if (decoded is Map<String, dynamic>) savedAcc = decoded;
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        if (savedPts != null && savedPts >= 0) {
          _currentPointsBalance = savedPts;
        }
        if (_ratePer100Pts.containsKey(savedCurr)) {
          _selectedCurrency = savedCurr;
        }
        if (savedAcc != null) {
          if (_bankNameController.text.isEmpty &&
              (savedAcc['bankName'] ?? '').toString().isNotEmpty) {
            _bankNameController.text = savedAcc['bankName'].toString();
          }
          if (_accountNumberController.text.isEmpty &&
              (savedAcc['accountNumber'] ?? '').toString().isNotEmpty) {
            _accountNumberController.text = savedAcc['accountNumber'].toString();
          }
          if (_accountNameController.text.isEmpty &&
              (savedAcc['holderName'] ?? savedAcc['accountName'] ?? '')
                  .toString()
                  .isNotEmpty) {
            _accountNameController.text =
                (savedAcc['holderName'] ?? savedAcc['accountName']).toString();
          }
        }
      });
    } catch (_) {}
  }

  Future<void> _saveBalance(int newBalance) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('halalmate_points_balance', newBalance);
      await prefs.setInt('halalmate_live_points', newBalance);
    } catch (_) {}
  }

  Future<void> _savePayoutAccountLocally() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'halalmate_payout_account',
        jsonEncode({
          'bankName': _bankNameController.text.trim(),
          'accountNumber': _accountNumberController.text.trim(),
          'holderName': _accountNameController.text.trim(),
          'accountName': _accountNameController.text.trim(),
          'updatedAt': DateTime.now().toIso8601String(),
        }),
      );
    } catch (_) {}
  }

  Future<void> _syncLiveBalance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = await _readToken(prefs);
      if (token.isEmpty) return;

      final res = await http
          .get(
            Uri.parse('$_cleanBaseUrl/api/wallet/balance'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 12));

      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          final rawPts = decoded['points'] ??
              decoded['balance'] ??
              decoded['pointsBalance'];
          final parsed =
              rawPts is int ? rawPts : int.tryParse(rawPts?.toString() ?? '');
          if (parsed != null && parsed >= 0 && mounted) {
            await _saveBalance(parsed);
            setState(() => _currentPointsBalance = parsed);
          }
        }
      }
    } catch (_) {}
  }

  double get _estimatedPayout {
    final points = int.tryParse(_pointsController.text.trim()) ?? 0;
    if (points <= 0) return 0.0;
    final rate = _ratePer100Pts[_selectedCurrency] ?? 1.0;
    final gross = (points / 100.0) * rate;
    return gross * 0.60;
  }

  Future<void> _requestWithdrawal() async {
    if (_isLoading) return;
    final points = int.tryParse(_pointsController.text.trim()) ?? 0;

    if (points < 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimum points for cash out is 1,000 points.'),
        ),
      );
      return;
    }

    if (points > _currentPointsBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Insufficient points balance.')),
      );
      return;
    }

    if (_bankNameController.text.trim().isEmpty ||
        _accountNumberController.text.trim().isEmpty ||
        _accountNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please fill in Bank Name, Account Number / IBAN, and Account Holder Full Name.',
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _savePayoutAccountLocally();
      final prefs = await SharedPreferences.getInstance();
      final token = await _readToken(prefs);

      final response = await http
          .post(
            Uri.parse('$_cleanBaseUrl/api/wallet/withdraw'),
            headers: {
              'Content-Type': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'pointsToRedeem': points,
              'payoutCurrency': _selectedCurrency,
              'bankName': _bankNameController.text.trim(),
              'accountNumber': _accountNumberController.text.trim(),
              'accountName': _accountNameController.text.trim(),
              'routingNumber': _routingNumberController.text.trim(),
            }),
          )
          .timeout(const Duration(seconds: 20));

      Map<String, dynamic> data = {};
      if (response.body.isNotEmpty) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            data = decoded;
          }
        } catch (_) {}
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final updatedBalance = _currentPointsBalance - points;
        await _saveBalance(updatedBalance);
        if (!mounted) return;
        setState(() {
          _currentPointsBalance = updatedBalance;
          _pointsController.clear();
        });
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Cash-Out Requested'),
            content: Text(
              (data['message'] ??
                      'Your payout request has been successfully submitted.')
                  .toString(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (data['error'] ??
                      data['message'] ??
                      'Failed to process withdrawal.')
                  .toString(),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Server connection error. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final safeCurrency = _ratePer100Pts.containsKey(_selectedCurrency)
        ? _selectedCurrency
        : 'NGN';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'HalalMate • Wallet & Cash Out',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0E6B50),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0E6B50), Color(0xFF138564)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Available Points Balance',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_formatInt(_currentPointsBalance)} Pts',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4AF37),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          '100 Pts = \$1 / ₦1,000',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Request Global Payout (60% You / 40% Platform)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E6B50),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _pointsController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Points to Redeem (Min. 1,000)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(
                  Icons.monetization_on,
                  color: Color(0xFF0E6B50),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: safeCurrency,
              decoration: InputDecoration(
                labelText: 'Payout Currency',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(
                  Icons.currency_exchange,
                  color: Color(0xFF0E6B50),
                ),
              ),
              items: _ratePer100Pts.keys
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) async {
                if (val == null || !_ratePer100Pts.containsKey(val)) return;
                setState(() => _selectedCurrency = val);
                try {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('halalmate_currency', val);
                } catch (_) {}
              },
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Estimated Net Payout (60%):',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${_estimatedPayout.toStringAsFixed(2)} $safeCurrency',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Color(0xFF0E6B50),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _bankNameController,
              decoration: InputDecoration(
                labelText: 'Bank Name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(
                  Icons.account_balance,
                  color: Color(0xFF0E6B50),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _accountNumberController,
              keyboardType: TextInputType.text,
              decoration: InputDecoration(
                labelText: 'Account Number / IBAN',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(
                  Icons.numbers,
                  color: Color(0xFF0E6B50),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _accountNameController,
              decoration: InputDecoration(
                labelText: 'Account Holder Full Name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(
                  Icons.person,
                  color: Color(0xFF0E6B50),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (safeCurrency != 'NGN')
              TextField(
                controller: _routingNumberController,
                decoration: InputDecoration(
                  labelText: 'Routing Number / SWIFT BIC (International)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(
                    Icons.security,
                    color: Color(0xFF0E6B50),
                  ),
                ),
              ),
            const SizedBox(height: 24),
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
                onPressed: _isLoading ? null : _requestWithdrawal,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Request Cash-Out',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}