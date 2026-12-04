import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

class CallScreen extends StatelessWidget {
  final String roomId;
  final String userId;
  final String userName;
  final bool isVideoCall;
  final int appId;
  final String appSign;

  const CallScreen({
    super.key,
    required this.roomId,
    required this.userId,
    required this.userName,
    required this.isVideoCall,
    this.appId = const int.fromEnvironment('ZEGO_APP_ID', defaultValue: 0),
    this.appSign = const String.fromEnvironment('ZEGO_APP_SIGN', defaultValue: ''),
  });

  @override
  Widget build(BuildContext context) {
    final cleanRoomId = roomId.trim();
    final cleanUserId = userId.trim();
    final cleanUserName = userName.trim().isEmpty ? 'Member' : userName.trim();

    if (appId <= 0 || appSign.trim().isEmpty || cleanRoomId.isEmpty || cleanUserId.isEmpty) {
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

    final config = isVideoCall
        ? ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
        : ZegoUIKitPrebuiltCallConfig.oneOnOneVoiceCall();

    return SafeArea(
      child: ZegoUIKitPrebuiltCall(
        appID: appId,
        appSign: appSign.trim(),
        userID: cleanUserId,
        userName: cleanUserName,
        callID: cleanRoomId,
        config: config,
      ),
    );
  }
}