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
      'country': 'Nigeria',
    },
    {
      'id': 'req-2',
      'name': 'Omar Al-Harbi',
      'handle': '@omar_harbi',
      'country': 'Saudi Arabia',
    },
  ];

  final List> _inviteCandidates = [
    {
      'id': 'inv-1',
      'name': 'Zeynep Kaya',
      'handle': '@zeynep_kaya',
      'country': 'Türkiye',
    },
    {
      'id': 'inv-2',
      'name': 'Mohamed Marzouk',
      'handle': '@m_marzouk',
      'country': 'Egypt',
    },
    {
      'id': 'inv-3',
      'name': 'Nurul Huda',
      'handle': '@nurul_huda',
      'country': 'Malaysia',
    },
  ];

  final List> _liveChatFeed = [
    {
      'sender': 'System',
      'text':
          'Live ready. 2+ on stage needed for game; everyone sees live earnings.',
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
    final safeName = widget.userName.trim().isNotEmpty
        ? widget.userName.trim()
        : 'Host Stage';
    final safeHandle = widget.userId.trim().isNotEmpty
        ? '@${widget.userId.trim()}'
        : '@host';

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
            jsonEncode({'halalmate_live_sync': payload}),
          );
    } catch (_) {}
  }

  void _handleIncomingRoomMessages(List<ZegoRoomMessage> messages) {
    for (final msg in messages) {
      try {
        final decoded = jsonDecode(msg.message);
        if (decoded is Map<String, dynamic> &&
            decoded['halalmate_live_sync'] != null) {
          final ev = Map<String, dynamic>.from(decoded['halalmate_live_sync']);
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
    _appendFeed('Stage',
        '$name ($handle) joined stage (${_stageParticipants.length} on stage).');
  }

  void _removeGuestFromStage(String participantId) {
    if (participantId == 'host') return;
    setState(() {
      _stageParticipants.removeWhere((p) => p.id == participantId);
      if (_selectedRecipientId == participantId) {
        _selectedRecipientId = 'host';
      }
    });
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
    _appendFeed('Game',
        'Live game started with ${_stageParticipants.length} people on stage.');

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
              child: SingleChildScrollView(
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
                    const Text('Current Stage Members',
                        style: TextStyle(
                            color: Color(0xFF34D399),
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                    ..._stageParticipants.map((p) {
                      return ListTile(
                        dense: true,
                        title: Text('${p.name} (${p.role})',
                            style: const TextStyle(color: Colors.white)),
                        subtitle: Text(
                            '${p.handle} • ${p.country} • ${p.earnedPoints} Pts (${_formatPtsInLocal(p.earnedPoints)})',
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 11)),
                        trailing: p.id == 'host'
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.remove_circle_outline,
                                    color: Colors.redAccent),
                                onPressed: () {
                                  _removeGuestFromStage(p.id);
                                  setModalState(() {});
                                },
                              ),
                      );
                    }),
                    const Divider(color: Colors.white12),
                    const Text('Incoming Join Requests',
                        style: TextStyle(
                            color: Color(0xFFFDE68A),
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                    if (_incomingRequests.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text('No pending join requests.',
                            style:
                                TextStyle(color: Colors.white54, fontSize: 12)),
                      )
                    else
                      ..._incomingRequests.map((r) {
                        return ListTile(
                          dense: true,
                          title: Text('${r['name']} (${r['handle']})',
                              style: const TextStyle(color: Colors.white)),
                          subtitle: Text('${r['country']}',
                              style: const TextStyle(
                                  color: Colors.white60, fontSize: 11)),
                          trailing: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0E6B50),
                                foregroundColor: Colors.white),
                            onPressed: () {
                              _addPersonToStage(
                                r['name'].toString(),
                                r['handle'].toString(),
                                r['country'].toString(),
                              );
                              setState(() => _incomingRequests.remove(r));
                              setModalState(() {});
                            },
                            child: const Text('Accept',
                                style: TextStyle(fontSize: 11)),
                          ),
                        );
                      }),
                    const Divider(color: Colors.white12),
                    const Text('Invite Members to Stage',
                        style: TextStyle(
                            color: Color(0xFFFDE68A),
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                    ..._inviteCandidates.map((c) {
                      final alreadyOnStage = _stageParticipants
                          .any((p) => p.handle == c['handle']);
                      return ListTile(
                        dense: true,
                        title: Text('${c['name']} (${c['handle']})',
                            style: const TextStyle(color: Colors.white)),
                        subtitle: Text('${c['country']}',
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 11)),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: alreadyOnStage
                                  ? Colors.white12
                                  : const Color(0xFFD4AF37),
                              foregroundColor: alreadyOnStage
                                  ? Colors.white54
                                  : Colors.black),
                          onPressed: alreadyOnStage
                              ? null
                              : () {
                                  _addPersonToStage(
                                    c['name'].toString(),
                                    c['handle'].toString(),
                                    c['country'].toString(),
                                  );
                                  setModalState(() {});
                                },
                          child: Text(
                            alreadyOnStage ? 'On Stage' : 'Invite',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _sendChatMessage() {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;
    _chatController.clear();
    final sender =
        widget.userName.trim().isNotEmpty ? widget.userName.trim() : 'Member';
    _appendFeed(sender, text);
    _broadcastLiveEvent({'type': 'chat', 'sender': sender, 'text': text});
  }

  Widget _buildZegoLiveBody() {
    final hasCredentials =
        widget.zegoAppId > 0 && widget.zegoAppSign.trim().isNotEmpty;
    if (!hasCredentials) {
      return Container(
        color: const Color(0xFF061326),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam_off, color: Color(0xFFFDE68A), size: 42),
            SizedBox(height: 10),
            Text(
              'Live Room Stage Ready',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16),
            ),
            SizedBox(height: 6),
            Text(
              'Pass ZEGO_APP_ID and ZEGO_APP_SIGN via --dart-define to activate live video stream.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
        ),
      );
    }

    final config = widget.isHost
        ? ZegoUIKitPrebuiltLiveStreamingConfig.host()
        : ZegoUIKitPrebuiltLiveStreamingConfig.audience();

    config.inRoomMessage.onInRoomMessageReceived = _handleIncomingRoomMessages;

    return ZegoUIKitPrebuiltLiveStreaming(
      appID: widget.zegoAppId,
      appSign: widget.zegoAppSign,
      userID: widget.userId,
      userName: widget.userName,
      liveID: widget.liveId,
      config: config,
    );
  }

  @override
  Widget build(BuildContext context) {
    final safeCurrency = _currencies.containsKey(_selectedCurrency)
        ? _selectedCurrency
        : 'NGN';
    final safeRecipientId = _stageParticipants.any((p) => p.id == _selectedRecipientId)
        ? _selectedRecipientId
        : _stageParticipants.first.id;

    return Scaffold(
      backgroundColor: const Color(0xFF061326),
      body: Stack(
        children: [
          Positioned.fill(child: _buildZegoLiveBody()),

          // Top status & controls bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _isLiveStarted
                              ? Colors.redAccent
                              : const Color(0xFF0E6B50),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _isLiveStarted ? 'LIVE' : 'STANDBY',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 11),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '❤️ $_liveLikes',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                      ),
                      const Spacer(),
                      DropdownButton<String>(
                        value: safeCurrency,
                        dropdownColor: const Color(0xFF11223A),
                        underline: const SizedBox.shrink(),
                        style: const TextStyle(
                            color: Color(0xFFFDE68A),
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                        items: _currencies.keys
                            .map((code) =>
                                DropdownMenuItem(value: code, child: Text(code)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedCurrency = val);
                          }
                        },
                      ),
                      IconButton(
                        icon: Icon(
                          _showTopControls
                              ? Icons.expand_less
                              : Icons.expand_more,
                          color: Colors.white70,
                        ),
                        onPressed: () => setState(
                            () => _showTopControls = !_showTopControls),
                      ),
                    ],
                  ),
                  if (_showTopControls) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _liveTitleController,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 12),
                                  decoration: const InputDecoration(
                                    hintText: 'Live stream topic...',
                                    hintStyle: TextStyle(color: Colors.white54),
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _isLiveStarted
                                      ? Colors.redAccent
                                      : const Color(0xFF0E6B50),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: _startOrToggleLive,
                                child: Text(
                                  _isLiveStarted ? 'End Live' : 'Go Live',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: safeRecipientId,
                                  dropdownColor: const Color(0xFF11223A),
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 12),
                                  decoration: const InputDecoration(
                                    labelText: 'Gift Recipient',
                                    labelStyle: TextStyle(
                                        color: Colors.white70, fontSize: 11),
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  items: _stageParticipants
                                      .map((p) => DropdownMenuItem(
                                            value: p.id,
                                            child: Text(
                                                '${p.name} (${p.earnedPoints} Pts)'),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _selectedRecipientId = v);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFD4AF37),
                                  foregroundColor: Colors.black,
                                ),
                                onPressed: _toggleLiveGame,
                                child: Text(
                                  _isGameRunning
                                      ? 'Stop (${_formatTimer(_gameSecondsLeft)})'
                                      : (_hasGameStartedOnce
                                          ? 'Resume Game'
                                          : 'Start Game'),
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          if (_gameSummaryMessage != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              _gameSummaryMessage!,
                              style: const TextStyle(
                                  color: Color(0xFFFDE68A),
                                  fontSize: 11.5,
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

          // Gift burst animation overlay
          if (_activeAnimationGift != null)
            Center(
              child: ScaleTransition(
                scale: _scaleAnim,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFD4AF37)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_activeAnimationGift!,
                          style: const TextStyle(fontSize: 44)),
                      if (_activeAnimationLabel != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _activeAnimationLabel!,
                          style: const TextStyle(
                              color: Color(0xFFFDE68A),
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

          // Bottom chat feed & action bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                color: Colors.black.withValues(alpha: 0.72),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 92,
                      child: ListView.builder(
                        itemCount: _liveChatFeed.length,
                        itemBuilder: (_, idx) {
                          final m = _liveChatFeed[idx];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${m['sender']}: ',
                                    style: const TextStyle(
                                        color: Color(0xFFFDE68A),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11.5),
                                  ),
                                  TextSpan(
                                    text: '${m['text']}',
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 11.5),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _chatController,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12),
                            decoration: InputDecoration(
                              hintText: 'Say something respectful...',
                              hintStyle: const TextStyle(color: Colors.white54),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20)),
                            ),
                            onSubmitted: (_) => _sendChatMessage(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.send,
                              color: Color(0xFF34D399)),
                          onPressed: _sendChatMessage,
                        ),
                        IconButton(
                          icon: const Icon(Icons.favorite,
                              color: Colors.pinkAccent),
                          onPressed: () {
                            final nextLikes = _liveLikes + 1;
                            setState(() => _liveLikes = nextLikes);
                            _broadcastLiveEvent(
                                {'type': 'like', 'likes': nextLikes});
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _LiveActionChip(
                              label: '🎁 Gifts', onTap: _openGiftShop),
                          const SizedBox(width: 8),
                          _LiveActionChip(
                              label: '💵 Cash Gift', onTap: _openCashGiftSheet),
                          const SizedBox(width: 8),
                          _LiveActionChip(
                              label: '💎 $_userPointsBalance Pts',
                              onTap: _openBuyPointsSheet),
                          const SizedBox(width: 8),
                          _LiveActionChip(
                              label: '🎙️ Stage', onTap: _openStageManageSheet),
                          const SizedBox(width: 8),
                          _LiveActionChip(
                              label: '✋ Join Stage', onTap: _requestJoinStage),
                          const SizedBox(width: 8),
                          _LiveActionChip(
                              label: '💸 Withdraw', onTap: _openWithdrawSheet),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveActionChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LiveActionChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF0E6B50),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFF34D399).withValues(alpha: 0.4)),
        ),
        child: Text(
          label,
          style: const TextStyle(
              color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}