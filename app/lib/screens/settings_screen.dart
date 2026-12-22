import 'package:flutter/material.dart';

import '../api.dart';
import '../settings.dart';
import '../strings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _url = TextEditingController();
  String _lang = 'en';
  ThemeMode _mode = ThemeMode.system;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final url = await Settings.serverUrl();
    final lang = await Settings.language();
    final mode = await Settings.themeMode();
    if (!mounted) return;
    setState(() {
      _url.text = url;
      _lang = lang;
      _mode = mode;
    });
  }

  Future<void> _test() async {
    setState(() => _testing = true);
    final ok = await Api.health(_url.text.trim());
    if (!mounted) return;
    setState(() => _testing = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? '✅ ${L.t('connection_ok')}' : '❌ ${L.t('connection_fail')}'),
    ));
  }

  Future<void> _save() async {
    await Settings.setServerUrl(_url.text.trim());
    await Settings.setLanguage(_lang);
    await Settings.setThemeMode(_mode);
    themeMode.value = _mode; // the theme changes at once
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L.t('saved'))));
    Navigator.pop(context);
    L.lang.value = _lang; // the whole app switches language
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(L.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: L.t('server_url'),
              helperText: L.t('server_help'),
              helperMaxLines: 3,
              prefixIcon: const Icon(Icons.dns_outlined),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: _testing ? null : _test,
              icon: _testing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.wifi_tethering),
              label: Text(L.t('test_connection')),
            ),
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            value: _lang,
            decoration: InputDecoration(
              labelText: L.t('language'),
              helperText: L.t('language_help'),
              prefixIcon: const Icon(Icons.translate),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
            ),
            items: const [
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(value: 'fr', child: Text('Français')),
              DropdownMenuItem(value: 'ar', child: Text('العربية')),
            ],
            onChanged: (v) => setState(() => _lang = v ?? 'en'),
          ),
          const SizedBox(height: 20),
          Text(L.t('theme'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                icon: const Icon(Icons.brightness_auto),
                label: Text(L.t('theme_system')),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: const Icon(Icons.light_mode),
                label: Text(L.t('theme_light')),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: const Icon(Icons.dark_mode),
                label: Text(L.t('theme_dark')),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 28),
          FilledButton(onPressed: _save, child: Text(L.t('save'))),
        ],
      ),
    );
  }
}
