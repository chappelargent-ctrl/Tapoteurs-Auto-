import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/tap_position.dart';
import 'native/platform_channel.dart';
import 'services/storage_service.dart';
import 'utils/app_translations.dart';
import 'widgets/app_components.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.create();
  runApp(AutoTapperApp(storage: storage));
}

class AutoTapperApp extends StatefulWidget {
  const AutoTapperApp({super.key, required this.storage});
  final StorageService storage;

  @override
  State<AutoTapperApp> createState() => _AutoTapperAppState();
}

class _AutoTapperAppState extends State<AutoTapperApp> {
  late String _language = widget.storage.language;
  late bool _darkMode = widget.storage.darkMode;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'AUTO TAPPER 2',
        debugShowCheckedModeBanner: false,
        themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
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
          storage: widget.storage,
          language: _language,
          darkMode: _darkMode,
          onLanguageChanged: (value) => setState(() => _language = value),
          onThemeChanged: (value) => setState(() => _darkMode = value),
        ),
      );
}

class AutoTapperHomePage extends StatefulWidget {
  const AutoTapperHomePage({
    super.key,
    required this.storage,
    required this.language,
    required this.darkMode,
    required this.onLanguageChanged,
    required this.onThemeChanged,
  });

  final StorageService storage;
  final String language;
  final bool darkMode;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<AutoTapperHomePage> createState() => _AutoTapperHomePageState();
}

class _AutoTapperHomePageState extends State<AutoTapperHomePage>
    with WidgetsBindingObserver {
  final _platform = PlatformChannel();
  late int _intervalMs = widget.storage.intervalMs.clamp(50, 2000).toInt();
  late double _opacity = widget.storage.opacity.clamp(.15, 1).toDouble();
  late int _tapCount = widget.storage.tapCount;
  late List<TapPosition> _positions = widget.storage.positions;
  String _mode = 'single';
  bool _isRunning = false;
  bool _isPaused = false;
  int _selectedTab = 0;
  Timer? _counterTimer;

  String tr(String key) => translate(widget.language, key);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _counterTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_isRunning) {
      _loadAccessibilityState();
    }
  }

  Future<void> _persist({String? language, bool? darkMode}) => widget.storage.save(
        intervalMs: _intervalMs,
        opacity: _opacity,
        language: language ?? widget.language,
        darkMode: darkMode ?? widget.darkMode,
        tapCount: _tapCount,
        positions: _positions,
      );

  Future<void> _loadAccessibilityState() async {
    try {
      final enabled = await _platform.isAccessibilityEnabled();
      if (!enabled && mounted && _isRunning) {
        setState(() {
          _isRunning = false;
          _isPaused = false;
        });
      }
    } on PlatformException {
      if (mounted) setState(() => _isRunning = false);
    }
  }

  Future<void> _toggleRunning() async {
    if (_isRunning) {
      await _stop();
      return;
    }
    try {
      if (!await _platform.isAccessibilityEnabled()) {
        _showInformation(tr('accessibility'), tr('accessibilityInfo'), action: () {
          _platform.openAccessibilitySettings();
        });
        return;
      }
      final count = await _platform.start(
        points: _positions,
        intervalMs: _intervalMs,
      );
      if (!mounted) return;
      setState(() {
        _tapCount = count;
        _isRunning = true;
        _isPaused = false;
      });
      _counterTimer?.cancel();
      _counterTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
        try {
          final count = await const MethodChannel('auto_tapper_2/native')
              .invokeMethod<int>('getTapCount');
          final isRunning = await _platform.isRunning();
          if (mounted && count != null) {
            setState(() => _tapCount = count);
            await widget.storage.saveTapCount(count);
          }
          if (!isRunning && mounted) {
            _counterTimer?.cancel();
            setState(() {
              _isRunning = false;
              _isPaused = false;
            });
          }
        } on PlatformException {
          await _stop();
        }
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      _showInformation(tr('stop'), error.message ?? error.code);
    } on ArgumentError catch (error) {
      if (!mounted) return;
      _showInformation(tr('settings'), error.message ?? 'Invalid configuration');
    }
  }

  Future<void> _stop() async {
    _counterTimer?.cancel();
    try {
      await _platform.stop();
    } on PlatformException catch (error) {
      if (mounted) _showInformation(tr('stop'), error.message ?? error.code);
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
      await _platform.setPaused(next);
      if (mounted) setState(() => _isPaused = next);
    } on PlatformException catch (error) {
      if (mounted) _showInformation(tr('stop'), error.message ?? error.code);
    }
  }

  void _updatePoint(int index, {int? x, int? y}) {
    setState(() => _positions[index] = _positions[index].copyWith(x: x, y: y));
    _persist();
  }

  void _showInformation(String title, String message, {VoidCallback? action}) {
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
              child: Text(tr('accessibility')),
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
                    trailing: widget.language == entry.key
                        ? const Icon(Icons.check_circle, color: appBlue)
                        : null,
                    onTap: () {
                      widget.onLanguageChanged(entry.key);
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
              label: tr('multiple'),
            ),
          ],
        ),
      );

  Widget _homePage() => ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          AppHeroCard(
            tapCount: _tapCount,
            status: _isRunning
                ? (_isPaused ? tr('paused') : tr('running'))
                : tr('ready'),
          ),
          const SizedBox(height: 18),
          Text(tr('modeHint'), style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ModeCard(
                  title: tr('single'),
                  icon: Icons.touch_app_rounded,
                  selected: _mode == 'single',
                  onTap: _isRunning
                      ? () {}
                      : () => setState(() {
                            _mode = 'single';
                            if (_positions.length > 1) {
                              _positions = [_positions.first];
                            }
                            _persist();
                          }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ModeCard(
                  title: tr('multiple'),
                  icon: Icons.grid_view_rounded,
                  selected: _mode == 'multiple',
                  onTap: _isRunning
                      ? () {}
                      : () => setState(() => _mode = 'multiple'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SettingsPanel(
            intervalLabel: tr('interval'),
            opacityLabel: tr('opacity'),
            intervalMs: _intervalMs.toDouble(),
            opacity: _opacity,
            onIntervalChanged: (value) {
              setState(() => _intervalMs = value.round());
              _persist();
            },
            onOpacityChanged: (value) {
              setState(() => _opacity = value);
              _persist();
            },
          ),
          const SizedBox(height: 18),
          ..._positionEditors(compact: true),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: tr('taps'),
                  value: '$_tapCount',
                  icon: Icons.ads_click_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: tr('interval'),
                  value: '$_intervalMs ms',
                  icon: Icons.timer_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _toggleRunning,
            icon: Icon(_isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded),
            label: Text(_isRunning ? tr('stop') : tr('start')),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(58),
              backgroundColor: _isRunning ? const Color(0xFFE34B55) : appBlue,
              foregroundColor: Colors.white,
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
          ),
          if (_isRunning) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _togglePause,
              icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
              label: Text(_isPaused ? 'Reprendre' : 'Pause'),
            ),
          ],
          const SizedBox(height: 14),
          AdPlaceholder(label: tr('ad')),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _showInformation(
              tr('instructions'),
              '${tr('accessibilityInfo')}\n\n'
              '1. Choisissez un mode et des coordonnées X/Y en pixels.\n'
              '2. Réglez l’intervalle entre 50 et 2000 ms.\n'
              '3. Activez manuellement le service dans Paramètres Android > Accessibilité.\n'
              '4. Revenez ici, démarrez, puis arrêtez à tout moment.',
            ),
            icon: const Icon(Icons.help_outline_rounded),
            label: Text(tr('instructions')),
          ),
        ],
      );

  Widget _settingsPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ListTile(
            leading: const Icon(Icons.accessibility_new_rounded),
            title: Text(tr('accessibility')),
            subtitle: Text(tr('accessibilityInfo')),
            onTap: _platform.openAccessibilitySettings,
          ),
          SwitchListTile(
            value: widget.darkMode,
            title: Text(tr('darkMode')),
            onChanged: (value) {
              widget.onThemeChanged(value);
              _persist(darkMode: value);
            },
          ),
          ListTile(
            leading: const Icon(Icons.layers_outlined),
            title: const Text('Autorisation de superposition'),
            subtitle: const Text('Aucun overlay flottant n’est requis pour les points X/Y saisis.'),
            onTap: _platform.openOverlaySettings,
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Réinitialiser le compteur'),
            onTap: _resetCounter,
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Confidentialité'),
            subtitle: const Text(
              'Les paramètres sont stockés sur cet appareil. Aucun contenu d’écran ni frappe clavier n’est collecté.',
            ),
            onTap: _isRunning ? null : _clearLocalData,
          ),
        ],
      );

  Future<void> _resetCounter() async {
    try {
      await _platform.resetTapCount();
      if (mounted) setState(() => _tapCount = 0);
      await _persist();
    } on PlatformException catch (error) {
      if (mounted) _showInformation(tr('settings'), error.message ?? error.code);
    }
  }

  Future<void> _clearLocalData() async {
    try {
      await widget.storage.clear();
      if (!mounted) return;
      setState(() {
        _intervalMs = 500;
        _opacity = .85;
        _tapCount = 0;
        _positions = const [TapPosition(x: 200, y: 400)];
        _mode = 'single';
      });
      widget.onLanguageChanged('fr');
      widget.onThemeChanged(false);
      await _persist(language: 'fr', darkMode: false);
      _showInformation('Confidentialité', 'Les données locales ont été supprimées.');
    } on PlatformException catch (error) {
      if (mounted) _showInformation(tr('settings'), error.message ?? error.code);
    }
  }

  Widget _customPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(tr('multiple'), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          ..._positionEditors(compact: false),
          if (_positions.length < 10)
            FilledButton.tonalIcon(
              onPressed: _isRunning
                  ? null
                  : () {
                      setState(() {
                        _positions.add(const TapPosition(x: 200, y: 400));
                        _mode = 'multiple';
                      });
                      _persist();
                    },
              icon: const Icon(Icons.add),
              label: Text(tr('addPoint')),
            ),
        ],
      );

  List<Widget> _positionEditors({required bool compact}) =>
      List<Widget>.generate(_positions.length, (index) {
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
                        decoration: const InputDecoration(labelText: 'X (px)'),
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
                        decoration: const InputDecoration(labelText: 'Y (px)'),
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
                        tooltip: position.enabled ? 'Désactiver' : 'Activer',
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
                          tooltip: 'Monter',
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
                          tooltip: 'Descendre',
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
      });
}
