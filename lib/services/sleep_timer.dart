import 'dart:async';

import 'package:flutter/foundation.dart';

class SleepTimer extends ChangeNotifier {
  SleepTimer(this._onExpire);
  final VoidCallback _onExpire;
  Timer? _timer;
  DateTime? endsAt;
  bool endOfLesson = false;

  bool get active => endOfLesson || endsAt != null;

  void after(Duration d) {
    _reset();
    endsAt = DateTime.now().add(d);
    _timer = Timer(d, () {
      cancel();
      _onExpire();
    });
    notifyListeners();
  }

  void atEndOfLesson() {
    _reset();
    endOfLesson = true;
    notifyListeners();
  }

  void cancel() {
    _reset();
    notifyListeners();
  }

  void _reset() {
    _timer?.cancel();
    _timer = null;
    endsAt = null;
    endOfLesson = false;
  }
}
