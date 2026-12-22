import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class AdminBusinessSettingsPage extends StatefulWidget {
  const AdminBusinessSettingsPage({super.key});

  @override
  State<AdminBusinessSettingsPage> createState() =>
      _AdminBusinessSettingsPageState();
}

class _AdminBusinessSettingsPageState extends State<AdminBusinessSettingsPage> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic> _settings = {};
  bool _isLoading = true;
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    _fetchSettings();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _fetchSettings() async {
    setState(() => _isLoading = true);
    try {
      final response = await _apiService.getSettings();
      if (!mounted) return;
      if (response['success'] == true) {
        setState(() {
          _settings = response['settings'] ?? {};
          _controllers.forEach((_, c) => c.dispose());
          _controllers.clear();
          _settings.forEach(
            (k, v) =>
                _controllers[k] = TextEditingController(text: v.toString()),
          );
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    final Map<String, dynamic> updates = {};
    _controllers.forEach((k, c) => updates[k] = c.text);
    setState(() => _isLoading = true);
    try {
      final res = await _apiService.updateSettings(updates);
      if (res['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Saved successfully')),
          );
        }
        await _fetchSettings();
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('BUSINESS SETTINGS')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                ..._controllers.keys.map(
                  (k) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: TextField(
                      controller: _controllers[k],
                      decoration: InputDecoration(
                        labelText: k.toUpperCase(),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _saveSettings,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.all(18),
                  ),
                  child: const Text(
                    'SAVE SETTINGS',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
    );
  }
}
