import 'dart:async';
import 'package:flutter/foundation.dart';

/// GoRouter adapter only; feature state remains owned by Bloc.
class RouterRefresh extends ChangeNotifier {
  late final StreamSubscription<Object?> _subscription;
  RouterRefresh(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }
  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
