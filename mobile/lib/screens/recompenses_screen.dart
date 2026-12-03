import 'package:flutter/material.dart';
import '../services/api_service.dart';

class RecompensesScreen extends StatefulWidget {
  const RecompensesScreen({Key? key}) : super(key: key);

  @override
  State<RecompensesScreen> createState() => _RecompensesScreenState();
}

class _RecompensesScreenState extends State<RecompensesScreen> {
  List<dynamic> _recompenses = [];
  int _mesPoints = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.getPoints();
      final cat = await ApiService.getCatalogueRecompenses();
      setState(() {
        _mesPoints = data['points'] ?? 0;
        _recompenses = cat;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _demander(dynamic rec) async {
    try {
      await ApiService.demanderRecompense(rec['id']);
      _load(); // Recharge pour mettre à jour les points
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Demande envoyée ! En attente de validation admin.')));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Boutique de récompenses')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Bandeau de points
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  color: Colors.blue.shade50,
                  child: Column(
                    children: [
                      const Text('Mes points disponibles',
                          style: TextStyle(fontSize: 16)),
                      Text('$_mesPoints',
                          style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue)),
                    ],
                  ),
                ),
                // Liste des récompenses
                Expanded(
                  child: _recompenses.isEmpty
                      ? const Center(
                          child: Text(
                              'Aucune récompense disponible pour le moment.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _recompenses.length,
                          itemBuilder: (context, index) {
                            final r = _recompenses[index];
                            final peutAcheter =
                                _mesPoints >= r['points_requis'] &&
                                    r['stock'] > 0;

                            return Card(
                              child: ListTile(
                                title: Text(r['nom'],
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                subtitle: Text(
                                    '${r['description']}\nStock: ${r['stock']} restant(s)'),
                                isThreeLine: true,
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('${r['points_requis']} pts',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.orange)),
                                    const SizedBox(height: 4),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: peutAcheter
                                            ? Colors.blue
                                            : Colors.grey,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                      ),
                                      onPressed: peutAcheter
                                          ? () => _demander(r)
                                          : null,
                                      child: const Text('Échanger',
                                          style: TextStyle(fontSize: 12)),
                                    )
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                )
              ],
            ),
    );
  }
}
