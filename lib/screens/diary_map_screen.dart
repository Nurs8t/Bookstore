import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../blocs/diary/diary_cubit.dart';
import '../models/diary_entry.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import 'diary_screen.dart';

/// «Мен кітаптарды қайда оқыдым»: координаттары бар күнделік жазбалары картада.
///
///   DiaryCubit.state.geotagged ──▶ Marker (жазбаның суреті) ──тап──▶ төменгі парақ ──▶ толық бет
///
/// Карта плиткалары — OpenStreetMap (тегін, API кілтісіз). Жазбалардың өзі
/// офлайн (SQLite), тек карта суреті интернет арқылы жүктеледі.
class DiaryMapScreen extends StatelessWidget {
  const DiaryMapScreen({super.key});

  /// Карта ашылғандағы көрініс: бір нүкте болса — соған жақындатамыз,
  /// бірнешеу болса — бәрі экранға сыятындай масштаб.
  static MapOptions optionsFor(List<LatLng> points) {
    if (points.length == 1) {
      return MapOptions(initialCenter: points.first, initialZoom: 15);
    }
    return MapOptions(
      initialCameraFit: CameraFit.coordinates(
        coordinates: points,
        padding: const EdgeInsets.all(56),
        maxZoom: 16,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final diary = context.watch<DiaryCubit>().state;
    final entries = diary.geotagged;

    return Scaffold(
      appBar: AppBar(title: Text('Оқу картасы (${entries.length})')),
      body: entries.isEmpty
          ? const EmptyState(
              icon: Icons.location_off_outlined,
              title: 'Картада әзірге ештеңе жоқ',
              message: 'Күнделікке сурет қосқанда GPS координаттарын алсаңыз, жазба осы картада пайда болады.',
            )
          : FlutterMap(
              options: optionsFor([
                for (final e in entries) LatLng(e.location!.latitude, e.location!.longitude),
              ]),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  // OSM ережесі: сұраныста қолданбаның атауы болуы керек.
                  userAgentPackageName: 'kz.narxoz.kazakh_book_shop',
                ),
                MarkerLayer(
                  markers: [
                    for (final entry in entries)
                      Marker(
                        point: LatLng(entry.location!.latitude, entry.location!.longitude),
                        width: 56,
                        height: 56,
                        child: _PhotoMarker(
                          photoPath: diary.photoPathOf(entry),
                          onTap: () => _showEntry(context, entry, diary.photoPathOf(entry)),
                        ),
                      ),
                  ],
                ),
                const SimpleAttributionWidget(source: Text('OpenStreetMap contributors')),
              ],
            ),
    );
  }

  /// Маркерді басқанда: қысқаша ақпарат және «Ашу» батырмасы.
  void _showEntry(BuildContext context, DiaryEntry entry, String? photoPath) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 72,
                      height: 72,
                      child: DiaryPhoto(path: photoPath, cacheWidth: 216),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (entry.bookTitle != null)
                          Text(
                            '📖 ${entry.bookTitle}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: sheet.accent),
                          ),
                        Text(
                          '📍 ${entry.location!.shortLabel}\n${formatTimestamp(entry.createdAt)}',
                          style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DiaryEntryScreen(entry: entry, photoPath: photoPath),
                    ),
                  );
                },
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                icon: const Icon(Icons.open_in_full),
                label: const Text('Жазбаны ашу'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Картадағы дөңгелек маркер: жазбаның шағын суреті, ақ жиек және көлеңке.
class _PhotoMarker extends StatelessWidget {
  final String? photoPath;
  final VoidCallback onTap;

  const _PhotoMarker({required this.photoPath, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2))],
          color: AppTheme.primary,
        ),
        child: ClipOval(child: DiaryPhoto(path: photoPath, cacheWidth: 150)),
      ),
    );
  }
}
