import 'package:flutter/material.dart';

/// Indikator radial sederhana untuk satu nilai sensor.
///
/// Nilai dinormalisasi terhadap rentang [nilaiMinimum] sampai [nilaiMaksimum].
class IndikatorSensor extends StatelessWidget {
  const IndikatorSensor({
    super.key,
    required this.label,
    required this.nilai,
    required this.nilaiMinimum,
    required this.nilaiMaksimum,
    required this.satuan,
    required this.ikon,
    required this.warna,
    this.jumlahDesimal = 1,
  });

  final String label;
  final double? nilai;
  final double nilaiMinimum;
  final double nilaiMaksimum;
  final String satuan;
  final IconData ikon;
  final Color warna;
  final int jumlahDesimal;

  double get _progres {
    final angka = nilai;
    if (angka == null) {
      return 0;
    }
    if (nilaiMaksimum <= nilaiMinimum) {
      return 0;
    }
    return ((angka - nilaiMinimum) / (nilaiMaksimum - nilaiMinimum)).clamp(
      0.0,
      1.0,
    );
  }

  String get _teksNilai {
    final angka = nilai;
    if (angka == null) {
      return '--';
    }
    if (jumlahDesimal == 0) {
      return angka.round().toString();
    }
    return angka.toStringAsFixed(jumlahDesimal);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $_teksNilai $satuan',
      value: '${(_progres * 100).round()} persen dari rentang',
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: const Color(0xFF1B2A5B).withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 72,
              height: 72,
              child: Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: <Widget>[
                  CircularProgressIndicator(
                    value: _progres,
                    strokeWidth: 8,
                    strokeCap: StrokeCap.round,
                    backgroundColor: warna.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(warna),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _teksNilai,
                          style: const TextStyle(
                            color: Color(0xFF101828),
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(ikon, size: 13, color: warna),
                const SizedBox(width: 4),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Color(0xFF30394D),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${nilaiMinimum.toInt()}–${nilaiMaksimum.toInt()} $satuan',
                maxLines: 1,
                style: const TextStyle(
                  color: Color(0xFF8A91A3),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
