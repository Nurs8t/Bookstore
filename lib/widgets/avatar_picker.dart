import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../providers/avatar_provider.dart';
import '../services/media_service.dart';
import '../utils/app_theme.dart';

/// Профиль суреті + 📷 батырмасы. Басқанда төменгі парақ:
/// «Камерамен түсіру» / «Галереядан таңдау» / «Суретті өшіру».
///
/// Камера рұқсаты, «қайта сұрамау», камерасыз құрылғы — бәрі MediaService-те
/// (Оқырман күнделігімен бірдей логика).
class AvatarPicker extends StatefulWidget {
  const AvatarPicker({super.key, required this.initials, this.radius = 54, this.media});

  final String initials;
  final double radius;

  /// Тесттерде ауыстыру үшін.
  final MediaService? media;

  @override
  State<AvatarPicker> createState() => _AvatarPickerState();
}

class _AvatarPickerState extends State<AvatarPicker> {
  late final MediaService _media = widget.media ?? MediaService();
  bool _busy = false;

  Future<void> _choose() async {
    final hasAvatar = context.read<AvatarProvider>().hasAvatar;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Профиль суреті', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Камерамен түсіру'),
              onTap: () => Navigator.pop(sheet, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Галереядан таңдау'),
              onTap: () => Navigator.pop(sheet, 'gallery'),
            ),
            if (hasAvatar)
              ListTile(
                leading: Icon(Icons.delete_outline, color: Colors.red.shade400),
                title: Text('Суретті өшіру', style: TextStyle(color: Colors.red.shade400)),
                onTap: () => Navigator.pop(sheet, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;

    final avatars = context.read<AvatarProvider>();
    if (action == 'remove') {
      await avatars.remove();
      return;
    }

    setState(() => _busy = true);
    final result = await _media.pick(action == 'camera' ? ImageSource.camera : ImageSource.gallery);
    if (!mounted) return;
    switch (result) {
      case MediaPicked(:final path):
        try {
          await avatars.setFromPicked(path);
        } catch (e) {
          _snack('Суретті сақтау мүмкін болмады');
        }
      case MediaCancelled():
        break;
      case MediaPermissionDenied(:final permanently):
        if (permanently) {
          _snack('Камераға рұқсат жоқ. Баптаулардан қосыңыз.', action: MediaService.openAppSettings);
        } else {
          _snack('Камераға рұқсат берілмеді');
        }
      case MediaUnavailable(:final message):
        _snack(message);
    }
    if (mounted) setState(() => _busy = false);
  }

  void _snack(String text, {Future<bool> Function()? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        action: action == null ? null : SnackBarAction(label: 'Ашу', onPressed: () => action()),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final path = context.watch<AvatarProvider>().path;
    final r = widget.radius;

    return Semantics(
      button: true,
      label: 'Профиль суретін өзгерту',
      child: GestureDetector(
        onTap: _busy ? null : _choose,
        child: SizedBox(
          width: r * 2 + 8,
          height: r * 2 + 8,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Карамель жиек
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.primary, width: 2.5),
                ),
                child: CircleAvatar(
                  radius: r,
                  backgroundColor: AppTheme.primaryLight,
                  foregroundImage: path == null ? null : FileImage(File(path)),
                  onForegroundImageError: path == null ? null : (_, __) {},
                  child: Text(
                    widget.initials,
                    style: TextStyle(fontSize: r * 0.6, color: AppTheme.primary, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              if (_busy)
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: DecoratedBox(
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.black38),
                      child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                    ),
                  ),
                ),
              // 📷 батырмасы — оң жақ төменде
              Positioned(
                right: 0,
                bottom: 2,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: context.surfaceCard, width: 2.5),
                  ),
                  child: const Icon(Icons.photo_camera, size: 17, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
