import 'dart:math';

import 'package:flutter/material.dart';

import '../format/date.dart';
import '../format/money.dart';
import '../products/price_history.dart';
import '../theme/app_theme.dart';

const _height = 160.0;
const _inset = 8.0;

/// Birim fiyat çizgisi. Dokunulan noktanın ayrıntısı üstte yazar.
class PriceChart extends StatefulWidget {
  const PriceChart({super.key, required this.points});

  /// Eskiden yeniye, hepsi aynı birimde.
  final List<PricePoint> points;

  @override
  State<PriceChart> createState() => _PriceChartState();
}

class _PriceChartState extends State<PriceChart> {
  int? _selected;

  /// Noktalar yatayda tarihe göre dizilir.
  List<double> _positions(double width) {
    final points = widget.points;
    final first = points.first.date;
    final span = points.last.date.difference(first).inHours;
    double share(int i) {
      if (span != 0) return points[i].date.difference(first).inHours / span;
      return points.length == 1 ? 0.5 : i / (points.length - 1);
    }

    return [
      for (var i = 0; i < points.length; i++)
        _inset + (width - 2 * _inset) * share(i),
    ];
  }

  void _select(List<double> xs, double x) {
    var nearest = 0;
    for (var i = 1; i < xs.length; i++) {
      if ((xs[i] - x).abs() <= (xs[nearest] - x).abs()) nearest = i;
    }
    setState(() => _selected = nearest);
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final last = points.length - 1;
    final selected = min(_selected ?? last, last);
    final point = points[selected];
    final prices = [for (final point in points) point.unitPriceKurus];
    final small = Theme.of(context).textTheme.bodySmall;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${formatDate(point.date)} · ${point.market} · '
          '${formatKurus(point.unitPriceKurus)}',
        ),
        const SizedBox(height: 8),
        Text(formatKurus(prices.reduce(max)), style: small),
        LayoutBuilder(
          builder: (context, constraints) {
            final xs = _positions(constraints.maxWidth);
            return Semantics(
              label: 'Fiyat grafiği, ${points.length} alım',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => _select(xs, details.localPosition.dx),
                onHorizontalDragUpdate: (details) =>
                    _select(xs, details.localPosition.dx),
                child: CustomPaint(
                  size: Size(constraints.maxWidth, _height),
                  painter: _ChartPainter(xs, prices, selected),
                ),
              ),
            );
          },
        ),
        Text(formatKurus(prices.reduce(min)), style: small),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(formatDate(points.first.date), style: small),
            Text(formatDate(points.last.date), style: small),
          ],
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.xs, this.prices, this.selected);

  final List<double> xs;
  final List<int> prices;
  final int selected;

  @override
  void paint(Canvas canvas, Size size) {
    final low = prices.reduce(min);
    final high = prices.reduce(max);
    double y(int price) => high == low
        ? size.height / 2
        : _inset + (size.height - 2 * _inset) * (high - price) / (high - low);

    final grid = Paint()
      ..color = AppColors.grid
      ..strokeWidth = 1;
    for (final level in [_inset, size.height - _inset]) {
      canvas.drawLine(Offset(0, level), Offset(size.width, level), grid);
    }

    final path = Path()..moveTo(xs.first, y(prices.first));
    for (var i = 1; i < xs.length; i++) {
      path.lineTo(xs[i], y(prices[i]));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    for (var i = 0; i < xs.length; i++) {
      final center = Offset(xs[i], y(prices[i]));
      final radius = i == selected ? 6.0 : 4.0;
      // Zemin rengi halka, üst üste binen noktaları ayırır.
      canvas.drawCircle(
        center,
        radius + 2,
        Paint()..color = AppColors.background,
      );
      canvas.drawCircle(center, radius, Paint()..color = AppColors.primary);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) => true;
}
