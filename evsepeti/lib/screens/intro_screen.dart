import 'dart:ui' show FontVariation;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';
import 'auth_screen.dart';

// Her sayfa: başlık, açıklama, örnek fiş satırları (ilkinde logo).
const _pages = <(String, String, List<(String, String)>)>[
  ('Evde ne eksik?', 'Listeye yaz, hangi marketten alacağını seç.', []),
  (
    'Fişi çek, sen kontrol et',
    'Ürünler ve tutarlar fotoğraftan dolsun. İstersen elle de gir.',
    [('Ekmek', '20,00'), ('Süt 1L', '52,50'), ('Toplam', '72,50')],
  ),
  (
    'Zam gözünden kaçmasın',
    'Her ürünün eski ve yeni fiyatını yan yana gör.',
    [('Geçen ay', '48 TL'), ('Bugün', '55 TL'), ('Fark', '+7 TL')],
  ),
  (
    'Paran nereye gitti?',
    'Aylık harcaman kategori, market ve ürün olarak ayrılsın.',
    [('Süt ve kahvaltılık', '%42'), ('Temel gıda', '%31'), ('İçecek', '%27')],
  ),
];

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _auth({required bool register}) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => AuthScreen(register: register)),
  );

  @override
  Widget build(BuildContext context) {
    final last = _page == _pages.length - 1;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _auth(register: true),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Atla'),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (page) => setState(() => _page = page),
                children: [for (final page in _pages) _slide(page)],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.all(3),
                    width: i == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? AppColors.tag : Colors.white38,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.tag,
                    foregroundColor: AppColors.ink,
                  ),
                  onPressed: last
                      ? () => _auth(register: true)
                      : () => _controller.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        ),
                  child: Text(last ? 'Kaydol' : 'Devam'),
                ),
              ),
            ),
            TextButton(
              onPressed: () => _auth(register: false),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Giriş yap'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slide((String, String, List<(String, String)>) page) {
    final (title, body, rows) = page;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          children: [
            if (rows.isEmpty) const AppLogo(size: 220) else _receipt(rows),
            const SizedBox(height: 32),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 32,
                height: 1.1,
                fontWeight: FontWeight.w800,
                fontVariations: [FontVariation('wght', 800)],
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  /// Hafif eğik duran fiş kâğıdı; son satır sarı etiketle vurgulanır.
  Widget _receipt(List<(String, String)> rows) {
    return Transform.rotate(
      angle: -0.05,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        padding: const EdgeInsets.all(16),
        color: Colors.white,
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++)
              Container(
                color: i == rows.length - 1 ? AppColors.tag : null,
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Expanded(child: Text(rows[i].$1)),
                    Text(
                      rows[i].$2,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontVariations: [FontVariation('wght', 700)],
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
