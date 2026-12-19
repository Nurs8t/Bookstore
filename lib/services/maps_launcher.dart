import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

enum MapsApp {
  apple('Apple Maps', Icons.map_outlined),
  google('Google Maps', Icons.public),
  twoGis('2GIS', Icons.location_city),
  yandex('Яндекс Карталар', Icons.navigation_outlined);

  const MapsApp(this.label, this.icon);

  final String label;
  final IconData icon;
}

class MapsLauncher {
  MapsLauncher._();

  static Uri routeUri(MapsApp app, double lat, double lng) {
    switch (app) {
      case MapsApp.apple:
        return Uri.https('maps.apple.com', '/', {'daddr': '$lat,$lng', 'dirflg': 'd'});
      case MapsApp.google:
        return Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': '$lat,$lng'});
      case MapsApp.twoGis:
        return Uri.parse('dgis://2gis.ru/routeSearch/rsType/car/to/$lng,$lat');
      case MapsApp.yandex:
        return Uri.https('yandex.kz', '/maps/', {'rtext': '~$lat,$lng', 'rtt': 'auto'});
    }
  }

  static Uri? webFallback(MapsApp app, double lat, double lng) =>
      app == MapsApp.twoGis ? Uri.parse('https://2gis.kz/geo/$lng,$lat') : null;

  static List<MapsApp> get ordered {
    final apple = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    return apple
        ? const [MapsApp.apple, MapsApp.google, MapsApp.twoGis, MapsApp.yandex]
        : const [MapsApp.google, MapsApp.twoGis, MapsApp.yandex, MapsApp.apple];
  }

  static Future<bool> open(MapsApp app, double lat, double lng) async {
    if (await _launch(routeUri(app, lat, lng))) return true;
    final fallback = webFallback(app, lat, lng);
    return fallback != null && await _launch(fallback);
  }

  static Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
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
              'Маршрут: қай қолданбада ашамыз?',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
          for (final app in MapsLauncher.ordered)
            ListTile(
              leading: Icon(app.icon),
              title: Text(app.label),
              subtitle: const Text('Осы жерге дейін маршрут салу'),
              trailing: const Icon(Icons.open_in_new, size: 20),
              onTap: () async {
                Navigator.pop(sheet);
                final ok = await MapsLauncher.open(app, latitude, longitude);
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
