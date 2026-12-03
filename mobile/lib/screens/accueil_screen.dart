import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/toilette.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../services/cache_service.dart';
import '../widgets/toilette_card.dart';
import '../widgets/carte_widget.dart';
import 'detail_screen.dart';

class AccueilScreen extends StatefulWidget {
  const AccueilScreen({Key? key}) : super(key: key);

  @override
  State<AccueilScreen> createState() => _AccueilScreenState();
}

class _AccueilScreenState extends State<AccueilScreen> {
  bool _isLoading = true;
  String? _error;
  bool _isOffline = false; // Pour savoir si on lit le cache
  List<Toilette> _toilettes = [];
  Position? _position;
  Toilette? _toiletteSelectionnee;

  // Filtres
  bool? _filtreGratuit;
  bool? _filtrePmr;

  @override
  void initState() {
    super.initState();
    _chargerToilettes();
  }

  Future<void> _chargerToilettes() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _isOffline = false;
    });

    try {
      // 1. On essaie avec le GPS
      final position = await LocationService.getPositionActuelle();
      if (position == null) throw Exception("GPS introuvable");
      _position = position;

      // 2. On appelle l'API avec les filtres
      final toilettes = await ApiService.getToilettesFiltrees(
          position.latitude, position.longitude,
          gratuit: _filtreGratuit, pmr: _filtrePmr);

      setState(() {
        _toilettes = toilettes;
        if (toilettes.isNotEmpty) _toiletteSelectionnee = toilettes.first;
        _isLoading = false;
      });
    } catch (e) {
      // 3. En cas d'erreur (réseau ou GPS), on lit le CACHE
      await _chargerDepuisCache();
    }
  }

  Future<void> _chargerDepuisCache() async {
    final cachedJson = await CacheService.getToilettesCache();
    if (cachedJson != null) {
      final List list = jsonDecode(cachedJson)['toilettes'];
      final cachedToilettes =
          list.map((json) => Toilette.fromJson(json)).toList();

      setState(() {
        _toilettes = cachedToilettes;
        if (cachedToilettes.isNotEmpty)
          _toiletteSelectionnee = cachedToilettes.first;
        _isOffline = true; // Bannière hors-ligne
        _isLoading = false;
        _error = null;
      });
    } else {
      setState(() {
        _error = "Réseau indisponible et aucune donnée en cache.";
        _isLoading = false;
      });
    }
  }

  void _ouvrirDetail(Toilette t) {
    Navigator.push(context,
        MaterialPageRoute(builder: (context) => DetailScreen(toilette: t)));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Poritra',
              style:
                  TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          backgroundColor: Colors.white,
          elevation: 0,
          actions: [
            IconButton(
                icon: const Icon(Icons.refresh, color: Colors.blue),
                onPressed: _chargerToilettes)
          ],
          bottom: const TabBar(
            labelColor: Colors.blue,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.blue,
            tabs: [
              Tab(icon: Icon(Icons.map), text: 'Carte'),
              Tab(icon: Icon(Icons.list), text: 'Liste')
            ],
          ),
        ),
        body: Column(
          children: [
            if (_isOffline)
              Container(
                width: double.infinity,
                color: Colors.orange.shade100,
                padding: const EdgeInsets.all(8),
                child: const Text('Mode hors-ligne : données en cache',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.orange)),
              ),
            // BARRE DE FILTRES
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Gratuit'),
                    selected: _filtreGratuit == true,
                    onSelected: (val) {
                      setState(() {
                        _filtreGratuit = val ? true : null;
                      });
                      _chargerToilettes();
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Accessible PMR'),
                    selected: _filtrePmr == true,
                    onSelected: (val) {
                      setState(() {
                        _filtrePmr = val ? true : null;
                      });
                      _chargerToilettes();
                    },
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading)
      return const Center(child: CircularProgressIndicator(color: Colors.blue));
    if (_error != null)
      return Center(
          child: Text(_error!, style: const TextStyle(color: Colors.red)));
    if (_toilettes.isEmpty)
      return const Center(
          child: Text("Aucune toilette trouvée avec ces critères."));

    return TabBarView(
      children: [
        Stack(
          children: [
            if (_position != null)
              CarteWidget(
                toilettes: _toilettes,
                currentLat: _position!.latitude,
                currentLng: _position!.longitude,
                toiletteSelectionnee: _toiletteSelectionnee,
                onToiletteTap: (t) => setState(() => _toiletteSelectionnee = t),
              ),
            if (_toiletteSelectionnee != null)
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: InkWell(
                    onTap: () => _ouvrirDetail(_toiletteSelectionnee!),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                  child: Text(
                                      _toiletteSelectionnee!.nom ?? 'Toilette',
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold),
                                      maxLines: 1)),
                              Icon(Icons.navigation,
                                  color: Colors.blue.shade700)
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                              '${_toiletteSelectionnee!.distanceFormatee} • ${_toiletteSelectionnee!.tempsMarcheFormate} à pied',
                              style: const TextStyle(color: Colors.black54)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.circle,
                                  size: 10,
                                  color: _toiletteSelectionnee!.gratuit
                                      ? Colors.green
                                      : Colors.orange),
                              const SizedBox(width: 4),
                              Text(
                                  _toiletteSelectionnee!.gratuit
                                      ? 'Gratuit'
                                      : '${_toiletteSelectionnee!.prix} Ar',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: _toiletteSelectionnee!.gratuit
                                          ? Colors.green
                                          : Colors.orange)),
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        ListView.builder(
          itemCount: _toilettes.length,
          itemBuilder: (context, index) {
            final t = _toilettes[index];
            return ToiletteCard(
              toilette: t,
              onTap: () {
                setState(() => _toiletteSelectionnee = t);
                DefaultTabController.of(context).animateTo(0);
              },
            );
          },
        ),
      ],
    );
  }
}
