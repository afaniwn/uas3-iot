import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Grafik batang kecil untuk pratinjau tren pada halaman beranda.
///
/// Skala batang dihitung dari rentang data yang tampil agar perubahan kecil
/// (misalnya suhu 28-30 °C) tetap terlihat.
class GrafikBatangMini extends StatelessWidget {
  const GrafikBatangMini({
    super.key,
    required this.nilai,
    this.warna = const Color(0xFF3D6BFF),
    this.tinggi = 96,
  });

  final List<double?> nilai;
  final Color warna;
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: tinggi,
      width: double.infinity,
      child: CustomPaint(
        painter: _PelukisBatang(nilai: nilai, warna: warna),
      ),
    );
  }
}

class _PelukisBatang extends CustomPainter {
  _PelukisBatang({required this.nilai, required this.warna});

  final List<double?> nilai;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }

    final data = nilai.whereType<double>().toList();
    if (data.isEmpty) {
      return;
    }

    final tampil = data.length > 8 ? data.sublist(data.length - 8) : data;
    final jarak = size.width / (tampil.length * 1.75);
    final lebar = jarak * 0.75;
    final tinggiMaks = size.height - 6;
    final dasar = size.height;

    var terendah = tampil.first;
    var tertinggi = tampil.first;
    for (final angka in tampil) {
      if (angka < terendah) {
        terendah = angka;
      }
      if (angka > tertinggi) {
        tertinggi = angka;
      }
    }
    final selisih = tertinggi - terendah;
    final padding = selisih.abs() < 0.001 ? 0.5 : selisih * 0.25;
    final batasBawah = terendah - padding;
    final batasAtas = tertinggi + padding;

    final catGaris = Paint()
      ..color = const Color(0xFFE8EBF4)
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      catGaris,
    );

    for (var i = 0; i < tampil.length; i++) {
      final nilaiNormal = ((tampil[i] - batasBawah) / (batasAtas - batasBawah))
          .clamp(0.0, 1.0);
      final tinggiBatang = (nilaiNormal * tinggiMaks).clamp(6.0, tinggiMaks);
      final kiri = i * (lebar + jarak) + jarak / 2;
      final akhir = i == tampil.length - 1;
      final cat = Paint()..color = akhir ? warna : const Color(0xFFE4E8F2);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(kiri, dasar - tinggiBatang, lebar, tinggiBatang),
          const Radius.circular(8),
        ),
        cat,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PelukisBatang oldDelegate) {
    return !listEquals(nilai, oldDelegate.nilai) || warna != oldDelegate.warna;
  }
}

/// Grafik garis dengan area terisi untuk halaman statistik.
class GrafikGarisSensor extends StatelessWidget {
  const GrafikGarisSensor({
    super.key,
    required this.nilai,
    required this.minimum,
    required this.maksimum,
    required this.warna,
    this.tinggi = 170,
  });

  final List<double?> nilai;
  final double minimum;
  final double maksimum;
  final Color warna;
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: tinggi,
      width: double.infinity,
      child: CustomPaint(
        painter: _PelukisGaris(
          nilai: nilai,
          minimum: minimum,
          maksimum: maksimum,
          warna: warna,
        ),
      ),
    );
  }
}

class _PelukisGaris extends CustomPainter {
  _PelukisGaris({
    required this.nilai,
    required this.minimum,
    required this.maksimum,
    required this.warna,
  });

  final List<double?> nilai;
  final double minimum;
  final double maksimum;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }

    final catGrid = Paint()
      ..color = const Color(0xFFE8EBF4)
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), catGrid);
    }

    final titik = <Offset>[];
    final total = nilai.length;
    if (total == 0) {
      return;
    }

    final rentang = maksimum - minimum;
    for (var i = 0; i < total; i++) {
      final angka = nilai[i];
      if (angka == null) {
        continue;
      }
      final x = total == 1 ? size.width / 2 : size.width * i / (total - 1);
      final normal = rentang == 0
          ? 0.0
          : ((angka - minimum) / rentang).clamp(0.0, 1.0);
      final y = size.height - (normal * size.height);
      titik.add(Offset(x, y));
    }

    if (titik.isEmpty) {
      return;
    }

    if (titik.length == 1) {
      canvas.drawCircle(titik.first, 4, Paint()..color = warna);
      return;
    }

    final jalur = Path()..moveTo(titik.first.dx, titik.first.dy);
    for (var i = 1; i < titik.length; i++) {
      jalur.lineTo(titik[i].dx, titik[i].dy);
    }

    final jalurArea = Path.from(jalur)
      ..lineTo(titik.last.dx, size.height)
      ..lineTo(titik.first.dx, size.height)
      ..close();

    final gradien = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[
        warna.withValues(alpha: 0.30),
        warna.withValues(alpha: 0.02),
      ],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(jalurArea, Paint()..shader = gradien);

    canvas.drawPath(
      jalur,
      Paint()
        ..color = warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (final titikGaris in titik) {
      canvas.drawCircle(titikGaris, 2.2, Paint()..color = Colors.white);
      canvas.drawCircle(titikGaris, 1.5, Paint()..color = warna);
    }

    canvas.drawCircle(titik.last, 5, Paint()..color = Colors.white);
    canvas.drawCircle(titik.last, 3.6, Paint()..color = warna);
  }

  @override
  bool shouldRepaint(covariant _PelukisGaris oldDelegate) {
    return !listEquals(nilai, oldDelegate.nilai) ||
        minimum != oldDelegate.minimum ||
        maksimum != oldDelegate.maksimum ||
        warna != oldDelegate.warna;
  }
}
