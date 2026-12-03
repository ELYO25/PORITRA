import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class AdminVerificationsScreen extends StatefulWidget {
  const AdminVerificationsScreen({Key? key}) : super(key: key);
  @override
  State<AdminVerificationsScreen> createState() =>
      _AdminVerificationsScreenState();
}

class _AdminVerificationsScreenState extends State<AdminVerificationsScreen> {
  List<dynamic> _toilettes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await ApiService.getAdminToilettes('a_verifier');
      setState(() {
        _toilettes = list;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _valider(String id) async {
    try {
      await ApiService.validerToilette(id);
      _load();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Validée ! Le contributeur gagne 10 points.')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_toilettes.isEmpty)
      return const Center(child: Text('Aucune toilette en attente.'));
    return ListView.builder(
      itemCount: _toilettes.length,
      itemBuilder: (context, index) {
        final t = _toilettes[index];
        return Card(
          child: ListTile(
            title: Text(t['nom'] ?? 'Sans nom'),
            subtitle: Text('Proposé par: ${t['contributeur'] ?? 'Inconnu'}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    onPressed: () => _valider(t['id'])),
                IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () {/* Logique de rejet */}),
              ],
            ),
          ),
        );
      },
    );
  }
}
