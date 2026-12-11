import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/open_library_work.dart';
import '../services/book_api_service.dart' show ApiException;
import '../services/open_library_service.dart';
import '../utils/app_theme.dart';

/// Кітап бетіндегі «Open Library-де» бөлімі: автордың әлемдік каталогтағы шығармалары.
///
/// Нағыз бұлттық REST API-ден (openlibrary.org) тірі сұраныс, 3 күй:
///   жүктелу (спиннер) → нәтиже (мұқабалар тізімі) → қате + «Қайта көру».
class OpenLibrarySection extends StatefulWidget {
  const OpenLibrarySection({super.key, required this.author, this.service});

  final String author;

  /// Тесттерде жалған сервис беру үшін.
  final OpenLibraryService? service;

  @override
  State<OpenLibrarySection> createState() => _OpenLibrarySectionState();
}

class _OpenLibrarySectionState extends State<OpenLibrarySection> {
  late final OpenLibraryService _service = widget.service ?? OpenLibraryService();

  bool _loading = true;
  String? _error;
  OpenLibraryResult? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.searchAuthor(widget.author);
      if (!mounted) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _open(OpenLibraryWork work) async {
    final ok = await launchUrl(Uri.parse(work.webUrl), mode: LaunchMode.externalApplication)
        .catchError((_) => false);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Сілтеме ашылмады')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.public, size: 20, color: context.accent),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Open Library-де (әлемдік каталог)',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'openlibrary.org REST API — ${widget.author}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 10),
        _buildBody(context),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    // 1) Жүктелу
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    // 3) Қате + «Қайта көру»
    final error = _error;
    if (error != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_off_outlined, color: Colors.red.shade400),
                const SizedBox(width: 10),
                Expanded(child: Text(error)),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Қайта көру'),
            ),
          ],
        ),
      );
    }

    // 2) Нәтиже
    final result = _result!;
    if (result.works.isEmpty) {
      return Text(
        'Бұл автордың шығармалары Open Library-де табылмады.',
        style: TextStyle(color: Colors.grey.shade600),
      );
    }

    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Табылды: ${result.total} шығарма («${result.query}»)',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 150 + 64 * scale,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: result.works.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _WorkCard(work: result.works[i], onTap: () => _open(result.works[i])),
          ),
        ),
      ],
    );
  }
}

class _WorkCard extends StatelessWidget {
  const _WorkCard({required this.work, required this.onTap});

  final OpenLibraryWork work;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cover = work.coverUrl;
    final placeholder = ColoredBox(
      color: Colors.brown.shade50,
      child: Icon(Icons.menu_book, size: 36, color: Colors.brown.shade300),
    );
    final grey = TextStyle(fontSize: 11.5, color: Colors.grey.shade600);

    return SizedBox(
      width: 112,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 112,
                height: 150,
                child: cover == null
                    ? placeholder
                    : Image.network(
                        cover,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => placeholder,
                        loadingBuilder: (context, child, progress) => progress == null ? child : placeholder,
                      ),
              ),
            ),
            const SizedBox(height: 6),
            // Биіктігі шектеулі — мәтін көп болса қиылады, overflow болмайды.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: Text(
                      work.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      [
                        if (work.firstPublishYear != null) '${work.firstPublishYear}',
                        '${work.editionCount} басылым',
                        if (work.hasKazakh) 'қаз.',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
