import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class AdminStatsScreen extends StatefulWidget {
  const AdminStatsScreen({Key? key}) : super(key: key);

  @override
  State<AdminStatsScreen> createState() => _AdminStatsScreenState();
}

class _AdminStatsScreenState extends State<AdminStatsScreen> {
  Map<String, dynamic>? _stats;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.getAdminStats();
      setState(() {
        _stats = data;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child:
                      Text(_error!, style: const TextStyle(color: Colors.red)))
              : RefreshIndicator(
                  onRefresh: _loadStats,
                  child: _buildDashboard(),
                ),
    );
  }

  Widget _buildDashboard() {
    // Extraction des données renvoyées par le backend
    final tStatut = _stats?['toilettes_par_statut'] ?? {};
    final uRole = _stats?['utilisateurs_par_role'] ?? {};
    final signalements = _stats?['signalements_total'] ?? 0;
    final contributeurs = _stats?['contributeurs_uniques'] ?? 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Vue d\'ensemble',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),

        // Ligne 1 : Toilettes
        Row(
          children: [
            _buildStatCard(
              titre: 'Toilettes Actives',
              valeur: '${tStatut['actif'] ?? 0}',
              icone: Icons.check_circle,
              couleur: Colors.green,
            ),
            const SizedBox(width: 12),
            _buildStatCard(
              titre: 'À vérifier',
              valeur: '${tStatut['a_verifier'] ?? 0}',
              icone: Icons.hourglass_empty,
              couleur: Colors.orange,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Ligne 2 : Signalements et Contributeurs
        Row(
          children: [
            _buildStatCard(
              titre: 'Signalements',
              valeur: '$signalements',
              icone: Icons.warning,
              couleur: Colors.red,
            ),
            const SizedBox(width: 12),
            _buildStatCard(
              titre: 'Contributeurs',
              valeur: '$contributeurs',
              icone: Icons.people,
              couleur: Colors.blue,
            ),
          ],
        ),

        const SizedBox(height: 32),
        const Text('Utilisateurs',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),

        // Détail des utilisateurs
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person, color: Colors.grey),
                title: const Text('Utilisateurs standards'),
                trailing: Text('${uRole['user'] ?? 0}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.security, color: Colors.orange),
                title: const Text('Modérateurs'),
                trailing: Text('${uRole['moderateur'] ?? 0}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              const Divider(height: 1),
              ListTile(
                leading:
                    const Icon(Icons.admin_panel_settings, color: Colors.blue),
                title: const Text('Administrateurs'),
                trailing: Text('${uRole['admin'] ?? 0}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Widget réutilisable pour les cartes de statistiques
  Widget _buildStatCard(
      {required String titre,
      required String valeur,
      required IconData icone,
      required Color couleur}) {
    return Expanded(
      child: Card(
        elevation: 0,
        color: couleur.withOpacity(0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icone, color: couleur, size: 30),
              const SizedBox(height: 12),
              Text(valeur,
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: couleur)),
              const SizedBox(height: 4),
              Text(titre,
                  style: TextStyle(
                      fontSize: 14, color: Colors.black.withOpacity(0.7))),
            ],
          ),
        ),
      ),
    );
  }
}
