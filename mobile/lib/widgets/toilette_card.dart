import 'package:flutter/material.dart';
import '../models/toilette.dart';

class ToiletteCard extends StatelessWidget {
  final Toilette toilette;
  final VoidCallback onTap;

  const ToiletteCard({Key? key, required this.toilette, required this.onTap})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade50,
          child: const Icon(Icons.wc, color: Colors.blue),
        ),
        title: Text(
          toilette.nom ?? 'Toilette sans nom',
          style: const TextStyle(
              fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        subtitle: Row(
          children: [
            Text(
                '${toilette.distanceFormatee} • ${toilette.tempsMarcheFormate}'),
            const SizedBox(width: 8),
            if (toilette.gratuit)
              const Text('Gratuit',
                  style: TextStyle(color: Colors.green, fontSize: 12))
            else
              Text('${toilette.prix} Ar',
                  style: const TextStyle(color: Colors.orange, fontSize: 12)),
          ],
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.black54),
      ),
    );
  }
}
