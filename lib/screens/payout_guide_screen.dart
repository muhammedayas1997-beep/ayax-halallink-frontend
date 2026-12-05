import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PayoutCurrencyConfig {
  final String code;
  final String symbol;
  final double per100Pts;
  final double minLocalWithdraw;

  const PayoutCurrencyConfig({
    required this.code,
    required this.symbol,
    required this.per100Pts,
    required this.minLocalWithdraw,
  });
}

class PayoutGuideScreen extends StatefulWidget {
  final String apiBaseUrl;

  const PayoutGuideScreen({
    super.key,
    this.apiBaseUrl = const String.fromEnvironment(
      'HALALMATE_API_URL',
      defaultValue: 'https://halalmate-backend.onrender.com',
    ),
  });

  @override
  State<PayoutGuideScreen> createState() => _PayoutGuideScreenState();
}

class _PayoutGuideScreenState extends State<PayoutGuideScreen> {
  static const Map<String, PayoutCurrencyConfig> _currencies = {
    'NGN': PayoutCurrencyConfig(
      code: 'NGN',
      symbol: '₦',
      per100Pts: 1000.0,
      minLocalWithdraw: 50000.0,
    ),
    'USD': PayoutCurrencyConfig(
      code: 'USD',
      symbol: '\$',
      per100Pts: 0.7,
      minLocalWithdraw: 35.0,
    ),
    'GBP': PayoutCurrencyConfig(
      code: 'GBP',
      symbol: '£',
      per100Pts: 0.55,
      minLocalWithdraw: 27.5,
    ),
    'SAR': PayoutCurrencyConfig(
      code: 'SAR',
      symbol: '﷼',
      per100Pts: 2.6,
      minLocalWithdraw: 130.0,
    ),
    'AED': PayoutCurrencyConfig(
      code: 'AED',
      symbol: 'د.إ',
      per100Pts: 2.5,
      minLocalWithdraw: 125.0,
    ),
    'EGP': PayoutCurrencyConfig(
      code: 'EGP',
      symbol: 'E£',
      per100Pts: 35.0,
      minLocalWithdraw: 1750.0,
    ),
    'TRY': PayoutCurrencyConfig(
      code: 'TRY',
      symbol: '₺',
      per100Pts: 24.0,
      minLocalWithdraw: 1200.0,
    ),
    'MYR': PayoutCurrencyConfig(
      code: 'MYR',
      symbol: 'RM',
      per100Pts: 3.1,
      minLocalWithdraw: 155.0,
    ),
    'CAD': PayoutCurrencyConfig(
      code: 'CAD',
      symbol: 'C\$',
      per100Pts: 0.95,
      minLocalWithdraw: 47.5,
    ),
  };

  final TextEditingController _accountNumberController = TextEditingController();
  final TextEditingController _bankNameController = TextEditingController();
  final TextEditingController _holderNameController = TextEditingController();
  final TextEditingController _payoutAmountController =
      TextEditingController(text: '50000');

  final FocusNode _accountNumberFocus = FocusNode();

  String _selectedCurrency = 'NGN';
  int _livePoints = 250000;
  Map<String, dynamic>? _savedAccount;
  List> _payoutHistory = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _payoutAmountController.addListener(_refreshView);
    _loadState();
  }

  @override
  void dispose() {
    _payoutAmountController.removeListener(_refreshView);
    _accountNumberController.dispose();
    _bankNameController.dispose();
    _holderNameController.dispose();
    _payoutAmountController.dispose();
    _accountNumberFocus.dispose();
    super.dispose();
  }

  void _refreshView() {
    if (mounted) setState(() {});
  }

  String get _cleanBaseUrl {
    final trimmed = widget.apiBaseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  PayoutCurrencyConfig get _curr =>
      _currencies[_selectedCurrency] ?? _currencies['NGN']!;

  String _formatNumber(double amount) {
    final isWhole = amount == amount.roundToDouble();
    if (isWhole) {
      final intVal = amount.round();
      final str = intVal.toString();
      final buf = StringBuffer();
      for (int i = 0; i < str.length; i++) {
        if (i > 0 && (str.length - i) % 3 == 0) buf.write(',');
        buf.write(str[i]);
      }
      return buf.toString();
    }
    return amount.toStringAsFixed(2);
  }

  String _formatMoney(double amount) => '${_curr.symbol}${_formatNumber(amount)}';

  double _ptsToLocal(int pts) => (pts / 100.0) * _curr.per100Pts;

  int _localToPts(double amount) {
    final perPt = _curr.per100Pts / 100.0;
    if (perPt <= 0) return 0;
    return (amount / perPt).round();
  }

  String _formatIntWithCommas(int value) {
    final neg = value < 0;
    final digits = value.abs().toString();
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return neg ? '-${buf.toString()}' : buf.toString();
  }

  String _monthEndString() {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0);
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[lastDay.month - 1]} ${lastDay.day}, ${lastDay.year}';
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCurr =
          (prefs.getString('halalmate_currency') ?? 'NGN').toUpperCase();
      final pts = prefs.getInt('halalmate_live_points') ??
          prefs.getInt('halalmate_points_balance') ??
          250000;

      Map<String, dynamic>? acc;
      final rawAcc = prefs.getString('halalmate_payout_account');
      if (rawAcc != null && rawAcc.isNotEmpty) {
        final decoded = jsonDecode(rawAcc);
        if (decoded is Map<String, dynamic>) acc = decoded;
      }

      List> history = [];
      final rawHistory = prefs.getString('halalmate_monthly_payouts');
      if (rawHistory != null && rawHistory.isNotEmpty) {
        final decoded = jsonDecode(rawHistory);
        if (decoded is List) {
          history = decoded
              .whereType()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }

      if (!mounted) return;
      setState(() {
        _selectedCurrency =
            _currencies.containsKey(savedCurr) ? savedCurr : 'NGN';
        _livePoints = pts < 0 ? 0 : pts;
        _savedAccount = acc;
        _payoutHistory = history;

        final currentAmt =
            double.tryParse(_payoutAmountController.text.trim()) ?? 0;
        if (currentAmt < _curr.minLocalWithdraw) {
          _payoutAmountController.text = _formatNumber(_curr.minLocalWithdraw)
              .replaceAll(',', '');
        }

        if (acc != null && (acc['accountNumber'] ?? '').toString().isNotEmpty) {
          if (_accountNumberController.text.isEmpty) {
            _accountNumberController.text = acc['accountNumber'].toString();
          }
          if (_bankNameController.text.isEmpty) {
            _bankNameController.text = (acc['bankName'] ?? '').toString();
          }
          if (_holderNameController.text.isEmpty) {
            _holderNameController.text = (acc['holderName'] ?? '').toString();
          }
        }
      });
    } catch (_) {}
  }

  Future<void> _savePayoutAccount() async {
    final accNum = _accountNumberController.text.trim();
    final bank = _bankNameController.text.trim();
    final holder = _holderNameController.text.trim();

    if (accNum.isEmpty || bank.isEmpty || holder.isEmpty) {
      _showSnack(
        'Please enter Account Number, Bank Name, and Account Holder Name.',
      );
      return;
    }

    final accMap = <String, dynamic>{
      'accountNumber': accNum,
      'bankName': bank,
      'holderName': holder,
      'updatedAt': DateTime.now().toIso8601String(),
    };

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('halalmate_payout_account', jsonEncode(accMap));
      final token = (prefs.getString('auth_token') ??
              prefs.getString('halalmate_token') ??
              '')
          .trim();

      if (token.isNotEmpty) {
        try {
          await http
              .put(
                Uri.parse('$_cleanBaseUrl/api/wallet/payout-account'),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer $token',
                },
                body: jsonEncode(accMap),
              )
              .timeout(const Duration(seconds: 12));
        } catch (_) {}
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() => _savedAccount = accMap);
    _showSnack('Saved payout account (60% of payout amount will be paid out).');
  }

  Future<void> _requestPayout() async {
    if (_isSubmitting) return;
    if (_savedAccount == null ||
        (_savedAccount!['accountNumber'] ?? '').toString().trim().isEmpty) {
      _showSnack('Please save your payout account number first.');
      _accountNumberFocus.requestFocus();
      return;
    }

    final amt = double.tryParse(_payoutAmountController.text.trim()) ?? 0;
    if (amt < _curr.minLocalWithdraw) {
      _showSnack('Minimum payout is ${_formatMoney(_curr.minLocalWithdraw)}.');
      return;
    }

    final ptsNeeded = _localToPts(amt);
    if (_livePoints < ptsNeeded) {
      _showSnack(
        'Not enough points. Required: ${_formatIntWithCommas(ptsNeeded)} Pts.',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final payable = amt * 0.60;
    final amountSummary =
        '${_formatMoney(amt)} (60% paid: ${_formatMoney(payable)})';
    final accSummary =
        '${_savedAccount!['bankName']} • ${_savedAccount!['accountNumber']} (${_savedAccount!['holderName']})';
    final monthEnd = _monthEndString();

    try {
      final updatedPts = _livePoints - ptsNeeded;
      final newEntry = <String, dynamic>{
        'id': 'po-${DateTime.now().millisecondsSinceEpoch}',
        'amountText': amountSummary,
        'pts': ptsNeeded,
        'accountSummary': accSummary,
        'status': 'Scheduled',
        'createdAt': DateTime.now().toIso8601String(),
      };

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('halalmate_live_points', updatedPts);
      await prefs.setInt('halalmate_points_balance', updatedPts);

      final updatedHistory = [newEntry, ..._payoutHistory];
      await prefs.setString('halalmate_monthly_payouts', jsonEncode(updatedHistory));

      final token = (prefs.getString('auth_token') ??
              prefs.getString('halalmate_token') ??
              '')
          .trim();

      if (token.isNotEmpty) {
        try {
          await http
              .post(
                Uri.parse('$_cleanBaseUrl/api/wallet/withdraw'),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer $token',
                },
                body: jsonEncode({
                  'pointsToRedeem': ptsNeeded,
                  'payoutCurrency': _curr.code,
                  'requestedAmount': amt,
                  'netPayout60': payable,
                  'bankName': _savedAccount!['bankName'],
                  'accountNumber': _savedAccount!['accountNumber'],
                  'accountName': _savedAccount!['holderName'],
                }),
              )
              .timeout(const Duration(seconds: 15));
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _livePoints = updatedPts;
        _payoutHistory = updatedHistory;
      });

      _showSnack(
        'Scheduled $amountSummary for payout after month ends ($monthEnd).',
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final minStr = _formatMoney(_curr.minLocalWithdraw);
    final enteredAmt = double.tryParse(_payoutAmountController.text.trim()) ?? 0;
    final net60Amt = enteredAmt * 0.60;
    final ptsForAmt = _localToPts(enteredAmt);

    final hasSavedAcc = _savedAccount != null &&
        (_savedAccount!['accountNumber'] ?? '').toString().trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF061326),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B192C),
        foregroundColor: Colors.white,
        title: const Text(
          'Payouts, Points & Rules',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          DropdownButton<String>(
            value: _curr.code,
            dropdownColor: const Color(0xFF11223A),
            underline: const SizedBox.shrink(),
            style: const TextStyle(
              color: Color(0xFFFDE68A),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            items: _currencies.keys
                .map((code) => DropdownMenuItem(value: code, child: Text(code)))
                .toList(),
            onChanged: (val) async {
              if (val == null || !_currencies.containsKey(val)) return;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('halalmate_currency', val);
              if (!mounted) return;
              setState(() {
                _selectedCurrency = val;
                _payoutAmountController.text =
                    _formatNumber(_curr.minLocalWithdraw).replaceAll(',', '');
              });
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Balance Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0B192C),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF34D399).withOpacity(0.45)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '💎 Points Balance',
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '${_formatIntWithCommas(_livePoints)} Pts (${_formatMoney(_ptsToLocal(_livePoints))})',
                  style: const TextStyle(
                    color: Color(0xFF34D399),
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 1. Overview & How It Works
          _SectionCard(
            goldBorder: true,
            badgeText: '📖 Menu Guide • How Payouts & Points Work',
            badgeGold: true,
            title: 'Payouts, Earning Points & Platform Rules',
            subtitle:
                'Read how payouts and points work before setting up your account. Save your payout account details once and receive payouts across any country — 60% of the payout amount will be paid out.',
            child: Column(
              children: [
                _InfoBox(
                  title: '1. How the Payout System Works',
                  body:
                      'Save your bank or payment account details once. Eligible payouts are processed once you reach the minimum threshold ($minStr), and 60% of the payout amount will be paid out.',
                ),
                const SizedBox(height: 10),
                const _InfoBox(
                  title: '2. What You Do to Get Paid',
                  bullets: [
                    'Save a valid Account Number, Bank Name, and Account Holder Name.',
                    'Earn Points through Live gifts, cash/point gifts, or stage sessions.',
                    'Request at least the minimum payout amount (60% of the amount will be paid out).',
                  ],
                ),
                const SizedBox(height: 10),
                const _InfoBox(
                  title: '3. How to Earn Points',
                  bullets: [
                    'Receive Live gifts (Banana, Peanut, Date, Frankincense, Honey, Coconut, Olive, Fig) or cash/point gifts.',
                    'Participate in active Live sessions and 2-in-1 / multi-guest stage games.',
                    'Top up Points anytime in Live when sending gifts or tips.',
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 2. Rules & Regulations
          _SectionCard(
            badgeText: '📜 Rules & Payout Terms',
            title: 'Rules You Must Follow',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _RuleRow(
                  index: '1.',
                  boldPart: '60% Payout Share: ',
                  restPart:
                      '60% of the payout amount will be paid out to your saved payout account.',
                ),
                const _RuleRow(
                  index: '2.',
                  boldPart: 'Accurate Account Details: ',
                  restPart:
                      'The account holder name must match your verified profile identity. Incorrect account numbers may delay or fail transfer.',
                ),
                const _RuleRow(
                  index: '3.',
                  boldPart: 'Global Payout Accounts: ',
                  restPart:
                      'Bank accounts, IBANs, and payment methods from any country are supported when details are accurate.',
                ),
                _RuleRow(
                  index: '4.',
                  boldPart: 'Minimum Payout Threshold: ',
                  restPart:
                      'You must meet the minimum payout amount ($minStr) before requesting a payout.',
                ),
                const _RuleRow(
                  index: '5.',
                  boldPart: 'Halal Conduct & Fair Play: ',
                  restPart:
                      'Fake point manipulation, abuse, harassment, or policy violations can result in payout hold or account suspension.',
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 3. Saved Account & Payout Request
          _SectionCard(
            goldBorder: true,
            badgeText: '🗓️ Saved Payout Account & Payout Request • 60% Payout',
            badgeGold: true,
            title: 'Set Your Payout Account & Request Payout',
            subtitle:
                'Enter your account number once below. It stays saved for payouts and syncs with your Live studio. 60% of the payout amount will be paid out.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E6B50).withOpacity(0.22),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF34D399).withOpacity(0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasSavedAcc
                                  ? '${_savedAccount!['bankName']} • ${_savedAccount!['accountNumber']}'
                                  : 'No Payout Account Saved Yet',
                              style: const TextStyle(
                                color: Color(0xFF6EE7B7),
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              hasSavedAcc
                                  ? 'Account Holder: ${_savedAccount!['holderName']} • Global Payout Account (60% paid out)'
                                  : 'Save your account number below to receive payouts (60% paid out).',
                              style: const TextStyle(
                                color: Color(0xFFE2E8F0),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD4AF37),
                          foregroundColor: const Color(0xFF073D2D),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                        ),
                        onPressed: () => _accountNumberFocus.requestFocus(),
                        child: const Text(
                          'Edit / Set Account',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _accountNumberController,
                  focusNode: _accountNumberFocus,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: _darkInputDecoration(
                    label: 'Account Number',
                    hint: 'e.g., 0123456789',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _bankNameController,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: _darkInputDecoration(
                    label: 'Bank Name',
                    hint: 'e.g., GTBank / Access',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _holderNameController,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: _darkInputDecoration(
                    label: 'Account Holder Name',
                    hint: 'Full name on account',
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0E6B50),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _savePayoutAccount,
                    child: const Text(
                      '💾 Save Payout Account Number',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const Divider(color: Colors.white12, height: 26),
                TextField(
                  controller: _payoutAmountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: _darkInputDecoration(
                    label:
                        'Payout Amount (${_curr.code} • Min $minStr • 60% paid out)',
                    hint: minStr,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '60% Payout Amount: ${_formatMoney(net60Amt)} (${_formatIntWithCommas(ptsForAmt)} Pts)',
                  style: const TextStyle(
                    color: Color(0xFF6EE7B7),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD4AF37),
                      foregroundColor: const Color(0xFF073D2D),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _isSubmitting ? null : _requestPayout,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF073D2D),
                            ),
                          )
                        : const Text(
                            'Request Payout',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
                if (_payoutHistory.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  ..._payoutHistory.map((item) {
                    final ptsVal = item['pts'] is int
                        ? item['pts'] as int
                        : int.tryParse(item['pts']?.toString() ?? '0') ?? 0;
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF11223A),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${item['amountText'] ?? ''} ',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                TextSpan(
                                  text:
                                      '(${_formatIntWithCommas(ptsVal)} Pts) — ',
                                  style: const TextStyle(
                                    color: Color(0xFFCBD5E1),
                                    fontSize: 11.5,
                                  ),
                                ),
                                TextSpan(
                                  text: '${item['status'] ?? ''}',
                                  style: const TextStyle(
                                    color: Color(0xFFFDE68A),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${item['accountSummary'] ?? ''}',
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  InputDecoration _darkInputDecoration({
    required String label,
    required String hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
      filled: true,
      fillColor: const Color(0xFF132238),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.white12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.white12),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final bool goldBorder;
  final String badgeText;
  final bool badgeGold;
  final String title;
  final String? subtitle;
  final Widget child;

  const _SectionCard({
    this.goldBorder = false,
    required this.badgeText,
    this.badgeGold = false,
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0B192C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: goldBorder
              ? const Color(0xFFD4AF37).withOpacity(0.6)
              : Colors.white12,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: badgeGold
                  ? const Color(0xFFD4AF37).withOpacity(0.16)
                  : const Color(0xFF0E6B50).withOpacity(0.28),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: badgeGold
                    ? const Color(0xFFD4AF37).withOpacity(0.55)
                    : const Color(0xFF34D399).withOpacity(0.45),
              ),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                color: badgeGold
                    ? const Color(0xFFFDE68A)
                    : const Color(0xFF6EE7B7),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: const TextStyle(
                color: Color(0xFFCBD5E1),
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String title;
  final String? body;
  final List<String>? bullets;

  const _InfoBox({
    required this.title,
    this.body,
    this.bullets,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF11223A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFFFDE68A),
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          if (body != null)
            Text(
              body!,
              style: const TextStyle(
                color: Color(0xFFCBD5E1),
                fontSize: 12,
                height: 1.5,
              ),
            ),
          if (bullets != null)
            ...bullets!.map(
              (b) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $b',
                  style: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  final String index;
  final String boldPart;
  final String restPart;

  const _RuleRow({
    required this.index,
    required this.boldPart,
    required this.restPart,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$index ',
            style: const TextStyle(
              color: Color(0xFFFDE68A),
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: boldPart,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                  TextSpan(
                    text: restPart,
                    style: const TextStyle(
                      color: Color(0xFFE2E8F0),
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}