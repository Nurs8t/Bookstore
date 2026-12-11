import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/app_theme.dart';

/// Алғашқы ашылғандағы таныстыру (onboarding): 3 бет, PageView, нүктелер,
/// «Өткізу» және «Оқуды бастау». Бір рет көрсетіледі — белгі SharedPreferences-те.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.next});

  /// Таныстырудан кейінгі экран (әдетте кіру экраны).
  final WidgetBuilder next;

  static const String prefsKey = 'onboarding_done';

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int _index = 0;

  // Таныстыру фоны: карамельдің қоюырақ реңі — ақ мәтін анық оқылады.
  static const Color _bg = Color(0xFF94561C);

  static const _slides = [
    _Slide(
      title: 'Оқырмандар қауымы',
      text: 'Қазақ әдебиетінің классикасы — бір жерде. Іздеңіз, таңдаңыз, тапсырыс беріңіз.',
      art: _FannedCovers(),
    ),
    _Slide(
      title: 'Оқу — сұхбат',
      text: 'Әр кітап сөйлейді, ал жақсы кітап тыңдай да біледі.',
      art: _SingleCover(),
    ),
    _Slide(
      title: 'Оқырман күнделігі',
      text: 'Кітапты қай жерде оқығаныңызды суретке түсіріп, картада белгілеңіз.',
      art: _FeatureIcons(),
    ),
  ];

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(OnboardingScreen.prefsKey, true);
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: widget.next));
  }

  void _nextPage() {
    if (_isLast) {
      _finish();
    } else {
      _pages.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: AnimatedOpacity(
                opacity: _isLast ? 0 : 1,
                duration: const Duration(milliseconds: 200),
                child: TextButton(
                  onPressed: _isLast ? null : _finish,
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: const Text('Өткізу'),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => _SlideView(slide: _slides[i]),
              ),
            ),
            // Нүктелер
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _index ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: FilledButton(
                  onPressed: _nextPage,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _bg,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: Text(_isLast ? 'Оқуды бастау' : 'Келесі'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide {
  final String title;
  final String text;
  final Widget art;

  const _Slide({required this.title, required this.text, required this.art});
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // Сурет алаңы экран биіктігіне қарай: кішкентай экранда да мәтінге орын қалады.
        final artHeight = math.min(box.maxHeight * 0.55, 360.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(height: artHeight, child: Center(child: slide.art)),
                const SizedBox(height: 28),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Text(
                    slide.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Мұқаба: дөңгелектенген бұрыштар және көлеңке.
class _Cover extends StatelessWidget {
  const _Cover(this.asset, {required this.width});

  final String asset;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: width * 1.5,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 18, offset: Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const ColoredBox(color: AppTheme.primaryLight),
      ),
    );
  }
}

/// 1-бет: желпуіш сияқты жайылған үш кітап.
class _FannedCovers extends StatelessWidget {
  const _FannedCovers();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = math.min(box.maxWidth * 0.36, box.maxHeight / 1.5 * 0.78);
      return Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: Offset(-w * 0.62, w * 0.12),
            child: Transform.rotate(angle: -0.22, child: _Cover('assets/my_book3.jpeg', width: w)),
          ),
          Transform.translate(
            offset: Offset(w * 0.62, w * 0.12),
            child: Transform.rotate(angle: 0.22, child: _Cover('assets/my_book4.jpeg', width: w)),
          ),
          _Cover('assets/my_book.jpeg', width: w),
        ],
      );
    });
  }
}

/// 2-бет: бір кітап, айналасында жылы жарық.
class _SingleCover extends StatelessWidget {
  const _SingleCover();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = math.min(box.maxWidth * 0.46, box.maxHeight / 1.5 * 0.85);
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: AppTheme.gold.withValues(alpha: 0.55), blurRadius: 90, spreadRadius: 10)],
        ),
        child: _Cover('assets/my_book2.jpeg', width: w),
      );
    });
  }
}

/// 3-бет: күнделіктің мүмкіндіктері — камера, GPS, карта.
class _FeatureIcons extends StatelessWidget {
  const _FeatureIcons();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final big = math.min(box.maxWidth, box.maxHeight) * 0.42;
      final small = big * 0.55;
      Widget bubble(IconData icon, double size, {Color? color}) => Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color ?? Colors.white.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white54, width: 2),
            ),
            child: Icon(icon, color: Colors.white, size: size * 0.46),
          );
      return Stack(
        alignment: Alignment.center,
        children: [
          bubble(Icons.photo_camera_outlined, big, color: Colors.white.withValues(alpha: 0.22)),
          Transform.translate(offset: Offset(-big * 0.78, -big * 0.42), child: bubble(Icons.place_outlined, small)),
          Transform.translate(offset: Offset(big * 0.78, -big * 0.30), child: bubble(Icons.map_outlined, small)),
          Transform.translate(offset: Offset(big * 0.02, big * 0.74), child: bubble(Icons.menu_book_outlined, small)),
        ],
      );
    });
  }
}
