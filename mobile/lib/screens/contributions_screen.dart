import 'package:flutter/material.dart';
import 'package:poritra/screens/recompenses_screen.dart';
import '../services/api_service.dart';
import '../services/cache_service.dart';
import 'auth_screen.dart';

class ContributionsScreen extends StatefulWidget {
  const ContributionsScreen({Key? key}) : super(key: key);

  @override
  State<ContributionsScreen> createState() => _ContributionsScreenState();
}

class _ContributionsScreenState extends State<ContributionsScreen> {
  Map<String, dynamic>? _data;
  List<dynamic> _contributions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final pointsData = await ApiService.getPoints();
      final contribs = await ApiService.getMesContributions();
      setState(() {
        _data = pointsData;
        _contributions = contribs;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _logout() async {
    await CacheService.clearAuth();
    if (mounted)
      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const AuthScreen()),
          (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon Profil'),
        actions: [
          IconButton(
              icon: const Icon(Icons.logout, color: Colors.red),
              onPressed: _logout)
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Remplace la Card des points actuelle par celle-ci :
                  Card(
                    color: Colors.blue.shade50,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          const Text('Mes Points de Contribution',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          Text('${_data?['points'] ?? 0}',
                              style: const TextStyle(
                                  fontSize: 48,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue)),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const RecompensesScreen()));
                            },
                            icon: const Icon(Icons.card_giftcard),
                            label: const Text('Voir les récompenses'),
                          )
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('Mes contributions',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_contributions.isEmpty)
                    const Text('Aucune contribution pour le moment.'),
                  ..._contributions.map((c) => Card(
                        child: ListTile(
                          title: Text(c['nom'] ?? 'Sans nom'),
                          subtitle: Text(
                              'Statut: ${c['statut'].toString().replaceAll('_', ' ')}'),
                          trailing: Icon(
                            c['statut'] == 'actif'
                                ? Icons.check_circle
                                : (c['statut'] == 'rejete'
                                    ? Icons.cancel
                                    : Icons.hourglass_empty),
                            color: c['statut'] == 'actif'
                                ? Colors.green
                                : (c['statut'] == 'rejete'
                                    ? Colors.red
                                    : Colors.orange),
                          ),
                        ),
                      )),
                ],
              ),
            ),
    );
  }
}
