import '../models/tap_configuration.dart';
import '../native/platform_channel.dart';

class AutoTapService {
  AutoTapService(this._platform);

  final PlatformChannel _platform;

  Future<int> start(TapConfiguration configuration) =>
      _platform.start(configuration: configuration);

  Future<void> stop() => _platform.stop();
  Future<void> pause(bool value) => _platform.setPaused(value);
  Future<bool> get isRunning => _platform.isRunning();
  Future<Map<String, int>> getStatistics() => _platform.getStatistics();
}
