import 'dart:async';

class MatchTimer {
  MatchTimer({
    required int totalSeconds,
    required this.onTick,
    required this.onExpired,
  }) : _remainingSeconds = totalSeconds;

  final void Function(int remainingSeconds) onTick;
  final void Function() onExpired;

  Timer? _timer;
  int _remainingSeconds;
  bool _running = false;
  bool _disposed = false;

  int get remainingSeconds => _remainingSeconds;
  bool get isExpired => _remainingSeconds <= 0;

  String get formatted {
    final m = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void startOrResume() {
    if (_disposed || _running || _remainingSeconds <= 0) return;
    _running = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_disposed || !_running) {
        t.cancel();
        return;
      }
      _remainingSeconds = (_remainingSeconds - 1).clamp(0, 3600);
      onTick(_remainingSeconds);
      if (_remainingSeconds <= 0) {
        _running = false;
        t.cancel();
        onExpired();
      }
    });
  }

  void pause() {
    _running = false;
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    _disposed = true;
    pause();
  }
}
