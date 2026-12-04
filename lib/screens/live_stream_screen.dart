import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_live_streaming/zego_uikit_prebuilt_live_streaming.dart';

class StageParticipant {
  final String id;
  final String role;
  final String name;
  final String handle;
  final String country;
  int earnedPoints;

  StageParticipant({
    required this.id,
    required this.role,
    required this.name,
    required this.handle,
    required this.country,
    this.earnedPoints = 0,
  });
}

class CurrencySpec {
  final String code;
  final String symbol;
  final String label;
  final double per100Pts;
  final double minLocalWithdraw;

  const CurrencySpec({
    required this.code,
    required this.symbol,
    required this.label,
    required this.per100Pts,
    required this.minLocalWithdraw,
  });
}

class GiftItem {
  final String id;
  final String name;
  final int cost;
  final String icon;

  const GiftItem({
    required this.id,
    required this.name,
    required this.cost,
    required this.icon,
  });
}

class LiveStreamScreen extends StatefulWidget {
  final String liveId;
  final String userId;
  final String userName;
  final bool isHost;
  final bool isPkBattle;
  final int zegoAppId;
  final String zegoAppSign;

  const LiveStreamScreen({
    super.key,
    required this.liveId,
    required this.userId,
    required this.userName,
    required this.isHost,
    this.isPkBattle = false,
    this.zegoAppId = const int.fromEnvironment('ZEGO_APP_ID', defaultValue: 0),
    this.zegoAppSign =
        const String.fromEnvironment('ZEGO_APP_SIGN', defaultValue: ''),
  });

  @override
  State<LiveStreamScreen> createState() => _LiveStreamScreenState();
}

class _LiveStreamScreenState extends State<LiveStreamScreen>
    with SingleTickerProviderStateMixin {
  static const Map<String, CurrencySpec> _currencies = {
    'NGN': CurrencySpec(
        code: 'NGN',
        symbol: '₦',
        label: '🇳🇬 Nigeria (NGN ₦)',
        per100Pts: 1000,
        minLocalWithdraw: 50000),
    'USD': CurrencySpec(
        code: 'USD',
        symbol: '\$',
        label: '🇺🇸 USA (USD \$)',
        per100Pts: 0.7,
        minLocalWithdraw: 35),
    'GBP': CurrencySpec(
        code: 'GBP',
        symbol: '£',
        label: '🇬🇧 UK (GBP £)',
        per100Pts: 0.55,
        minLocalWithdraw: 27.5),
    'SAR': CurrencySpec(
        code: 'SAR',
        symbol: '﷼',
        label: '🇸🇦 Saudi Arabia (SAR ﷼)',
        per100Pts: 2.6,
        minLocalWithdraw: 130),
    'AED': CurrencySpec(
        code: 'AED',
        symbol: 'د.إ',
        label: '🇦🇪 UAE (AED د.إ)',
        per100Pts: 2.5,
        minLocalWithdraw: 125),
    'EGP': CurrencySpec(
        code: 'EGP',
        symbol: 'E£',
        label: '🇪🇬 Egypt (EGP E£)',
        per100Pts: 35,
        minLocalWithdraw: 1750),
    'TRY': CurrencySpec(
        code: 'TRY',
        symbol: '₺',
        label: '🇹🇷 Türkiye (TRY ₺)',
        per100Pts: 24,
        minLocalWithdraw: 1200),
    'MYR': CurrencySpec(
        code: 'MYR',
        symbol: 'RM',
        label: '🇲🇾 Malaysia (MYR RM)',
        per100Pts: 3.1,
        minLocalWithdraw: 155),
    'CAD': CurrencySpec(
        code: 'CAD',
        symbol: 'C\$',
        label: '🇨🇦 Canada (CAD C\$)',
        per100Pts: 0.95,
        minLocalWithdraw: 47.5),
  };

  static const List<GiftItem> _giftCatalog = [
    GiftItem(id: 'ayaba', name: 'Ayaba', cost: 500, icon: '🍌'),
    GiftItem(id: 'dabino', name: 'Dabino', cost: 1500, icon: '🌴'),
    GiftItem(id: 'zamzam', name: 'Zamzam', cost: 4000, icon: '💧'),
    GiftItem(id: 'charbi', name: 'Charbi', cost: 10000, icon: '🥩'),
    GiftItem(id: 'gold', name: 'Gold', cost: 25000, icon: '🥇'),
    GiftItem(id: 'dimon', name: 'Dimon', cost: 100000, icon: '💎'),
  ];

  static const List<int> _pointPacks = [25000, 100000, 250000];

  String _selectedCurrency = 'NGN';
  int _userPointsBalance = 250000;
  int _liveLikes = 0;
  bool _isLiveStarted = false;
  bool _showTopControls = true;
  String _selectedFilter = 'normal';

  int _selectedQty = 1;
  final TextEditingController _customQtyController =
      TextEditingController(text: '1');
  final TextEditingController _liveTitleController = TextEditingController();
  final TextEditingController _chatController = TextEditingController();

  late List<StageParticipant> _stageParticipants;
  String _selectedRecipientId = 'host';

  final List> _incomingRequests = [
    {
      'id': 'req-1',
      'name': 'Amina Yusuf',
      'handle': '@amina_yusuf',
      'country': 'Nigeria'
    },
    {
      'id': 'req-2',
      'name': 'Omar Al-Harbi',
      'handle': '@omar_harbi',
      'country': 'Saudi Arabia'
    },
  ];

  final List> _inviteCandidates = [
    {
      'id': 'inv-1',
      'name': 'Zeynep Kaya',
      'handle': '@zeynep_kaya',
      'country': 'Türkiye'
    },
    {
      'id': 'inv-2',
      'name': 'Mohamed Marzouk',
      'handle': '@m_marzouk',
      'country': 'Egypt'
    },
    {
      'id': 'inv-3',
      'name': 'Nurul Huda',
      'handle': '@nurul_huda',
      'country': 'Malaysia'
    },
  ];

  final List> _liveChatFeed = [
    {
      'sender': 'System',
      'text':
          'Live ready. 2+ on stage needed for game; everyone sees live earnings.'
    },
  ];

  final List> _pendingWithdrawals = [];

  int _gameSecondsLeft = 180;
  Timer? _gameTimer;
  bool _isGameRunning = false;
  bool _hasGameStartedOnce = false;
  String? _gameSummaryMessage;

  String? _activeAnimationGift;
  String? _activeAnimationLabel;
  late AnimationController _animController;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    final safeName =
        widget.userName.trim().isNotEmpty ? widget.userName.trim() : 'Host Stage';
    final safeHandle =
        widget.userId.trim().isNotEmpty ? '@${widget.userId.trim()}' : '@host';

    _stageParticipants = [
      StageParticipant(
        id: 'host',
        role: 'Host',
        name: safeName,
        handle: safeHandle,
        country: 'Nigeria',
        earnedPoints: 0,
      ),
    ];

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _scaleAnim = Tween<double>(begin: 0.35, end: 1.2).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _animController.dispose();
    _customQtyController.dispose();
    _liveTitleController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  CurrencySpec get _curr =>
      _currencies[_selectedCurrency] ?? _currencies['NGN']!;

  String _formatLocal(double amount) {
    final isInt = amount == amount.roundToDouble();
    final numStr = isInt
        ? amount
            .round()
            .toString()
            .replaceAllMapped(
                RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')
        : amount.toStringAsFixed(1);
    return '${_curr.symbol}$numStr';
  }

  String _formatPtsInLocal(int pts) {
    final val = (pts / 100.0) * _curr.per100Pts;
    return _formatLocal(val);
  }

  int _localToPts(double localAmt) {
    final perPt = _curr.per100Pts / 100.0;
    if (perPt <= 0) return 0;
    return (localAmt / perPt).round();
  }

  String _formatTimer(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  StageParticipant get _selectedRecipient {
    return _stageParticipants.firstWhere(
      (p) => p.id == _selectedRecipientId,
      orElse: () => _stageParticipants.first,
    );
  }

  void _appendFeed(String sender, String text) {
    if (!mounted) return;
    setState(() {
      _liveChatFeed.add({'sender': sender, 'text': text});
    });
  }

  Future<void> _broadcastLiveEvent(Map<String, dynamic> payload) async {
    try {
      await ZegoUIKitPrebuiltLiveStreamingController().message.send(
            jsonEncode({'jaliq_live_sync': payload}),
          );
    } catch (_) {}
  }

  void _handleIncomingRoomMessages(List<ZegoRoomMessage> messages) {
    for (final msg in messages) {
      try {
        final decoded = jsonDecode(msg.message);
        if (decoded is Map<String, dynamic> &&
            decoded['jaliq_live_sync'] != null) {
          final ev = Map<String, dynamic>.from(decoded['jaliq_live_sync']);
          final type = ev['type'];
          if (type == 'chat') {
            _appendFeed(
                (ev['sender'] ?? msg.sender.userName).toString(),
                (ev['text'] ?? '').toString());
          } else if (type == 'like') {
            if (mounted) {
              setState(() {
                _liveLikes = (ev['likes'] as int?) ?? (_liveLikes + 1);
              });
            }
          } else if (type == 'earning') {
            final targetId = ev['recipientId'] as String?;
            final pts = (ev['points'] as int?) ?? 0;
            final label = (ev['label'] as String?) ?? '';
            final icon = (ev['icon'] as String?) ?? '🎁';
            if (mounted) {
              setState(() {
                final target = _stageParticipants.firstWhere(
                  (p) => p.id == targetId,
                  orElse: () => _stageParticipants.first,
                );
                target.earnedPoints += pts;
              });
            }
            _triggerGiftAnimation(icon, label);
          }
        }
      } catch (_) {}
    }
  }

  void _triggerGiftAnimation(String icon, String label) {
    if (!mounted) return;
    setState(() {
      _activeAnimationGift = icon;
      _activeAnimationLabel = label;
    });
    _animController.forward(from: 0.0).then((_) {
      if (!mounted) return;
      setState(() {
        _activeAnimationGift = null;
        _activeAnimationLabel = null;
      });
    });
  }

  void _startOrToggleLive() {
    final title = _liveTitleController.text.trim();
    setState(() {
      _isLiveStarted = !_isLiveStarted;
      if (_isLiveStarted) {
        _showTopControls = false;
      }
    });
    _appendFeed(
      'Live',
      _isLiveStarted
          ? (title.isNotEmpty
              ? 'Started LIVE: $title'
              : 'Started LIVE session')
          : 'Ended LIVE session',
    );
  }

  void _requestJoinStage() {
    final handle =
        widget.userId.trim().isNotEmpty ? '@${widget.userId.trim()}' : '@member';
    final name =
        widget.userName.trim().isNotEmpty ? widget.userName.trim() : 'Member';

    final exists = _incomingRequests.any((r) => r['handle'] == handle);
    if (!exists) {
      setState(() {
        _incomingRequests.insert(0, {
          'id': 'req-${DateTime.now().millisecondsSinceEpoch}',
          'name': name,
          'handle': handle,
          'country': 'Nigeria',
        });
      });
    }
    _appendFeed('Join Request', '$name requested to join stage.');
  }

  void _addPersonToStage(String name, String handle, String country) {
    if (_stageParticipants.any((p) => p.handle == handle)) return;
    setState(() {
      _stageParticipants.add(
        StageParticipant(
          id: 'guest-${DateTime.now().millisecondsSinceEpoch}',
          role: 'Guest',
          name: name,
          handle: handle,
          country: country,
          earnedPoints: 0,
        ),
      );
    });
    _appendFeed(
        'Stage', '$name ($handle) joined stage (${_stageParticipants.length} on stage).');
  }

  void _toggleLiveGame() {
    if (_stageParticipants.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'At least 2 people must be on stage (2-in-1 or more) to start a game.')),
      );
      return;
    }

    setState(() {
      _gameSummaryMessage = null;
    });

    if (_isGameRunning) {
      _gameTimer?.cancel();
      _gameTimer = null;
      setState(() {
        _isGameRunning = false;
      });
      return;
    }

    setState(() {
      _isGameRunning = true;
      _hasGameStartedOnce = true;
    });
    _appendFeed(
        'Game', 'Live game started with ${_stageParticipants.length} people on stage.');

    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_gameSecondsLeft <= 0) {
        timer.cancel();
        _gameTimer = null;
        final sorted = [..._stageParticipants]
          ..sort((a, b) => b.earnedPoints.compareTo(a.earnedPoints));
        final top = sorted.first;
        setState(() {
          _isGameRunning = false;
          _hasGameStartedOnce = false;
          _gameSecondsLeft = 180;
          _gameSummaryMessage =
              'Game Ended — Top Earner: ${top.name} (${top.earnedPoints} Pts / ${_formatPtsInLocal(top.earnedPoints)})';
        });
        return;
      }
      setState(() {
        _gameSecondsLeft -= 1;
      });
    });
  }

  bool _deductAndCredit(int pointsNeeded, String icon, String label) {
    if (_userPointsBalance < pointsNeeded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Insufficient points! Tap + Buy Points to top up.')),
      );
      _openBuyPointsSheet();
      return false;
    }

    final recipient = _selectedRecipient;
    setState(() {
      _userPointsBalance -= pointsNeeded;
      recipient.earnedPoints += pointsNeeded;
    });

    _triggerGiftAnimation(icon, label);
    _appendFeed(
      'Earnings',
      '${recipient.name} received $label (+$pointsNeeded Pts / ${_formatPtsInLocal(pointsNeeded)}).',
    );
    _broadcastLiveEvent({
      'type': 'earning',
      'recipientId': recipient.id,
      'points': pointsNeeded,
      'icon': icon,
      'label': label,
    });
    return true;
  }

  void _sendCatalogGift(GiftItem gift) {
    final customQty =
        int.tryParse(_customQtyController.text.trim()) ?? _selectedQty;
    final qty = customQty < 1 ? 1 : customQty;
    final totalCost = gift.cost * qty;

    Navigator.of(context).pop();
    _deductAndCredit(
      totalCost,
      gift.icon,
      '${qty}x ${gift.name} → ${_selectedRecipient.name} (${_formatPtsInLocal(totalCost)})',
    );
  }

  void _openGiftShop() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '🎁 Send Gift to ${_selectedRecipient.name}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '$_userPointsBalance Pts (${_formatPtsInLocal(_userPointsBalance)})',
                        style: const TextStyle(
                            color: Color(0xFFD4AF37),
                            fontSize: 12,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final q in [1, 2, 5, 10])
                        ChoiceChip(
                          label: Text('${q}x'),
                          selected: _selectedQty == q,
                          onSelected: (_) {
                            setState(() {
                              _selectedQty = q;
                              _customQtyController.text = '$q';
                            });
                            setModalState(() {});
                          },
                        ),
                      SizedBox(
                        width: 76,
                        child: TextField(
                          controller: _customQtyController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                              fontSize: 12),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 6),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (v) {
                            final parsed = int.tryParse(v) ?? 1;
                            setState(() {
                              _selectedQty = parsed < 1 ? 1 : parsed;
                            });
                            setModalState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1.05,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: _giftCatalog.length,
                    itemBuilder: (_, idx) {
                      final gift = _giftCatalog[idx];
                      final qty =
                          int.tryParse(_customQtyController.text.trim()) ??
                              _selectedQty;
                      final safeQty = qty < 1 ? 1 : qty;
                      final total = gift.cost * safeQty;
                      return InkWell(
                        onTap: () => _sendCatalogGift(gift),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(gift.icon,
                                  style: const TextStyle(fontSize: 28)),
                              Text(gift.name,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12)),
                              Text('$total Pts',
                                  style: const TextStyle(
                                      color: Color(0xFFD4AF37),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold)),
                              Text(_formatPtsInLocal(total),
                                  style: const TextStyle(
                                      color: Colors.greenAccent,
                                      fontSize: 10)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openCashGiftSheet() {
    final ptsCtrl = TextEditingController(text: '10000');
    final noteCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final ptsVal = int.tryParse(ptsCtrl.text.trim()) ?? 0;
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '💵 Send Cash / Points to ${_selectedRecipient.name}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: ptsCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText:
                          'Points (100 Pts = ${_formatLocal(_curr.per100Pts)})',
                      labelStyle: const TextStyle(color: Colors.white70),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Value: ${_formatPtsInLocal(ptsVal)}',
                    style: const TextStyle(
                        color: Colors.greenAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noteCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Optional note',
                      labelStyle: TextStyle(color: Colors.white70),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD4AF37),
                          foregroundColor: Colors.black),
                      onPressed: () {
                        final amt = int.tryParse(ptsCtrl.text.trim()) ?? 0;
                        if (amt < 100) return;
                        Navigator.of(ctx).pop();
                        _deductAndCredit(amt, '💵',
                            '${_selectedRecipient.name}: ${_formatPtsInLocal(amt)}');
                      },
                      child: const Text('Send Cash / Point Gift',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      ptsCtrl.dispose();
      noteCtrl.dispose();
    });
  }

  void _openBuyPointsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '💎 Buy Points (100 Pts = ${_formatLocal(_curr.per100Pts)})',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Row(
                children: _pointPacks.map((pts) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0E6B50),
                            foregroundColor: Colors.white),
                        onPressed: () {
                          setState(() => _userPointsBalance += pts);
                          Navigator.of(ctx).pop();
                          _appendFeed('Wallet',
                              'Added +$pts Pts (${_formatPtsInLocal(pts)}).');
                        },
                        child: Text(
                            '+$pts Pts\n${_formatPtsInLocal(pts)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openWithdrawSheet() {
    final amtCtrl =
        TextEditingController(text: _curr.minLocalWithdraw.toString());
    final accCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final localAmt = double.tryParse(amtCtrl.text.trim()) ?? 0;
            final ptsEquiv = _localToPts(localAmt);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                  18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('💸 Withdraw Earnings',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    '• Minimum withdrawal: ${_formatLocal(_curr.minLocalWithdraw)}\n• Payout timing: Arrives after 24 hours.',
                    style:
                        const TextStyle(color: Color(0xFFFDE68A), fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amtCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText:
                          'Amount in ${_curr.code} (Min ${_formatLocal(_curr.minLocalWithdraw)})',
                      labelStyle: const TextStyle(color: Colors.white70),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 6),
                  Text('Equivalent: $ptsEquiv Pts',
                      style: const TextStyle(
                          color: Colors.greenAccent, fontSize: 12)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: accCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Bank / Account Details',
                      labelStyle: TextStyle(color: Colors.white70),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD4AF37),
                          foregroundColor: Colors.black),
                      onPressed: () {
                        if (localAmt < _curr.minLocalWithdraw) return;
                        if (_userPointsBalance < ptsEquiv) return;
                        setState(() {
                          _userPointsBalance -= ptsEquiv;
                          _pendingWithdrawals.insert(0, {
                            'amount': _formatLocal(localAmt),
                            'pts': '$ptsEquiv Pts',
                            'status': 'Arrives after 24 hours',
                          });
                        });
                        Navigator.of(ctx).pop();
                        _appendFeed('Withdrawal',
                            'Requested ${_formatLocal(localAmt)} — arrives after 24 hours.');
                      },
                      child: const Text('Request Withdrawal (24h)',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      amtCtrl.dispose();
      accCtrl.dispose();
    });
  }

  void _openStageManageSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🎙️ Stage (${_stageParticipants.length} On Stage — 2-in-1 / Multi)',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ..._incomingRequests.map((r) {
                    return ListTile(
                      dense: true,
                      title: Text('${r['name']} (${r['handle']})',
                          style: const TextStyle(color: Colors.white)),
                      subtitle: Text('🌍 ${r['country']}',
                          style: const TextStyle(color: Colors.greenAccent)),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0E6B50)),
                        onPressed: () {
                          _addPersonToStage(
                              r['name']!, r['handle']!, r['country']!);
                          setState(() =>
                              _incomingRequests.removeWhere((x) => x['id'] == r['id']));
                          setModalState(() {});
                        },
                        child: const Text('Bring In',
                            style:
                                TextStyle(color: Colors.white, fontSize: 11)),
                      ),
                    );
                  }),
                  const Divider(color: Colors.white24),
                  ..._inviteCandidates.map((c) {
                    final onStage =
                        _stageParticipants.any((p) => p.handle == c['handle']);
                    return ListTile(
                      dense: true,
                      title: Text('${c['name']} (${c['handle']})',
                          style: const TextStyle(color: Colors.white)),
                      subtitle: Text('🌍 ${c['country']}',
                          style: const TextStyle(color: Colors.amber)),
                      trailing: onStage
                          ? const Text('On Stage',
                              style: TextStyle(
                                  color: Colors.greenAccent, fontSize: 11))
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFD4AF37)),
                              onPressed: () {
                                _addPersonToStage(
                                    c['name']!, c['handle']!, c['country']!);
                                setModalState(() {});
                              },
                              child: const Text('Invite',
                                  style: TextStyle(
                                      color: Colors.black, fontSize: 11)),
                            ),
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }

  ColorFilter? _currentFilterColor() {
    switch (_selectedFilter) {
      case 'bright':
        return const ColorFilter.matrix(<double>[
          1.15, 0, 0, 0, 12,
          0, 1.15, 0, 0, 12,
          0, 0, 1.15, 0, 12,
          0, 0, 0, 1, 0,
        ]);
      case 'warm':
        return const ColorFilter.matrix(<double>[
          1.22, 0.06, 0, 0, 8,
          0, 1.05, 0, 0, 4,
          0, 0, 0.85, 0, 0,
          0, 0, 0, 1, 0,
        ]);
      case 'crisp':
        return const ColorFilter.matrix(<double>[
          1.25, 0, 0, 0, -10,
          0, 1.25, 0, 0, -10,
          0, 0, 1.25, 0, -10,
          0, 0, 0, 1, 0,
        ]);
      case 'soft':
        return const ColorFilter.mode(Colors.white24, BlendMode.softLight);
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final canStartGame = _stageParticipants.length >= 2;
    final filterMatrix = _currentFilterColor();
    final safeUserId =
        widget.userId.trim().isNotEmpty ? widget.userId.trim() : 'user';
    final safeUserName = widget.userName.trim().isNotEmpty
        ? widget.userName.trim()
        : 'Jaliq Nikah Member';
    final safeLiveId =
        widget.liveId.trim().isNotEmpty ? widget.liveId.trim() : 'jaliq_live';

    final Widget liveView =
        (widget.zegoAppId > 0 && widget.zegoAppSign.trim().isNotEmpty)
            ? ZegoUIKitPrebuiltLiveStreaming(
                appID: widget.zegoAppId,
                appSign: widget.zegoAppSign.trim(),
                userID: safeUserId,
                userName: safeUserName,
                liveID: safeLiveId,
                config: widget.isHost
                    ? ZegoUIKitPrebuiltLiveStreamingConfig.host()
                    : ZegoUIKitPrebuiltLiveStreamingConfig.audience(),
                events: ZegoUIKitPrebuiltLiveStreamingEvents(
                  room: ZegoLiveStreamingRoomEvents(
                    onIncomingMessageReceived: _handleIncomingRoomMessages,
                  ),
                ),
              )
            : Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.topCenter,
                    radius: 1.2,
                    colors: [
                      Color(0xFF0E6B50),
                      Color(0xFF071310),
                      Color(0xFF030507),
                    ],
                  ),
                ),
                alignment: Alignment.center,
                child: const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text(
                    'Jaliq Live Studio\nConfigure ZEGO_APP_ID & ZEGO_APP_SIGN for live video stream.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              );

    return Scaffold(
      backgroundColor: const Color(0xFF05070A),
      body: Stack(
        children: [
          Positioned.fill(
            child: filterMatrix == null
                ? liveView
                : ColorFiltered(colorFilter: filterMatrix, child: liveView),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.86),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFD4AF37)),
                      ),
                      child: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            canStartGame
                                ? '⚔️ ${_stageParticipants.length}-IN-1 READY'
                                : '⚔️ 2+ ON STAGE (${_stageParticipants.length}/2)',
                            style: const TextStyle(
                                color: Color(0xFFFDE68A),
                                fontSize: 11,
                                fontWeight: FontWeight.bold),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.redAccent),
                            ),
                            child: Text(
                              _formatTimer(_gameSecondsLeft),
                              style: const TextStyle(
                                  color: Colors.redAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: canStartGame
                                  ? const Color(0xFF0E6B50)
                                  : Colors.blueGrey,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: canStartGame ? _toggleLiveGame : null,
                            child: Text(
                              _isGameRunning
                                  ? '⏸ Pause'
                                  : (_hasGameStartedOnce
                                      ? '▶ Resume'
                                      : '▶ Start Game'),
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Wrap(
                        spacing: 6,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: _isLiveStarted
                                  ? Colors.red
                                  : Colors.blueGrey.shade800,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _isLiveStarted ? '● LIVE' : '● READY',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.black.withOpacity(0.75),
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white30),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              minimumSize: Size.zero,
                            ),
                            onPressed: () => setState(
                                () => _showTopControls = !_showTopControls),
                            child: Text(
                              _showTopControls ? '🎛️ Hide' : '🎛️ Controls',
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.82),
                              borderRadius: BorderRadius.circular(999),
                              border:
                                  Border.all(color: const Color(0xFFD4AF37)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedCurrency,
                                dropdownColor: const Color(0xFF111827),
                                isDense: true,
                                style: const TextStyle(
                                    color: Color(0xFFFDE68A),
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold),
                                items: _currencies.values
                                    .map((c) => DropdownMenuItem(
                                        value: c.code, child: Text(c.label)))
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _selectedCurrency = val);
                                  }
                                },
                              ),
                            ),
                          ),
                          ActionChip(
                            backgroundColor: Colors.black.withOpacity(0.85),
                            side: const BorderSide(color: Color(0xFFD4AF37)),
                            label: Text(
                              '💎 $_userPointsBalance Pts (${_formatPtsInLocal(_userPointsBalance)})',
                              style: const TextStyle(
                                  color: Color(0xFFFDE68A),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                            onPressed: _openBuyPointsSheet,
                          ),
                          ActionChip(
                            backgroundColor: const Color(0xFFD4AF37),
                            label: Text(
                              '💸 Withdraw (${_formatLocal(_curr.minLocalWithdraw)})',
                              style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                            onPressed: _openWithdrawSheet,
                          ),
                          ActionChip(
                            backgroundColor: const Color(0xFF0E6B50),
                            label: const Text(
                              '+ Buy Points',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                            onPressed: _openBuyPointsSheet,
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (_showTopControls) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        SizedBox(
                          width: 190,
                          child: TextField(
                            controller: _liveTitleController,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 11),
                            decoration: InputDecoration(
                              hintText: 'Live stream title...',
                              hintStyle: const TextStyle(
                                  color: Colors.white54, fontSize: 11),
                              isDense: true,
                              filled: true,
                              fillColor: Colors.black.withOpacity(0.75),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 7),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide:
                                    const BorderSide(color: Colors.white30),
                              ),
                            ),
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isLiveStarted
                                ? Colors.grey.shade700
                                : Colors.redAccent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                          ),
                          onPressed: _startOrToggleLive,
                          child: Text(
                            _isLiveStarted ? '⏹ End Live' : '🔴 Start Live',
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.black.withOpacity(0.8),
                            foregroundColor: const Color(0xFFFDE68A),
                            side: const BorderSide(color: Color(0xFFD4AF37)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                          ),
                          onPressed: _openStageManageSheet,
                          child: Text(
                            '🎙️ Join / Invite (${_incomingRequests.length})',
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final f in [
                          'normal',
                          'bright',
                          'warm',
                          'crisp',
                          'soft'
                        ])
                          ChoiceChip(
                            label: Text(f, style: const TextStyle(fontSize: 10)),
                            selected: _selectedFilter == f,
                            onSelected: (_) =>
                                setState(() => _selectedFilter = f),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.76),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: const Color(0xFFD4AF37).withOpacity(0.7)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🏆 LIVE EARNINGS (100 PTS = ${_formatLocal(_curr.per100Pts)})',
                            style: const TextStyle(
                                color: Color(0xFFD4AF37),
                                fontSize: 10,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _stageParticipants.map((p) {
                              final selected = p.id == _selectedRecipientId;
                              return InkWell(
                                onTap: () =>
                                    setState(() => _selectedRecipientId = p.id),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? const Color(0xFF0E6B50)
                                            .withOpacity(0.45)
                                        : Colors.white10,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: selected
                                            ? Colors.greenAccent
                                            : Colors.white24),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('${p.role} • ${p.name}',
                                          style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 10)),
                                      Text(
                                        '${p.earnedPoints} Pts • ${_formatPtsInLocal(p.earnedPoints)}',
                                        style: const TextStyle(
                                            color: Colors.greenAccent,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          if (_gameSummaryMessage != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              _gameSummaryMessage!,
                              style: const TextStyle(
                                  color: Color(0xFFFDE68A),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_activeAnimationGift != null)
            Center(
              child: ScaleTransition(
                scale: _scaleAnim,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_activeAnimationGift!,
                        style: const TextStyle(fontSize: 78)),
                    if (_activeAnimationLabel != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E6B50).withOpacity(0.95),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0xFFD4AF37)),
                        ),
                        child: Text(
                          _activeAnimationLabel!,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 10,
            right: 10,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.58),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 76,
                            child: ListView.builder(
                              itemCount: _liveChatFeed.length,
                              itemBuilder: (_, i) {
                                final m = _liveChatFeed[i];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Text(
                                    '${m['sender']}: ${m['text']}',
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 11),
                                  ),
                                );
                              },
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _chatController,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 11),
                                  decoration: InputDecoration(
                                    hintText: 'Write a message...',
                                    hintStyle: const TextStyle(
                                        color: Colors.white54, fontSize: 11),
                                    isDense: true,
                                    filled: true,
                                    fillColor: Colors.white10,
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(999),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                style: IconButton.styleFrom(
                                    backgroundColor: const Color(0xFF0E6B50)),
                                icon: const Icon(Icons.send,
                                    color: Colors.white, size: 15),
                                onPressed: () {
                                  final txt = _chatController.text.trim();
                                  if (txt.isEmpty) return;
                                  _chatController.clear();
                                  _appendFeed(safeUserName, txt);
                                  _broadcastLiveEvent({
                                    'type': 'chat',
                                    'sender': safeUserName,
                                    'text': txt
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          minimumSize: Size.zero,
                        ),
                        onPressed: _requestJoinStage,
                        child: const Text('🤝 Join Live',
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 6),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          minimumSize: Size.zero,
                        ),
                        onPressed: () {
                          setState(() => _liveLikes += 1);
                          _triggerGiftAnimation('❤️', 'Like #$_liveLikes');
                          _broadcastLiveEvent(
                              {'type': 'like', 'likes': _liveLikes});
                        },
                        child: Text('❤️ Like ($_liveLikes)',
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 6),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD4AF37),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          minimumSize: Size.zero,
                        ),
                        onPressed: _openCashGiftSheet,
                        child: const Text('💵 Cash / Pts',
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 6),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0E6B50),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          minimumSize: Size.zero,
                        ),
                        onPressed: _openGiftShop,
                        child: const Text('🎁 Gifts & Dimon',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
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