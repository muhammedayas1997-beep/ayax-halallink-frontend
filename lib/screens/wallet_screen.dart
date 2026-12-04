import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class WalletScreen extends StatefulWidget {
  final String apiBaseUrl;

  const WalletScreen({
    super.key,
    this.apiBaseUrl = const String.fromEnvironment(
      'AYAX_API_URL',
      defaultValue: 'https://ayax-halallink-backend.onrender.com',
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
    _loadSavedBalance();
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

  Future<void> _loadSavedBalance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedPts = prefs.getInt('halallink_points_balance');
      if (savedPts != null && savedPts >= 0 && mounted) {
        setState(() => _currentPointsBalance = savedPts);
      }
    } catch (_) {}
  }

  Future<void> _saveBalance(int newBalance) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('halallink_points_balance', newBalance);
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
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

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
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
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
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ayax HalalLink • Wallet & Cash Out',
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
                    color: Colors.black.withOpacity(0.1),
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
                        '$_currentPointsBalance Pts',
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
              value: _selectedCurrency,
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
              onChanged: (val) {
                if (val != null) setState(() => _selectedCurrency = val);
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
                    '${_estimatedPayout.toStringAsFixed(2)} $_selectedCurrency',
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
              keyboardType: TextInputType.number,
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
            if (_selectedCurrency != 'NGN')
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