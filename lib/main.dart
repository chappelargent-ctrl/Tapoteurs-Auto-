import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/tap_position.dart';
import 'models/tap_configuration.dart';
import 'native/platform_channel.dart';
import 'screens/about_screen.dart';
import 'screens/custom_screen.dart';
import 'screens/home_screen.dart';
import 'screens/instructions_screen.dart';
import 'screens/settings_screen.dart';
import 'providers/app_provider.dart';
import 'services/accessibility_service.dart';
import 'services/auto_tap_service.dart';
import 'services/notifications_service.dart';
import 'services/overlay_service.dart';
import 'services/storage_service.dart';
import 'utils/app_translations.dart';
import 'utils/constants.dart';
import 'widgets/app_components.dart';

TapProfile _profileForInterval(int interval) => switch (interval) {
      50 => TapProfile.veryFast,
      150 => TapProfile.fast,
      500 => TapProfile.normal,
      1000 => TapProfile.slow,
      _ => TapProfile.custom,
    };

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.create();
  runApp(AutoTapperApp(provider: AppProvider(storage)));
}

class AutoTapperApp extends StatefulWidget {
  const AutoTapperApp({super.key, required this.provider});
  final AppProvider provider;

  @override
  State<AutoTapperApp> createState() => _AutoTapperAppState();
}

class _AutoTapperAppState extends State<AutoTapperApp> {
  @override
  void dispose() {
    widget.provider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.provider,
        builder: (context, _) => MaterialApp(
        title: 'AUTO TAPPER 2',
        debugShowCheckedModeBanner: false,
        themeMode:
            widget.provider.darkMode ? ThemeMode.dark : ThemeMode.light,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: appBlue),
          scaffoldBackgroundColor: const Color(0xFFF5F9FE),
          fontFamily: 'Roboto',
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: appBlue,
            brightness: Brightness.dark,
          ),
        ),
        home: AutoTapperHomePage(
          storage: widget.provider.storage,
          provider: widget.provider,
        ),
      ),
    );
}

class AutoTapperHomePage extends StatefulWidget {
  const AutoTapperHomePage({
    super.key,
    required this.storage,
    required this.provider,
  });

  final StorageService storage;
  final AppProvider provider;

  @override
  State<AutoTapperHomePage> createState() => _AutoTapperHomePageState();
}

class _AutoTapperHomePageState extends State<AutoTapperHomePage>
    with WidgetsBindingObserver {
  final _platform = PlatformChannel();
  late final _accessibility = AccessibilityPermissionService(_platform);
  late final _autoTap = AutoTapService(_platform);
  late final _overlay = OverlayService(_platform);
  late final _notifications = NotificationsService(_platform);
  late int _intervalMs = widget.storage.intervalMs
      .clamp(minTapIntervalMs, maxTapIntervalMs)
      .toInt();
  late TapProfile _selectedProfile = TapProfile.values.firstWhere(
    (profile) => profile.name == widget.storage.profile,
    orElse: () => _profileForInterval(_intervalMs),
  );
  late double _opacity = widget.storage.opacity.clamp(.15, 1).toDouble();
  late int _tapCount = widget.storage.tapCount;
  late int _repetitions = widget.storage.repetitions;
  late int _durationSeconds = widget.storage.durationSeconds;
  late int _sequencePauseMs = widget.storage.pauseBetweenSequencesMs;
  int _sessionTapCount = 0;
  int _sessionCount = 0;
  int _durationMs = 0;
  late List<TapPosition> _positions = widget.storage.positions;
  late String _mode =
      widget.storage.mode == 'multiple' ? 'multiple' : 'single';
  bool _isRunning = false;
  bool _isPaused = false;
  bool _overlayVisible = false;
  bool _notificationsEnabled = false;
  int _selectedTab = 0;
  Timer? _counterTimer;

  String tr(String key) => translate(widget.provider.language, key);

  String _platformErrorText(PlatformException error) => switch (error.code) {
        'SERVICE_UNAVAILABLE' => tr('serviceUnavailable'),
        'INVALID_CONFIGURATION' => tr('invalidConfig'),
        'START_FAILED' => tr('startError'),
        'NO_ACTIVE_SESSION' => tr('noActiveSession'),
        'OVERLAY_PERMISSION_REQUIRED' => tr('overlayInfo'),
        'INVALID_OVERLAY_CONFIGURATION' => tr('invalidConfig'),
        'OVERLAY_START_FAILED' => tr('startError'),
        _ => error.message ?? error.code,
      };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _overlay.setEventHandlers(
      onPointChanged: (index, x, y) {
        if (!mounted || index < 0 || index >= _positions.length) return;
        if (_positions[index].x == x && _positions[index].y == y) return;
        setState(() {
          _positions[index] = _positions[index].copyWith(x: x, y: y);
        });
        _persist();
      },
      onStopped: () {
        if (mounted) setState(() => _overlayVisible = false);
      },
      onTapStateChanged: (running, paused) {
        if (!mounted) return;
        setState(() {
          _isRunning = running;
          _isPaused = running && paused;
        });
        if (running) {
          _startCounterPolling();
        } else {
          _counterTimer?.cancel();
          _counterTimer = null;
        }
      },
    );
    _refreshOverlayState();
    _refreshNotificationState();
    _loadAccessibilityState();
    _refreshStatistics();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _counterTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadAccessibilityState();
      _refreshOverlayState();
      _refreshNotificationState();
    }
  }

  Future<void> _persist({
    String? language,
    bool? darkMode,
    String? mode,
  }) async {
    try {
      await widget.storage.save(
        intervalMs: _intervalMs,
        opacity: _opacity,
        language: language ?? widget.provider.language,
        darkMode: darkMode ?? widget.provider.darkMode,
        mode: mode ?? _mode,
        profile: _selectedProfile.name,
        tapCount: _tapCount,
        positions: _positions,
        repetitions: _repetitions,
        durationSeconds: _durationSeconds,
        pauseBetweenSequencesMs: _sequencePauseMs,
      );
      if (_overlayVisible) {
        await _overlay.update(
          configuration: _currentConfiguration(),
          positions: _positions,
          opacity: _opacity,
          labels: _overlayLabels(),
        );
      }
    } on PlatformException catch (error) {
      if (mounted) _showInformation(tr('settings'), _platformErrorText(error));
    }
  }

  Future<void> _loadAccessibilityState() async {
    try {
      final enabled = await _accessibility.isEnabled;
      final running = enabled && await _autoTap.isRunning;
      final paused = running && await _autoTap.isPaused;
      if (!mounted) return;
      setState(() {
        _isRunning = running;
        _isPaused = paused;
      });
      if (running) {
        _startCounterPolling();
      } else {
        _counterTimer?.cancel();
        _counterTimer = null;
      }
    } on PlatformException {
      if (mounted) {
        setState(() {
          _isRunning = false;
          _isPaused = false;
        });
      }
    }
  }

  Future<void> _refreshOverlayState() async {
    try {
      final visible = await _overlay.isRunning;
      if (mounted && visible != _overlayVisible) {
        setState(() => _overlayVisible = visible);
      }
    } on PlatformException {
      if (mounted) setState(() => _overlayVisible = false);
    }
  }

  Future<void> _refreshNotificationState() async {
    try {
      final enabled = await _notifications.areEnabled;
      if (mounted && enabled != _notificationsEnabled) {
        setState(() => _notificationsEnabled = enabled);
      }
    } on PlatformException {
      if (mounted) setState(() => _notificationsEnabled = false);
    }
  }

  Future<void> _openNotificationSettings() async {
    try {
      await _notifications.openSettings();
    } on PlatformException catch (error) {
      if (mounted) {
        _showInformation(tr('notificationsLabel'), _platformErrorText(error));
      }
    }
  }

  TapConfiguration _currentConfiguration() => TapConfiguration(
        mode: _mode == 'single' ? TapMode.single : TapMode.multiple,
        positions: _positions,
        intervalMs: _intervalMs,
        repetitions: _repetitions,
        durationSeconds: _durationSeconds,
        pauseBetweenSequencesMs: _sequencePauseMs,
      );

  Map<String, String> _overlayLabels() => {
        'startLabel': tr('start'),
        'pauseLabel': tr('pause'),
        'resumeLabel': tr('resume'),
        'stopLabel': tr('stop'),
        'runningLabel': tr('overlayRunning'),
        'pausedLabel': tr('paused'),
        'hideTargetsLabel': tr('hideTargets'),
        'showTargetsLabel': tr('showTargets'),
        'tapCountLabel': tr('taps'),
        'readyLabel': tr('ready'),
        'overlayPermissionLostLabel': tr('overlayPermissionLost'),
        'enableAccessibilityFirstLabel': tr('enableAccessibilityFirst'),
        'activeTargetRequiredLabel': tr('activeTargetRequired'),
        'startSessionFirstLabel': tr('startSessionFirst'),
        'cannotStartLabel': tr('cannotStart'),
        'closeFloatingControlsLabel': tr('closeFloatingControls'),
      };

  Future<void> _toggleOverlayControls() async {
    if (_overlayVisible) {
      try {
        await _overlay.hide();
        if (mounted) setState(() => _overlayVisible = false);
      } on PlatformException catch (error) {
        if (mounted) {
          _showInformation(tr('overlayControls'), _platformErrorText(error));
        }
      }
      return;
    }
    if (!await _overlay.hasPermission) {
      _showInformation(
        tr('overlaySettings'),
        tr('overlayInfo'),
        actionLabel: tr('overlaySettings'),
        action: () => _overlay.openPermissionSettings(),
      );
      return;
    }
    try {
      final error = _currentConfiguration().validate();
      if (error != null) {
        _showInformation(tr('overlayControls'), tr('invalidConfig'));
        return;
      }
      await _overlay.show(
        configuration: _currentConfiguration(),
        positions: _positions,
        opacity: _opacity,
        labels: _overlayLabels(),
      );
      if (mounted) setState(() => _overlayVisible = true);
    } on PlatformException catch (error) {
      if (mounted) {
        _showInformation(tr('overlayControls'), _platformErrorText(error));
      }
    }
  }

  Future<void> _toggleRunning() async {
    if (_isRunning) {
      await _stop();
      return;
    }
    try {
      if (!await _accessibility.isEnabled) {
        _showInformation(tr('accessibility'), tr('accessibilityInfo'), action: () {
          _accessibility.openSettings();
        });
        return;
      }
      final count = await _autoTap.start(
        TapConfiguration(
          mode: _mode == 'single' ? TapMode.single : TapMode.multiple,
          positions: _positions,
          intervalMs: _intervalMs,
          repetitions: _repetitions,
          durationSeconds: _durationSeconds,
          pauseBetweenSequencesMs: _sequencePauseMs,
        ),
      );
      if (!mounted) return;
      setState(() {
        _tapCount = count;
        _isRunning = true;
        _isPaused = false;
      });
      _refreshStatistics();
      _startCounterPolling();
    } on PlatformException catch (error) {
      if (!mounted) return;
      _showInformation(tr('stop'), _platformErrorText(error));
    } on ArgumentError {
      if (!mounted) return;
      _showInformation(tr('settings'), tr('invalidConfig'));
    }
  }

  void _startCounterPolling() {
    _counterTimer?.cancel();
    _counterTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      try {
        final statistics = await _autoTap.getStatistics();
        final isRunning = await _autoTap.isRunning;
        final isPaused = isRunning && await _autoTap.isPaused;
        final count = statistics['totalTaps'] ?? _tapCount;
        if (mounted) {
          setState(() {
            _tapCount = count;
            _sessionTapCount = statistics['sessionTaps'] ?? _sessionTapCount;
            _sessionCount = statistics['sessions'] ?? _sessionCount;
            _durationMs = statistics['durationMs'] ?? _durationMs;
            _isPaused = isPaused;
          });
        }

        if (!isRunning && mounted) {
          _counterTimer?.cancel();
          _counterTimer = null;
          setState(() {
            _isRunning = false;
            _isPaused = false;
          });
        }
      } on PlatformException {
        await _stop();
      }
    });
  }

  Future<void> _refreshStatistics() async {
    try {
      final statistics = await _autoTap.getStatistics();
      if (!mounted) return;
      setState(() {
        _tapCount = statistics['totalTaps'] ?? _tapCount;
        _sessionTapCount = statistics['sessionTaps'] ?? 0;
        _sessionCount = statistics['sessions'] ?? 0;
        _durationMs = statistics['durationMs'] ?? 0;
      });
    } on PlatformException catch (error) {
      if (mounted) _showInformation(tr('settings'), _platformErrorText(error));
    }
  }

  Future<void> _stop() async {
    _counterTimer?.cancel();
    try {
      await _autoTap.stop();
      await _refreshStatistics();
    } on PlatformException catch (error) {
      if (mounted) _showInformation(tr('stop'), _platformErrorText(error));
    }
    if (!mounted) return;
    setState(() {
      _isRunning = false;
      _isPaused = false;
    });
    await _persist();
  }

  Future<void> _togglePause() async {
    final next = !_isPaused;
    try {
      await _autoTap.pause(next);
      if (mounted) setState(() => _isPaused = next);
    } on PlatformException catch (error) {
      if (mounted) _showInformation(tr('stop'), _platformErrorText(error));
    }
  }

  void _updatePoint(int index, {int? x, int? y}) {
    setState(() => _positions[index] = _positions[index].copyWith(x: x, y: y));
    _persist();
  }

  void _showInformation(
    String title,
    String message, {
    VoidCallback? action,
    String? actionLabel,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
          if (action != null)
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                action();
              },
              child: Text(actionLabel ?? tr('accessibility')),
            ),
        ],
      ),
    );
  }

  void _chooseLanguage() {
    const languages = {
      'fr': 'Français',
      'en': 'English',
      'es': 'Español',
      'pt': 'Português',
      'hi': 'हिन्दी',
    };
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: languages.entries
              .map((entry) => ListTile(
                    title: Text(entry.value),
                    trailing: widget.provider.language == entry.key
                        ? const Icon(Icons.check_circle, color: appBlue)
                        : null,
                    onTap: () {
                      widget.provider.setLanguage(entry.key);
                      _persist(language: entry.key);
                      Navigator.pop(sheetContext);
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text(
            'AUTO TAPPER 2',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: tr('language'),
              icon: const Icon(Icons.language_rounded),
              onPressed: _chooseLanguage,
            ),
          ],
        ),
        body: SafeArea(
          child: _selectedTab == 1
              ? _settingsPage()
              : _selectedTab == 2
                  ? _customPage()
                  : _homePage(),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedTab,
          onDestinationSelected: (index) => setState(() => _selectedTab = index),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: tr('home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: tr('settings'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.tune_rounded),
              selectedIcon: const Icon(Icons.tune_rounded),
              label: tr('custom'),
            ),
          ],
        ),
      );

  Widget _homePage() => HomeScreen(
        tapCount: _tapCount,
        sessionTapCount: _sessionTapCount,
        sessionCount: _sessionCount,
        sessionTapsLabel: tr('sessionTaps'),
        sessionsLabel: tr('sessions'),
        durationLabel: tr('duration'),
        durationValue: _formatDuration(_durationMs),
        status: _isRunning
            ? (_isPaused ? tr('paused') : tr('running'))
            : tr('ready'),
        mode: _mode,
        singleLabel: tr('single'),
        multipleLabel: tr('multiple'),
        canChangeMode: !_isRunning,
        modeHint: tr('modeHint'),
        intervalLabel: tr('interval'),
        opacityLabel: tr('opacity'),
        intervalMs: _intervalMs.toDouble(),
        opacity: _opacity,
        onModeChanged: (mode) {
          if (_isRunning) return;
          setState(() {
            _mode = mode;
          });
          _persist();
        },
        onIntervalChanged: (value) {
          setState(() {
            _intervalMs = value.round();
            _selectedProfile = _profileForInterval(_intervalMs);
          });
          _persist();
        },
        onOpacityChanged: (value) {
          setState(() => _opacity = value);
          _persist();
        },
        pointEditors: _homePositionEditors(),
        tapsLabel: tr('taps'),
        tapUnit: tr('tapUnit'),
        fastLabel: tr('fast'),
        slowLabel: tr('slow'),
        startLabel: tr('start'),
        stopLabel: tr('stop'),
        isRunning: _isRunning,
        isPaused: _isPaused,
        pauseLabel: tr('pause'),
        resumeLabel: tr('resume'),
        adLabel: tr('ad'),
        instructionsLabel: tr('instructions'),
        onStartStop: _toggleRunning,
        onPause: _togglePause,
        onInstructions: _openInstructions,
      );

  String _formatDuration(int milliseconds) {
    final seconds = milliseconds ~/ 1000;
    final minutesPart = (seconds ~/ 60).toString().padLeft(2, '0');
    final secondsPart = (seconds % 60).toString().padLeft(2, '0');
    return '$minutesPart:$secondsPart';
  }

  Widget _settingsPage() => SettingsScreen(
        darkMode: widget.provider.darkMode,
        isRunning: _isRunning,
        darkModeLabel: tr('darkMode'),
        profile: _selectedProfile,
        profileLabel: tr('profile'),
        profileNames: {
          TapProfile.veryFast: tr('veryFast'),
          TapProfile.fast: tr('fastProfile'),
          TapProfile.normal: tr('normal'),
          TapProfile.slow: tr('slowProfile'),
          TapProfile.custom: tr('personalized'),
        },
        repetitions: _repetitions,
        durationSeconds: _durationSeconds,
        sequencePauseMs: _sequencePauseMs,
        repetitionsLabel: tr('repetitions'),
        durationLabel: tr('durationLimit'),
        sequencePauseLabel: tr('sequencePause'),
        repetitionsHint: tr('repetitionsHint'),
        durationHint: tr('durationHint'),
        sequencePauseHint: tr('sequencePauseHint'),
        onRepetitionsChanged: (value) {
          setState(() => _repetitions = value);
          _persist();
        },
        onDurationChanged: (value) {
          setState(() => _durationSeconds = value);
          _persist();
        },
        onSequencePauseChanged: (value) {
          setState(() => _sequencePauseMs = value);
          _persist();
        },
        onProfileChanged: (profile) {
          final interval = profile.intervalMs;
          setState(() {
            _selectedProfile = profile;
            if (interval != null) _intervalMs = interval;
          });
          _persist();
        },
        accessibilityLabel: tr('accessibility'),
        accessibilityInfo: tr('accessibilityInfo'),
        overlayControlsLabel: tr('overlayControls'),
        overlayControlsInfo: tr('overlayInfo'),
        showFloatingControlsLabel: tr('showFloatingControls'),
        hideFloatingControlsLabel: tr('hideFloatingControls'),
        overlayVisible: _overlayVisible,
        notificationsLabel: tr('notificationsLabel'),
        notificationsInfo: tr('notificationsInfo'),
        notificationsState: tr(
          _notificationsEnabled ? 'notificationsEnabled' : 'notificationsDisabled',
        ),
        resetCounterLabel: tr('resetCounter'),
        privacyLabel: tr('privacy'),
        onAccessibilitySettings: _accessibility.openSettings,
        onOverlayControls: _toggleOverlayControls,
        onNotificationSettings: _openNotificationSettings,
        onResetCounter: _resetCounter,
        onPrivacy: _openAbout,
        onThemeChanged: (value) {
          widget.provider.setDarkMode(value);
          _persist(darkMode: value);
        },
      );

  Future<void> _resetCounter() async {
    try {
      await _platform.resetTapCount();
      if (mounted) setState(() => _tapCount = 0);
      await _persist();
    } on PlatformException catch (error) {
      if (mounted) _showInformation(tr('settings'), _platformErrorText(error));
    }
  }

  Future<void> _clearLocalData() async {
    try {
      if (_overlayVisible) await _overlay.hide();
      await widget.storage.clear();
      if (!mounted) return;
      setState(() {
        _overlayVisible = false;
        _intervalMs = 500;
        _selectedProfile = TapProfile.normal;
        _opacity = .85;
        _tapCount = 0;
        _sessionTapCount = 0;
        _sessionCount = 0;
        _durationMs = 0;
        _repetitions = 0;
        _durationSeconds = 0;
        _sequencePauseMs = 0;
        _positions = const [TapPosition(x: 200, y: 400)];
        _mode = 'single';
      });
      widget.provider.setLanguage('fr');
      widget.provider.setDarkMode(false);
      _showInformation(tr('privacy'), tr('dataCleared'));
    } on PlatformException catch (error) {
      if (mounted) _showInformation(tr('settings'), _platformErrorText(error));
    }
  }

  Widget _customPage() => CustomScreen(
        title: tr('custom'),
        pointEditors: _positionEditors(compact: false),
        canAdd: !_isRunning && _positions.length < maxTapPositions,
        addPointLabel: tr('addPoint'),
        onAddPoint: () {
          setState(() {
            _positions.add(const TapPosition(x: 200, y: 400));
            _mode = 'multiple';
          });
          _persist();
        },
      );

  void _openInstructions() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InstructionsScreen(translate: tr),
      ),
    );
  }

  void _openAbout() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AboutScreen(
          isRunning: _isRunning,
          onClearLocalData: _clearLocalData,
          translate: tr,
        ),
      ),
    );
  }

  List<Widget> _homePositionEditors() {
    if (_positions.isEmpty) return const [];
    if (_mode == 'multiple') return _positionEditors(compact: true);
    final selected = _positions.indexWhere((point) => point.enabled);
    return _positionEditors(
      compact: true,
      indices: [selected < 0 ? 0 : selected],
    );
  }

  List<Widget> _positionEditors({
    required bool compact,
    List<int>? indices,
  }) {
    final pointIndices =
        indices ?? List<int>.generate(_positions.length, (index) => index);
    return pointIndices.map((index) {
        final position = _positions[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: appBlue.withValues(alpha: _opacity),
                      child: Text('${index + 1}'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('x-$index-${position.x}'),
                        initialValue: '${position.x}',
                        enabled: !_isRunning,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: tr('coordinateX')),
                        onFieldSubmitted: (value) {
                          final parsed = int.tryParse(value);
                          if (parsed != null && parsed >= 0) {
                            _updatePoint(index, x: parsed);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('y-$index-${position.y}'),
                        initialValue: '${position.y}',
                        enabled: !_isRunning,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: tr('coordinateY')),
                        onFieldSubmitted: (value) {
                          final parsed = int.tryParse(value);
                          if (parsed != null && parsed >= 0) {
                            _updatePoint(index, y: parsed);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (!compact)
                  Wrap(
                    alignment: WrapAlignment.end,
                    children: [
                      IconButton(
                        tooltip: tr(position.enabled ? 'disablePoint' : 'enablePoint'),
                        onPressed: _isRunning
                            ? null
                            : () {
                                setState(() => _positions[index] = position
                                    .copyWith(enabled: !position.enabled));
                                _persist();
                              },
                        icon: Icon(position.enabled
                            ? Icons.visibility
                            : Icons.visibility_off),
                      ),
                      if (index > 0)
                        IconButton(
                          tooltip: tr('moveUp'),
                          onPressed: _isRunning
                              ? null
                              : () {
                                  setState(() {
                                    final current = _positions.removeAt(index);
                                    _positions.insert(index - 1, current);
                                  });
                                  _persist();
                                },
                          icon: const Icon(Icons.arrow_upward),
                        ),
                      if (index < _positions.length - 1)
                        IconButton(
                          tooltip: tr('moveDown'),
                          onPressed: _isRunning
                              ? null
                              : () {
                                  setState(() {
                                    final current = _positions.removeAt(index);
                                    _positions.insert(index + 1, current);
                                  });
                                  _persist();
                                },
                          icon: const Icon(Icons.arrow_downward),
                        ),
                      if (_positions.length > 1)
                        IconButton(
                          tooltip: tr('removePoint'),
                          onPressed: _isRunning
                              ? null
                              : () {
                                  setState(() => _positions.removeAt(index));
                                  _persist();
                                },
                          icon: const Icon(Icons.delete_outline),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      }).toList();
  }
}
