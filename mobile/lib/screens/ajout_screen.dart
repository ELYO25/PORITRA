import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';

class AjoutScreen extends StatefulWidget {
  const AjoutScreen({Key? key}) : super(key: key);

  @override
  State<AjoutScreen> createState() => _AjoutScreenState();
}

class _AjoutScreenState extends State<AjoutScreen> {
  final _nomController = TextEditingController();
  final _prixController = TextEditingController();
  final _telController = TextEditingController();
  String _type = 'public';
  bool _gratuit = true;
  bool _pmr = false;
  File? _image;
  bool _loading = false;

  Future<void> _choisirImage() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.camera, imageQuality: 50);
    if (picked != null) setState(() => _image = File(picked.path));
  }

  Future<void> _submit() async {
    if (_nomController.text.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Le nom est requis')));
      return;
    }

    setState(() => _loading = true);
    try {
      final pos = await LocationService.getPositionActuelle();
      if (pos == null) throw Exception('Position introuvable');

      String? photoUrl;
      if (_image != null) photoUrl = await ApiService.uploadPhoto(_image!);

      await ApiService.addToilette(
        lat: pos.latitude,
        lng: pos.longitude,
        nom: _nomController.text,
        type: _type,
        gratuit: _gratuit,
        prix: _gratuit ? null : int.tryParse(_prixController.text),
        pmr: _pmr,
        telephone: _telController.text.isEmpty ? null : _telController.text,
        photoUrl: photoUrl,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Toilette soumise pour validation !')));
        _nomController.clear();
        _prixController.clear();
        _telController.clear();
        setState(() {
          _image = null;
          _gratuit = true;
          _pmr = false;
          _type = 'public';
        });
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter une toilette')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
                controller: _nomController,
                decoration: const InputDecoration(labelText: 'Nom du lieu *')),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _type,
              items: ['public', 'commerce', 'station', 'restaurant', 'autre']
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v!),
              decoration: const InputDecoration(labelText: 'Type d\'endroit'),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
                title: const Text('Gratuit'),
                value: _gratuit,
                onChanged: (v) => setState(() => _gratuit = v)),
            if (!_gratuit)
              TextField(
                  controller: _prixController,
                  decoration: const InputDecoration(labelText: 'Prix (Ariary)'),
                  keyboardType: TextInputType.number),
            SwitchListTile(
                title: const Text('Accessible PMR'),
                value: _pmr,
                onChanged: (v) => setState(() => _pmr = v)),
            TextField(
                controller: _telController,
                decoration: const InputDecoration(
                    labelText: 'Téléphone du gérant (optionnel)'),
                keyboardType: TextInputType.phone),
            const SizedBox(height: 16),
            _image != null
                ? Image.file(_image!, height: 150)
                : OutlinedButton.icon(
                    onPressed: _choisirImage,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Prendre une photo')),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 50)),
                      onPressed: _submit,
                      child: const Text('Soumettre la toilette')),
            ),
          ],
        ),
      ),
    );
  }
}
