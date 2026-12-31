import '../utils/constants.dart';
import 'tap_position.dart';

enum TapMode { single, multiple }

enum TapProfile {
  veryFast(50),
  fast(150),
  normal(500),
  slow(1000),
  custom(null);

  const TapProfile(this.intervalMs);
  final int? intervalMs;
}

class TapConfiguration {
  const TapConfiguration({
    required this.mode,
    required this.intervalMs,
    required this.positions,
    this.repetitions = 0,
    this.durationSeconds = 0,
    this.pauseBetweenSequencesMs = 0,
  });

  final TapMode mode;
  final int intervalMs;
  final List<TapPosition> positions;
  final int repetitions;
  final int durationSeconds;
  final int pauseBetweenSequencesMs;

  List<TapPosition> get activePositions =>
      positions.where((position) => position.enabled).toList(growable: false);

  List<TapPosition> get executionPositions {
    final active = activePositions;
    return mode == TapMode.single ? active.take(1).toList(growable: false) : active;
  }

  String? validate() {
    if (intervalMs < minTapIntervalMs || intervalMs > maxTapIntervalMs) {
      return 'Tap interval must be between $minTapIntervalMs and $maxTapIntervalMs ms.';
    }
    if (positions.isEmpty || positions.length > maxTapPositions) {
      return 'Add between 1 and $maxTapPositions tap positions.';
    }
    if (activePositions.isEmpty) return 'Enable at least one tap position.';
    if (positions.any((point) => point.x < 0 || point.y < 0)) {
      return 'Tap coordinates cannot be negative.';
    }
    if (repetitions < 0 || repetitions > 100000) {
      return 'Repetitions must be between 0 and 100000.';
    }
    if (durationSeconds < 0 || durationSeconds > 86400) {
      return 'Duration must be between 0 and 86400 seconds.';
    }
    if (pauseBetweenSequencesMs < 0 || pauseBetweenSequencesMs > 60000) {
      return 'Sequence pause must be between 0 and 60000 ms.';
    }
    return null;
  }
}
