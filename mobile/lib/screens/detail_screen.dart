import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/toilette.dart';

class DetailScreen extends StatelessWidget {
  final Toilette toilette;

  const DetailScreen({Key? key, required this.toilette}) : super(key: key);

  Future<void> _ouvrirItineraire() async {
    // API Google Maps pour lancer un itinéraire
    final url = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${toilette.latitude},${toilette.longitude}');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Impossible d\'ouvrir Google Maps');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(toilette.nom ?? 'Détails')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image ou placeholder
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.wc, size: 80, color: Colors.blue),
            ),
            const SizedBox(height: 16),

            Text(
              toilette.nom ?? 'Toilette sans nom',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                const Icon(Icons.directions_walk, size: 20, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                    '${toilette.distanceFormatee} • ${toilette.tempsMarcheFormate} à pied'),
              ],
            ),
            const SizedBox(height: 16),

            // Badges
            Wrap(
              spacing: 8,
              children: [
                Chip(
                  label: Text(
                      toilette.gratuit ? 'Gratuit' : '${toilette.prix} Ar'),
                  backgroundColor: toilette.gratuit
                      ? Colors.green.shade100
                      : Colors.orange.shade100,
                ),
                Chip(
                  label: Text(
                      toilette.accessiblePmr ? 'Accessible PMR' : 'Non PMR'),
                  backgroundColor: toilette.accessiblePmr
                      ? Colors.blue.shade100
                      : Colors.grey.shade200,
                ),
                Chip(
                  label: Text('Type: ${toilette.type}'),
                  backgroundColor: Colors.grey.shade100,
                ),
              ],
            ),
            const SizedBox(height: 24),

            const Text('Horaires',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (toilette.horaires != null)
              ...toilette.horaires!.entries
                  .map((e) => Text('${e.key} : ${e.value}'))
            else
              const Text('Horaires non renseignés'),

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.directions),
                label: const Text('Lancer l\'itinéraire',
                    style: TextStyle(fontSize: 16)),
                onPressed: _ouvrirItineraire,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
