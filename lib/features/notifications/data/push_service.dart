import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../../../firebase_options.dart';
import '../../../shared/network/api_client.dart';
import '../../../utils/constants.dart';

abstract final class FirebaseBootstrap {
  static const requested = bool.fromEnvironment(
    'FIREBASE_ENABLED',
    defaultValue: true,
  );
  static bool ready = false;

  static Future<void> initialize() async {
    if (!requested ||
        kIsWeb ||
        ![
          TargetPlatform.android,
          TargetPlatform.iOS,
        ].contains(defaultTargetPlatform)) {
      return;
    }
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      ready = true;
    } catch (_) {
      // The app remains usable when Firebase has not been configured.
      if (kDebugMode) {
        debugPrint('Firebase belum dikonfigurasi atau gagal diinisialisasi.');
      }
    }
  }
}

class PushService {
  final ApiClient _api;
  final FlutterSecureStorage _storage;
  static const _preferenceKey = 'nivora.push.enabled.v1';
  bool _signedIn = false;
  Future<void> _pending = Future<void>.value();
  StreamSubscription<String>? _refresh;
  StreamSubscription<RemoteMessage>? _messages;
  StreamSubscription<RemoteMessage>? _opened;
  bool _initialChecked = false;
  bool _openPending = false;
  final _opens = StreamController<void>.broadcast();
  Stream<void> get notificationOpens => _opens.stream;
  final _foreground = StreamController<RemoteMessage>.broadcast();
  Stream<RemoteMessage> get foregroundMessages => _foreground.stream;
  bool get available => FirebaseBootstrap.ready;

  PushService(this._api, this._storage);

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<File> _promptMarker() async {
    final directory = await getApplicationSupportDirectory();
    return File('${directory.path}/nivora-push-prompt-v1');
  }

  Future<bool> wasPrompted() async => (await _promptMarker()).exists();

  Future<void> rememberPrompt() async {
    final marker = await _promptMarker();
    await marker.parent.create(recursive: true);
    await marker.writeAsString('seen', flush: true);
  }

  Future<AuthorizationStatus?> permissionStatus() async {
    if (!available) return null;
    return (await FirebaseMessaging.instance.getNotificationSettings())
        .authorizationStatus;
  }

  Future<bool> preference() async =>
      await _storage.read(key: _preferenceKey) == 'true';

  void start() {
    if (!available || _refresh != null) return;
    _refresh = FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      unawaited(
        _serialize(() async {
          if (_signedIn && await preference()) await _register(token);
        }).catchError((Object _) {}),
      );
    });
    _messages = FirebaseMessaging.onMessage.listen(_foreground.add);
    _opened = FirebaseMessaging.onMessageOpenedApp.listen((_) {
      if (_signedIn) {
        _opens.add(null);
      } else {
        _openPending = true;
      }
    });
  }

  Future<void> stop() async {
    await _refresh?.cancel();
    await _messages?.cancel();
    await _opened?.cancel();
    _opened = null;
    _refresh = null;
    _messages = null;
  }

  Future<void> setSignedIn(bool value) {
    _signedIn = value;
    if (!available || !value) return Future<void>.value();
    return _serialize(() async {
      if (!_signedIn) return;
      if (!_initialChecked) {
        _initialChecked = true;
        try {
          final initial = await FirebaseMessaging.instance.getInitialMessage();
          if (initial != null) _openPending = true;
        } catch (_) {
          // A failed launch-message lookup must not block token registration.
        }
      }
      if (_signedIn && _openPending) {
        _openPending = false;
        _opens.add(null);
      }
      if (_signedIn && await preference()) await _sync();
    });
  }

  Future<void> _register(String token) async {
    if (!_signedIn) return;
    await _api.post(
      ApiConstants.pushDevices,
      data: {
        'token': token,
        'platform': defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
      },
    );
  }

  Future<void> _sync() async {
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.getNotificationSettings();
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      return;
    }
    await messaging.setAutoInitEnabled(true);
    final token = await messaging.getToken();
    if (token == null) throw StateError('Token push belum tersedia.');
    await _register(token);
  }

  Future<void> setEnabled(bool enabled) => _serialize(() async {
    if (!available) throw StateError('Firebase belum diaktifkan.');
    if (enabled) {
      final settings = await FirebaseMessaging.instance.requestPermission();
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        throw StateError(
          'Izin notifikasi belum diberikan. Periksa pengaturan perangkat.',
        );
      }
      if (_signedIn) await _sync();
      await _storage.write(key: _preferenceKey, value: 'true');
    } else {
      if (_signedIn) await _api.delete(ApiConstants.pushDevices);
      await _storage.write(key: _preferenceKey, value: 'false');
      await FirebaseMessaging.instance.setAutoInitEnabled(false);
      try {
        await FirebaseMessaging.instance.deleteToken();
      } catch (_) {
        // The server registration has already been removed.
      }
    }
  });
}
