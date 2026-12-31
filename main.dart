import 'package:flutter/material.dart';
import 'widgets/app_components.dart';

void main() => runApp(const AutoTapperApp());

class AutoTapperApp extends StatelessWidget {
  const AutoTapperApp({super.key});

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF1687F8);
    return MaterialApp(
      title: 'AUTO TAPPER',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: blue),
        scaffoldBackgroundColor: const Color(0xFFF5F9FE),
        fontFamily: 'Roboto',
      ),
      home: const AutoTapperHomePage(),
    );
  }
}

class AutoTapperHomePage extends StatefulWidget {
  const AutoTapperHomePage({super.key});

  @override
  State<AutoTapperHomePage> createState() => _AutoTapperHomePageState();
}

class _AutoTapperHomePageState extends State<AutoTapperHomePage> {
  String _language = 'fr';
  String _mode = 'single';
  double _intervalMs = 500;
  double _opacity = 0.85;
  bool _isRunning = false;
  int _tapCount = 0;
  int _selectedTab = 0;

  static const _translations = <String, Map<String, String>>{
    'fr': {
      'home': 'Accueil', 'single': 'Mode unique', 'multiple': 'Mode multiple',
      'custom': 'Personnaliser', 'interval': 'Intervalle de clic',
      'opacity': 'Transparence du point', 'control': 'Barre de contrôle',
      'start': 'ACTIVER', 'stop': 'ARRÊTER', 'settings': 'Paramètres',
      'instructions': 'Instructions', 'taps': 'Tapotements',
      'ready': 'Prêt à démarrer', 'language': 'Langue',
      'ad': 'Espace publicitaire', 'modeHint': 'Choisissez un mode de tapotement.',
    },
    'en': {
      'home': 'Home', 'single': 'Single mode', 'multiple': 'Multiple mode',
      'custom': 'Customize', 'interval': 'Tap interval', 'opacity': 'Point opacity',
      'control': 'Control bar', 'start': 'START', 'stop': 'STOP',
      'settings': 'Settings', 'instructions': 'Instructions', 'taps': 'Taps',
      'ready': 'Ready to start', 'language': 'Language',
      'ad': 'Advertisement space', 'modeHint': 'Choose a tapping mode.',
    },
    'es': {
      'home': 'Inicio', 'single': 'Modo único', 'multiple': 'Modo múltiple',
      'custom': 'Personalizar', 'interval': 'Intervalo de toque',
      'opacity': 'Transparencia del punto', 'control': 'Barra de control',
      'start': 'ACTIVAR', 'stop': 'DETENER', 'settings': 'Ajustes',
      'instructions': 'Instrucciones', 'taps': 'Toques',
      'ready': 'Listo para comenzar', 'language': 'Idioma',
      'ad': 'Espacio publicitario', 'modeHint': 'Elige un modo de toque.',
    },
    'pt': {
      'home': 'Início', 'single': 'Modo único', 'multiple': 'Modo múltiplo',
      'custom': 'Personalizar', 'interval': 'Intervalo de toque',
      'opacity': 'Transparência do ponto', 'control': 'Barra de controle',
      'start': 'ATIVAR', 'stop': 'PARAR', 'settings': 'Configurações',
      'instructions': 'Instruções', 'taps': 'Toques',
      'ready': 'Pronto para começar', 'language': 'Idioma',
      'ad': 'Espaço publicitário', 'modeHint': 'Escolha um modo de toque.',
    },
    'hi': {
      'home': 'होम', 'single': 'एकल मोड', 'multiple': 'मल्टी मोड',
      'custom': 'अनुकूलित करें', 'interval': 'टैप अंतराल',
      'opacity': 'बिंदु पारदर्शिता', 'control': 'नियंत्रण पट्टी',
      'start': 'शुरू करें', 'stop': 'रोकें', 'settings': 'सेटिंग्स',
      'instructions': 'निर्देश', 'taps': 'टैप',
      'ready': 'शुरू करने के लिए तैयार', 'language': 'भाषा',
      'ad': 'विज्ञापन स्थान', 'modeHint': 'टैप मोड चुनें।',
    },
  };

  String tr(String key) => _translations[_language]?[key] ?? _translations['fr']![key]!;

  void _chooseLanguage() {
    const languages = {'fr': 'Français', 'en': 'English', 'es': 'Español',
      'pt': 'Português', 'hi': 'हिन्दी'};
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Choisir une langue / Choose language')),
            ...languages.entries.map((entry) => ListTile(
              title: Text(entry.value),
              trailing: _language == entry.key
                  ? const Icon(Icons.check_circle, color: Color(0xFF1687F8))
                  : null,
              onTap: () {
                setState(() => _language = entry.key);
                Navigator.pop(sheetContext);
              },
            )),
          ],
        ),
      ),
    );
  }

  void _showInformation(String title, String message) {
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
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('AUTO TAPPER',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5)),
        centerTitle: true,
        leading: IconButton(
          tooltip: tr('settings'),
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => setState(() => _selectedTab = 1),
        ),
        actions: [
          IconButton(
            tooltip: tr('language'),
            icon: const Icon(Icons.language_rounded),
            onPressed: _chooseLanguage,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          children: [
            AppHeroCard(
              tapCount: _tapCount,
              status: _isRunning ? tr('stop') : tr('ready'),
            ),
            const SizedBox(height: 18),
            Text(tr('modeHint'), style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: ModeCard(
                  title: tr('single'), icon: Icons.touch_app_rounded,
                  selected: _mode == 'single',
                  onTap: () => setState(() => _mode = 'single'),
                )),
                const SizedBox(width: 10),
                Expanded(child: ModeCard(
                  title: tr('multiple'), icon: Icons.grid_view_rounded,
                  selected: _mode == 'multiple',
                  onTap: () => setState(() => _mode = 'multiple'),
                )),
              ],
            ),
            const SizedBox(height: 18),
            SettingsPanel(
              intervalLabel: tr('interval'),
              opacityLabel: tr('opacity'),
              intervalMs: _intervalMs,
              opacity: _opacity,
              onIntervalChanged: (value) => setState(() => _intervalMs = value),
              onOpacityChanged: (value) => setState(() => _opacity = value),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: StatCard(
                  label: tr('taps'),
                  value: '$_tapCount',
                  icon: Icons.ads_click_rounded,
                )),
                const SizedBox(width: 12),
                Expanded(child: StatCard(
                  label: 'Intervalle',
                  value: '${_intervalMs.round()} ms',
                  icon: Icons.timer_outlined,
                )),
              ],
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () {
                setState(() => _isRunning = !_isRunning);
                if (_isRunning) {
                  _showInformation(
                    'Prototype d’interface',
                    'Le bouton change ici l’état visuel uniquement. '
                    'L’agent devra connecter le moteur natif Android et '
                    'implémenter uniquement les usages autorisés. iOS ne '
                    'permet pas le tapotement global dans les autres apps.',
                  );
                }
              },
              icon: Icon(_isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded),
              label: Text(_isRunning ? tr('stop') : tr('start')),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(58),
                backgroundColor: _isRunning ? const Color(0xFFE34B55) : const Color(0xFF1687F8),
                foregroundColor: Colors.white,
                textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
            ),
            const SizedBox(height: 14),
            AdPlaceholder(label: tr('ad')),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: OutlinedButton.icon(
                  onPressed: () => _showInformation(
                    tr('instructions'),
                    '1. Choisissez un mode.\\n'
                    '2. Réglez l’intervalle et la transparence.\\n'
                    '3. Autorisez les fonctions système si elles sont disponibles.\\n'
                    '4. Démarrez et arrêtez depuis le contrôle prévu.',
                  ),
                  icon: const Icon(Icons.help_outline_rounded),
                  label: Text(tr('instructions')),
                )),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton.icon(
                  onPressed: _chooseLanguage,
                  icon: const Icon(Icons.translate_rounded),
                  label: Text(tr('language')),
                )),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded), label: tr('home')),
          NavigationDestination(icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded), label: tr('settings')),
          NavigationDestination(icon: const Icon(Icons.tune_rounded),
            selectedIcon: const Icon(Icons.tune_rounded), label: tr('custom')),
        ],
      ),
    );
  }
}
