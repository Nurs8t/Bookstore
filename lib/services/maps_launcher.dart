import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

enum MapsApp {
  apple('Apple Maps', Icons.map_outlined),
  google('Google Maps', Icons.public),
  twoGis('2GIS', Icons.location_city);

  const MapsApp(this.label, this.icon);

  final String label;
  final IconData icon;
}

class MapsLauncher {
  MapsLauncher._();

  static Uri uriFor(MapsApp app, double lat, double lng, {String? label}) {
    final ll = '$lat,$lng';
    switch (app) {
      case MapsApp.apple:
        return Uri.https('maps.apple.com', '/', {
          'll': ll,
          'q': (label == null || label.isEmpty) ? ll : label,
        });
      case MapsApp.google:
        return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': ll});
      case MapsApp.twoGis:
        return Uri.parse('https://2gis.kz/geo/$lng,$lat');
    }
  }

  static List<MapsApp> get ordered {
    final apple = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    return apple
        ? const [MapsApp.apple, MapsApp.google, MapsApp.twoGis]
        : const [MapsApp.google, MapsApp.twoGis, MapsApp.apple];
  }

  static Future<bool> open(MapsApp app, double lat, double lng, {String? label}) async {
    try {
      return await launchUrl(
        uriFor(app, lat, lng, label: label),
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      debugPrint('Картаны ашу мүмкін болмады: $e');
      return false;
    }
  }
}

Future<void> showOpenInMapsSheet(
  BuildContext context, {
  required double latitude,
  required double longitude,
  String? label,
}) {
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Карталар қолданбасында ашу',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
          for (final app in MapsLauncher.ordered)
            ListTile(
              leading: Icon(app.icon),
              title: Text(app.label),
              subtitle: const Text('Маршрут салуға болады'),
              trailing: const Icon(Icons.open_in_new, size: 20),
              onTap: () async {
                Navigator.pop(sheet);
                final ok = await MapsLauncher.open(app, latitude, longitude, label: label);
                if (!ok) {
                  messenger.showSnackBar(SnackBar(content: Text('${app.label} ашылмады')));
                }
              },
            ),
        ],
      ),
    ),
  );
}
