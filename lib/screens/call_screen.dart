import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

class CallScreen extends StatefulWidget {
  final String roomId;
  final String userId;
  final String userName;
  final bool isVideoCall;
  final int appId;
  final String appSign;
  final String apiBaseUrl;
  final String? bearerToken;
  final int pointsPerMinute;
  final void Function(int minutesElapsed, int pointsDeducted)? onCallCompleted;

  const CallScreen({
    super.key,
    required this.roomId,
    required this.userId,
    required this.userName,
    required this.isVideoCall,
    this.appId = const int.fromEnvironment('ZEGO_APP_ID', defaultValue: 0),
    this.appSign = const String.fromEnvironment('ZEGO_APP_SIGN', defaultValue: ''),
    this.apiBaseUrl = 'https://ayax-halallink-backend.onrender.com',
    this.bearerToken,
    this.pointsPerMinute = 10,
    this.onCallCompleted,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  late int _resolvedAppId;
  late String _resolvedAppSign;
  String? _serverToken;
  DateTime? _callStartedAt;
  bool _billingSettled = false;

  @override
  void initState() {
    super.initState();
    _resolvedAppId = widget.appId;
    _resolvedAppSign = widget.appSign.trim();
    _callStartedAt = DateTime.now();
    _fetchBackendRtcToken();
  }

  Future<void> _fetchBackendRtcToken() async {
    final token = widget.bearerToken?.trim() ?? '';
    final cleanRoom = widget.roomId.trim();
    if (token.isEmpty || cleanRoom.isEmpty) return;

    try {
      final base = widget.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      final res = await http.get(
        Uri.parse('$base/api/rtc/call-token/${Uri.encodeComponent(cleanRoom)}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && mounted) {
          final parsedAppId = int.tryParse('${data['appId'] ?? ''}');
          setState(() {
            if (parsedAppId != null && parsedAppId > 0) {
              _resolvedAppId = parsedAppId;
            }
            if (data['token'] != null && '${data['token']}'.trim().isNotEmpty) {
              _serverToken = '${data['token']}'.trim();
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _settleCallBilling() async {
    if (_billingSettled) return;
    _billingSettled = true;

    final start = _callStartedAt ?? DateTime.now();
    final seconds = DateTime.now().difference(start).inSeconds;
    final minutes = seconds <= 0 ? 1 : (seconds / 60).ceil();
    final totalPoints = minutes * (widget.pointsPerMinute > 0 ? widget.pointsPerMinute : 10);

    widget.onCallCompleted?.call(minutes, totalPoints);

    final token = widget.bearerToken?.trim() ?? '';
    if (token.isEmpty) return;

    try {
      final base = widget.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      await http.post(
        Uri.parse('$base/api/wallet/deduct'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'userId': widget.userId.trim(),
          'roomId': widget.roomId.trim(),
          'callType': widget.isVideoCall ? 'video' : 'voice',
          'minutes': minutes,
          'points': totalPoints,
          'reason': widget.isVideoCall ? 'Video call session' : 'Voice call session',
        }),
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    unawaited(_settleCallBilling());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cleanRoomId = widget.roomId.trim();
    final cleanUserId = widget.userId.trim();
    final cleanUserName = widget.userName.trim().isEmpty ? 'Member' : widget.userName.trim();

    if (_resolvedAppId <= 0 || _resolvedAppSign.isEmpty || cleanRoomId.isEmpty || cleanUserId.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Call Setup Required'),
          backgroundColor: const Color(0xFF0E6B50),
          foregroundColor: Colors.white,
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.call_end, size: 48, color: Colors.redAccent),
                const SizedBox(height: 12),
                const Text(
                  'Unable to start call. Provide valid ZEGOCLOUD credentials, room ID, and user ID.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0E6B50),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final config = widget.isVideoCall
        ? ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
        : ZegoUIKitPrebuiltCallConfig.oneOnOneVoiceCall();

    config.onOnlySelfInRoom = (ctx) async {
      await _settleCallBilling();
      if (ctx.mounted && Navigator.canPop(ctx)) {
        Navigator.pop(ctx);
      }
    };

    return SafeArea(
      child: ZegoUIKitPrebuiltCall(
        appID: _resolvedAppId,
        appSign: _resolvedAppSign,
        token: _serverToken,
        userID: cleanUserId,
        userName: cleanUserName,
        callID: cleanRoomId,
        config: config,
      ),
    );
  }
}