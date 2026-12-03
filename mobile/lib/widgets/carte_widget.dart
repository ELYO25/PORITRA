import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/toilette.dart';

class CarteWidget extends StatefulWidget {
  final List<Toilette> toilettes;
  final double currentLat;
  final double currentLng;
  final Toilette? toiletteSelectionnee;
  final Function(Toilette) onToiletteTap;

  const CarteWidget({
    Key? key,
    required this.toilettes,
    required this.currentLat,
    required this.currentLng,
    this.toiletteSelectionnee,
    required this.onToiletteTap,
  }) : super(key: key);

  @override
  State<CarteWidget> createState() => _CarteWidgetState();
}

class _CarteWidgetState extends State<CarteWidget> {
  final MapController _mapController = MapController();

  @override
  void didUpdateWidget(covariant CarteWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Si la sélection change, on recentre la carte sur la nouvelle toilette
    if (widget.toiletteSelectionnee != null &&
        widget.toiletteSelectionnee!.id != oldWidget.toiletteSelectionnee?.id) {
      _mapController.move(
        LatLng(widget.toiletteSelectionnee!.latitude,
            widget.toiletteSelectionnee!.longitude),
        16.0, // On zoome un peu plus
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: LatLng(widget.currentLat, widget.currentLng),
        initialZoom: 15.0,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.poritra.app',
        ),
        MarkerLayer(
          markers: [
            // Position de l'utilisateur (Bleu)
            Marker(
              point: LatLng(widget.currentLat, widget.currentLng),
              width: 40,
              height: 40,
              child:
                  const Icon(Icons.my_location, color: Colors.blue, size: 30),
            ),
            // Marqueurs des toilettes
            ...widget.toilettes.map((t) {
              final isSelected = widget.toiletteSelectionnee?.id == t.id;
              return Marker(
                point: LatLng(t.latitude, t.longitude),
                width: isSelected ? 50 : 40,
                height: isSelected ? 50 : 40,
                child: GestureDetector(
                  onTap: () => widget.onToiletteTap(t),
                  child: Icon(
                    Icons.location_on,
                    // La toilette sélectionnée passe en bleu foncé, les autres en rouge
                    color: isSelected ? Colors.blue.shade900 : Colors.red,
                    size: isSelected ? 45 : 35,
                  ),
                ),
              );
            }),
          ],
        ),
      ],
    );
  }
}
