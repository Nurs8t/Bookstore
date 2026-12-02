import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../blocs/diary/diary_cubit.dart';
import '../models/diary_entry.dart';
import '../services/maps_launcher.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import 'diary_screen.dart';

/// Карта қабаты: көше картасы немесе спутник (+ жер атаулары).
enum MapLayer {
  streets('Карта', Icons.map_outlined, '© OpenStreetMap contributors'),
  satellite('Спутник', Icons.satellite_alt_outlined, '© Esri, Maxar, Earthstar Geographics');

  const MapLayer(this.label, this.icon, this.attribution);

  final String label;
  final IconData icon;
  final String attribution;
}

/// «Мен кітаптарды қайда оқыдым»: координаттары бар күнделік жазбалары картада.
///
///   DiaryCubit.state.geotagged ──▶ сурет-маркерлер + төмендегі карусель
///   карусельді сырғыту ──▶ карта сол нүктеге анимациямен ұшады
///   маркерді басу      ──▶ карусель сол жазбаға ауысады
///   «Маршрут»          ──▶ Apple Maps / Google Maps / 2GIS
///
/// Карта суреттері (плиткалар) — тегін, API кілтісіз: OpenStreetMap және Esri спутнигі.
/// Жазбалардың өзі офлайн (SQLite), интернет тек карта суреттеріне керек.
class DiaryMapScreen extends StatefulWidget {
  const DiaryMapScreen({super.key, this.focusEntryId});

  /// Жазба бетінен «Картада көру» басылса — сол жазба таңдалып ашылады.
  final int? focusEntryId;

  /// Карта ашылғандағы көрініс: бір нүкте болса — соған жақындатамыз,
  /// бірнешеу болса — бәрі экранға сыятындай масштаб.
  static MapOptions optionsFor(
    List<LatLng> points, {
    EdgeInsets padding = const EdgeInsets.all(56),
    VoidCallback? onMapReady,
  }) {
    const interaction = InteractionOptions(
      flags: InteractiveFlag.all & ~InteractiveFlag.rotate, // бұру өшірулі — солтүстік әрқашан жоғарыда
    );
    if (points.length == 1) {
      return MapOptions(
        initialCenter: points.first,
        initialZoom: 15,
        interactionOptions: interaction,
        onMapReady: onMapReady,
      );
    }
    return MapOptions(
      initialCameraFit: CameraFit.coordinates(coordinates: points, padding: padding, maxZoom: 16),
      interactionOptions: interaction,
      onMapReady: onMapReady,
    );
  }

  @override
  State<DiaryMapScreen> createState() => _DiaryMapScreenState();
}

class _DiaryMapScreenState extends State<DiaryMapScreen> with TickerProviderStateMixin {
  final MapController _map = MapController();
  late final PageController _pages;
  AnimationController? _flight;

  MapLayer _layer = MapLayer.streets;
  int _selected = 0;
  bool _ready = false;

  /// Төмендегі карусель картаның бір бөлігін жабады — масштабта соны ескереміз.
  static const EdgeInsets _fitPadding = EdgeInsets.fromLTRB(48, 96, 48, 230);

  @override
  void initState() {
    super.initState();
    final entries = context.read<DiaryCubit>().state.geotagged;
    final focus = entries.indexWhere((e) => e.id == widget.focusEntryId);
    _selected = focus == -1 ? 0 : focus;
    _pages = PageController(viewportFraction: 0.88, initialPage: _selected);
  }

  @override
  void dispose() {
    _flight?.dispose();
    _pages.dispose();
    _map.dispose();
    super.dispose();
  }

  static LatLng _pointOf(DiaryEntry e) => LatLng(e.location!.latitude, e.location!.longitude);

  /// Картаны [target] нүктесіне жұмсақ «ұшырып» апару (500 мс, ease-in-out).
  void _flyTo(LatLng target, {double? zoom}) {
    if (!_ready) return;
    _flight?.dispose();
    final camera = _map.camera;
    final lat = Tween(begin: camera.center.latitude, end: target.latitude);
    final lng = Tween(begin: camera.center.longitude, end: target.longitude);
    final z = Tween(begin: camera.zoom, end: zoom ?? camera.zoom);

    final controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    final curve = CurvedAnimation(parent: controller, curve: Curves.easeInOutCubic);
    controller.addListener(() {
      _map.move(LatLng(lat.evaluate(curve), lng.evaluate(curve)), z.evaluate(curve));
    });
    _flight = controller;
    controller.forward();
  }

  void _select(int index, List<DiaryEntry> entries, {bool fromMarker = false}) {
    if (index < 0 || index >= entries.length) return;
    setState(() => _selected = index);
    if (fromMarker && _pages.hasClients) {
      _pages.animateToPage(index, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
    final zoom = _ready ? (_map.camera.zoom < 14 ? 15.0 : null) : null;
    _flyTo(_pointOf(entries[index]), zoom: zoom);
  }

  void _fitAll(List<DiaryEntry> entries) {
    if (!_ready) return;
    _flight?.stop();
    if (entries.length == 1) {
      _flyTo(_pointOf(entries.first), zoom: 15);
      return;
    }
    _map.fitCamera(CameraFit.coordinates(
      coordinates: entries.map(_pointOf).toList(),
      padding: _fitPadding,
      maxZoom: 16,
    ));
  }

  void _zoomBy(double delta) {
    if (!_ready) return;
    final camera = _map.camera;
    _flyTo(camera.center, zoom: (camera.zoom + delta).clamp(3.0, 18.0));
  }

  @override
  Widget build(BuildContext context) {
    final diary = context.watch<DiaryCubit>().state;
    final entries = diary.geotagged;
    if (_selected >= entries.length) _selected = entries.isEmpty ? 0 : entries.length - 1;

    if (entries.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Оқу картасы')),
        body: const EmptyState(
          icon: Icons.location_off_outlined,
          title: 'Картада әзірге ештеңе жоқ',
          message: 'Күнделікке сурет қосқанда GPS координаттарын алсаңыз, жазба осы картада пайда болады.',
        ),
      );
    }

    // Таңдалған маркер ең соңында сызылады — басқаларының үстінде тұруы үшін.
    final order = [
      for (var i = 0; i < entries.length; i++)
        if (i != _selected) i,
      _selected,
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Оқу картасы · ${entries.length}')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: DiaryMapScreen.optionsFor(
              entries.map(_pointOf).toList(),
              padding: _fitPadding,
              onMapReady: () {
                _ready = true;
                if (widget.focusEntryId != null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _select(_selected, entries);
                  });
                }
              },
            ),
            children: [
              ..._tileLayers(_layer),
              MarkerLayer(
                markers: [
                  for (final i in order)
                    Marker(
                      point: _pointOf(entries[i]),
                      width: i == _selected ? 68 : 50,
                      height: i == _selected ? 68 : 50,
                      child: _PhotoMarker(
                        photoPath: diary.photoPathOf(entries[i]),
                        selected: i == _selected,
                        onTap: () => _select(i, entries, fromMarker: true),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // Жоғарыда: Карта / Спутник ауыстырғышы
          Positioned(
            top: 12,
            left: 12,
            right: 72,
            child: Align(
              alignment: Alignment.topLeft,
              child: _Glass(
                child: SegmentedButton<MapLayer>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    side: BorderSide.none,
                  ),
                  segments: [
                    for (final layer in MapLayer.values)
                      ButtonSegment(value: layer, icon: Icon(layer.icon), label: Text(layer.label)),
                  ],
                  selected: {_layer},
                  onSelectionChanged: (s) => setState(() => _layer = s.first),
                ),
              ),
            ),
          ),

          // Оң жақта: масштаб және «барлығын көрсету»
          Positioned(
            top: 12,
            right: 12,
            child: _Glass(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(tooltip: 'Жақындату', onPressed: () => _zoomBy(1), icon: const Icon(Icons.add)),
                  IconButton(tooltip: 'Алыстату', onPressed: () => _zoomBy(-1), icon: const Icon(Icons.remove)),
                  const SizedBox(width: 28, child: Divider(height: 8)),
                  IconButton(
                    tooltip: 'Барлық жазбаларды көрсету',
                    onPressed: () => _fitAll(entries),
                    icon: const Icon(Icons.fit_screen_outlined),
                  ),
                ],
              ),
            ),
          ),

          // Төменде: жазбалар каруселі және карта авторлығы
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8, bottom: 6),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Text(
                          _layer.attribution,
                          style: const TextStyle(fontSize: 10.5, color: Colors.black87),
                        ),
                      ),
                    ),
                  ),
                  DiaryEntriesCarousel(
                    entries: entries,
                    controller: _pages,
                    selectedIndex: _selected,
                    photoPathOf: diary.photoPathOf,
                    onPageChanged: (i) => _select(i, entries),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Көше картасы — бір қабат; спутник — сурет + үстіңгі жер атаулары (гибрид).
  List<Widget> _tileLayers(MapLayer layer) {
    const agent = 'kz.narxoz.kazakh_book_shop';
    switch (layer) {
      case MapLayer.streets:
        return [
          TileLayer(
            key: const ValueKey('streets'),
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: agent, // OSM ережесі: сұраныста қолданба атауы болуы керек
            maxNativeZoom: 19,
          ),
        ];
      case MapLayer.satellite:
        return [
          TileLayer(
            key: const ValueKey('satellite'),
            urlTemplate:
                'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
            userAgentPackageName: agent,
            maxNativeZoom: 18,
          ),
          TileLayer(
            key: const ValueKey('labels'),
            urlTemplate:
                'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
            userAgentPackageName: agent,
            maxNativeZoom: 18,
          ),
        ];
    }
  }
}

/// Картаның үстіндегі жартылай мөлдір «шыны» панель.
class _Glass extends StatelessWidget {
  final Widget child;

  const _Glass({required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.surfaceCard.withValues(alpha: 0.92),
      elevation: 4,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Картадағы дөңгелек маркер: жазбаның суреті, ақ жиек, көлеңке.
/// Таңдалғаны үлкенірек және дүкен түсімен жиектелген.
class _PhotoMarker extends StatelessWidget {
  final String? photoPath;
  final bool selected;
  final VoidCallback onTap;

  const _PhotoMarker({required this.photoPath, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.primary,
          border: Border.all(color: selected ? AppTheme.primary : Colors.white, width: selected ? 4 : 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: selected ? 0.45 : 0.3),
              blurRadius: selected ? 12 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipOval(child: DiaryPhoto(path: photoPath, cacheWidth: 180)),
      ),
    );
  }
}

/// Картаның астындағы жазбалар каруселі. Сырғытқанда [onPageChanged] шақырылады —
/// экран картаны сол нүктеге апарады.
class DiaryEntriesCarousel extends StatelessWidget {
  const DiaryEntriesCarousel({
    super.key,
    required this.entries,
    required this.controller,
    required this.selectedIndex,
    required this.photoPathOf,
    required this.onPageChanged,
  });

  final List<DiaryEntry> entries;
  final PageController controller;
  final int selectedIndex;
  final String? Function(DiaryEntry) photoPathOf;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    // Қаріп өлшеміне қарай биіктік: үлкен қаріпте карточка да биіктейді.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return SizedBox(
      height: 90 + 44 * scale,
      child: PageView.builder(
        controller: controller,
        itemCount: entries.length,
        onPageChanged: onPageChanged,
        itemBuilder: (context, i) => AnimatedScale(
          duration: const Duration(milliseconds: 200),
          scale: i == selectedIndex ? 1 : 0.94,
          child: _EntryMapCard(entry: entries[i], photoPath: photoPathOf(entries[i])),
        ),
      ),
    );
  }
}

class _EntryMapCard extends StatelessWidget {
  final DiaryEntry entry;
  final String? photoPath;

  const _EntryMapCard({required this.entry, required this.photoPath});

  void _open(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DiaryEntryScreen(entry: entry, photoPath: photoPath)),
      );

  @override
  Widget build(BuildContext context) {
    final location = entry.location!;
    final grey = TextStyle(fontSize: 12, color: Colors.grey.shade600);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      elevation: 6,
      shadowColor: Colors.black38,
      color: context.surfaceCard,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: () => _open(context),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 92, child: DiaryPhoto(path: photoPath, cacheWidth: 276)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 6, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Карточка биіктігі тұрақты: мәтіндер Expanded ішінде, әрқайсысы Flexible —
                    // қаріп тым үлкен болса, мәтін қиылады, бірақ overflow болмайды.
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Text(
                              entry.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ),
                          if (entry.bookTitle != null)
                            Flexible(
                              child: Text(
                                '📖 ${entry.bookTitle}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12.5, color: context.accent),
                              ),
                            ),
                          Flexible(
                            child: Text(
                              '📍 ${entry.placeLabel ?? location.shortLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatTimestamp(entry.createdAt).substring(0, 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: grey,
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Маршрут (карталар қолданбасы)',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => showOpenInMapsSheet(
                            context,
                            latitude: location.latitude,
                            longitude: location.longitude,
                            label: entry.caption,
                          ),
                          icon: const Icon(Icons.directions, size: 20),
                        ),
                        IconButton(
                          tooltip: 'Жазбаны ашу',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _open(context),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
