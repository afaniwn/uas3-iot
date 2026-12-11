import 'package:flutter/material.dart';

import '../model/data_sensor.dart';

/// Warna indikator untuk setiap status koneksi.
Color warnaStatusKoneksi(StatusKoneksi status) {
  switch (status) {
    case StatusKoneksi.terhubung:
      return const Color(0xFF1F9D55);
    case StatusKoneksi.terputus:
      return const Color(0xFFE04242);
    case StatusKoneksi.menghubungkan:
      return const Color(0xFFF2A31E);
  }
}

/// Pil kecil berisi titik warna dan label status koneksi.
class PilKoneksi extends StatelessWidget {
  const PilKoneksi({super.key, required this.status, this.padat = false});

  final StatusKoneksi status;
  final bool padat;

  @override
  Widget build(BuildContext context) {
    final warna = warnaStatusKoneksi(status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: padat ? 9 : 11,
        vertical: padat ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: warna,
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: warna.withValues(alpha: 0.5),
                  blurRadius: 5,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: TextStyle(
              color: warna,
              fontSize: padat ? 10.5 : 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
