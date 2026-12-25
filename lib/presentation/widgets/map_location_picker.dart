import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/graphql_client.dart';
import '../../core/api/graphql_queries.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

/// Centre par défaut : Lomé.
const LatLng _defaultCenter = LatLng(6.1319, 1.2228);

/// Lien « Affiner la position sur la carte (optionnel) », comme sur le site
/// web : ouvre une carte où l'on touche pour placer un repère.
/// Une fois la position choisie, affiche les coordonnées avec
/// « Modifier », « Retirer » et « Voir sur Google Maps ».
class MapLocationLink extends StatelessWidget {
  final double? latitude;
  final double? longitude;

  /// Ville saisie dans le formulaire, pour centrer la carte dessus.
  final String cityName;
  final void Function(double? latitude, double? longitude) onChanged;

  const MapLocationLink({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.cityName,
    required this.onChanged,
  });

  bool get _hasPosition => latitude != null && longitude != null;

  Future<void> _open(BuildContext context) async {
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => MapLocationPickerView(
          initial: _hasPosition ? LatLng(latitude!, longitude!) : null,
          cityName: cityName,
        ),
      ),
    );
    if (picked != null) onChanged(picked.latitude, picked.longitude);
  }

  Future<void> _openInGoogleMaps() async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasPosition) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSizes.spaceXsm),
        child: InkWell(
          onTap: () => _open(context),
          borderRadius: BorderRadius.circular(6),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.map_outlined, size: 15, color: AppColors.primary),
                SizedBox(width: 5),
                Text(
                  'Affiner la position sur la carte (optionnel)',
                  style: TextStyle(
                    fontSize: AppSizes.fontXsm,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: AppSizes.spaceXsm),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Position : ${latitude!.toStringAsFixed(5)}, '
                  '${longitude!.toStringAsFixed(5)}',
                  style: const TextStyle(
                    fontSize: AppSizes.fontXsm,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 14,
            children: [
              _action('Modifier', () => _open(context)),
              _action('Retirer', () => onChanged(null, null)),
              _action('Voir sur Google Maps', _openInGoogleMaps),
            ],
          ),
        ],
      ),
    );
  }

  Widget _action(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: AppSizes.fontXsm,
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            decorationColor: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

/// Écran plein écran : carte OpenStreetMap, on touche pour placer le repère.
class MapLocationPickerView extends StatefulWidget {
  final LatLng? initial;
  final String cityName;

  const MapLocationPickerView({super.key, this.initial, this.cityName = ''});

  @override
  State<MapLocationPickerView> createState() => _MapLocationPickerViewState();
}

class _MapLocationPickerViewState extends State<MapLocationPickerView> {
  final _mapController = MapController();
  LatLng? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
    if (widget.initial == null) _centerOnCity();
  }

  /// Centre la carte sur la ville saisie (coordonnées du référentiel API).
  Future<void> _centerOnCity() async {
    final name = widget.cityName.split(',').first.trim().toLowerCase();
    if (name.isEmpty) return;
    final res = await FindsApiClient.query(GraphQLQueries.villesCoordsQuery);
    if (!mounted) return;
    final villes = res.data?['villes'] as List? ?? [];
    for (final v in villes) {
      if ((v['nom'] as String? ?? '').trim().toLowerCase() == name) {
        final lat = (v['latitude'] as num?)?.toDouble();
        final lng = (v['longitude'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          _mapController.move(LatLng(lat, lng), 13);
        }
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Position sur la carte'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0.5,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.initial ?? _defaultCenter,
              initialZoom: widget.initial != null ? 15 : 12,
              onTap: (_, point) => setState(() => _selected = point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.finds',
              ),
              if (_selected != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selected!,
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        Icons.location_on_rounded,
                        size: 44,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
              const Align(
                alignment: Alignment.bottomRight,
                child: ColoredBox(
                  color: Color(0xCCFFFFFF),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 8),
                ],
              ),
              child: Text(
                _selected == null
                    ? 'Touchez la carte à l\'endroit exact du lieu.'
                    : 'Position : ${_selected!.latitude.toStringAsFixed(5)}, '
                          '${_selected!.longitude.toStringAsFixed(5)}',
                style: const TextStyle(fontSize: AppSizes.fontSm),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ElevatedButton(
            onPressed: _selected == null
                ? null
                : () => Navigator.of(context).pop(_selected),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Valider cette position',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}
