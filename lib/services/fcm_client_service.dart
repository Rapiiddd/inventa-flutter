import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'session_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class FcmClientService {
  FcmClientService._();
  static final FcmClientService instance = FcmClientService._();

  static const String _webVapidKey =
      'BISQINWvBkm65aUvVVKKsk9u8EHthvxpOCgcy8GwqJvSyuvi0L-HxVLtCuTklQsKEpqVswFVGHHvz0rxLsnbNWI';

  static const FirebaseOptions _webFirebaseOptions = FirebaseOptions(
    apiKey: 'AIzaSyA9Tg8yA5FydQSmy126gd4_GzjW-jH_MW8',
    authDomain: 'inventa-polines.firebaseapp.com',
    projectId: 'inventa-polines',
    storageBucket: 'inventa-polines.firebasestorage.app',
    messagingSenderId: '683117443749',
    appId: '1:683117443749:web:00c57aa2959abcda336b4c',
    measurementId: 'G-20SQV17E02',
  );

  bool _initialized = false;
  String? _latestFcmToken;
  String? _lastSentToken;
  GlobalKey<ScaffoldMessengerState>? _messengerKey;

  Future<void> init({GlobalKey<ScaffoldMessengerState>? messengerKey}) async {
    _messengerKey = messengerKey;
    if (_initialized) return;
    _initialized = true;

    try {
      if (kIsWeb) {
        await Firebase.initializeApp(options: _webFirebaseOptions);
      } else {
        await Firebase.initializeApp();
        FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler,
        );
      }

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      messaging.onRegistered.listen((newToken) {
        _latestFcmToken = newToken;
        _sendTokenToServer(newToken);
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final title = message.notification?.title ?? 'Notifikasi Baru';
        final body = message.notification?.body ?? '';
        final messenger = _messengerKey?.currentState;
        if (messenger != null) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(body.isNotEmpty ? '$title — $body' : title),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      });

      SessionService.instance.sessionNotifier.addListener(() {
        if (SessionService.instance.hasSession) {
          syncToken();
        } else {
          _lastSentToken = null;
        }
      });

      if (SessionService.instance.hasSession) {
        await syncToken();
      }
    } catch (e) {
      debugPrint('FcmClientService.init error: $e');
    }
  }

  Future<void> syncToken() async {
    if (!SessionService.instance.hasSession) return;
    try {
      if (_latestFcmToken != null && _latestFcmToken!.isNotEmpty) {
        await _sendTokenToServer(_latestFcmToken!);
        return;
      }
      await FirebaseMessaging.instance.register(
        vapidKey: kIsWeb ? _webVapidKey : null,
      );
    } catch (e) {
      debugPrint('FcmClientService.syncToken error: $e');
    }
  }

  Future<void> _sendTokenToServer(String fcmToken) async {
    final accessToken = SessionService.instance.accessToken;
    if (accessToken == null || accessToken.isEmpty) return;
    if (_lastSentToken == fcmToken) return;

    const fallbackBase = kIsWeb
        ? 'http://127.0.0.1:8000/api'
        : 'http://10.0.2.2:8000/api';
    final baseUrl = (AuthService.lastBaseUrl ?? fallbackBase)
        .replaceFirst(RegExp(r'/+$'), '');
    try {
      final resp = await http
          .post(
            Uri.parse('$baseUrl/fcm-token'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
            body: jsonEncode({'fcm_token': fcmToken}),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        _lastSentToken = fcmToken;
      }
    } catch (e) {
      debugPrint('FcmClientService._sendTokenToServer error: $e');
    }
  }
}
