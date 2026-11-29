import 'dart:async';
import 'package:flutter/foundation.dart';

class SleepTimerController extends ChangeNotifier {
  Timer? _timer;
  Duration _remainingTime = Duration.zero;
  Duration _initialDuration = Duration.zero;
  VoidCallback? _onTimerFinished;

  Duration get remainingTime => _remainingTime;
  Duration get initialDuration => _initialDuration;
  bool get isActive => _timer != null && _timer!.isActive;

  void setCallback(VoidCallback callback) {
    _onTimerFinished = callback;
  }

  void startTimer(Duration duration, {VoidCallback? onFinished}) {
    cancelTimer();
    if (onFinished != null) {
      _onTimerFinished = onFinished;
    }

    _initialDuration = duration;
    _remainingTime = duration;
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime.inSeconds > 1) {
        _remainingTime -= const Duration(seconds: 1);
        notifyListeners();
      } else {
        _remainingTime = Duration.zero;
        cancelTimer();
        notifyListeners();
        _onTimerFinished?.call();
      }
    });
  }

  void cancelTimer() {
    _timer?.cancel();
    _timer = null;
    _remainingTime = Duration.zero;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
