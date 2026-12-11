import 'package:flutter/material.dart';

/// Kartu kontrol utama bergaya biru dengan tombol START/STOP.
class KartuSensor extends StatelessWidget {
  const KartuSensor({
    super.key,
    required this.statusAktif,
    required this.terhubung,
    required this.bolehMengontrol,
    required this.waktuUpdateTeks,
    required this.onToggle,
  });

  final bool statusAktif;
  final bool terhubung;
  final bool bolehMengontrol;
  final String waktuUpdateTeks;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final aktif = statusAktif;
    final warnaStatus = aktif
        ? const Color(0xFFE9F9A6)
        : const Color(0xFFFFC9C9);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF4D7CFF), Color(0xFF2E5BFF)],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF2E5BFF).withValues(alpha: 0.30),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: _Dekorasi()),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Kontrol Perangkat',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                    _TombolPutar(
                      aktif: aktif,
                      bolehMengontrol: bolehMengontrol,
                      aktifkan: terhubung && bolehMengontrol,
                      onTap: onToggle,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          aktif ? 'On' : 'Off',
                          style: TextStyle(
                            color: warnaStatus,
                            fontSize: 48,
                            height: 1,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      '/ Perangkat',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  aktif
                      ? 'Perangkat aktif mengirim data sensor.'
                      : bolehMengontrol
                      ? 'Perangkat berhenti. Tekan tombol untuk memulai.'
                      : 'Akun admin hanya dapat melihat data sensor.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: aktif
                            ? const Color(0xFFE9F9A6)
                            : const Color(0xFFFFC9C9),
                        shape: BoxShape.circle,
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color:
                                (aktif
                                        ? const Color(0xFFE9F9A6)
                                        : const Color(0xFFFFC9C9))
                                    .withValues(alpha: 0.7),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Update terakhir $waktuUpdateTeks',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'DHT11 + LDR',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
                if (!terhubung) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Hubungkan ke broker untuk mengaktifkan kontrol.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TombolPutar extends StatelessWidget {
  const _TombolPutar({
    required this.aktif,
    required this.bolehMengontrol,
    required this.aktifkan,
    required this.onTap,
  });

  final bool aktif;
  final bool bolehMengontrol;
  final bool aktifkan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: !bolehMengontrol
          ? 'Akun admin hanya dapat melihat data'
          : aktif
          ? 'Kirim perintah STOP'
          : 'Kirim perintah START',
      child: Semantics(
        button: true,
        enabled: aktifkan,
        label: aktif ? 'STOP' : 'START',
        child: Material(
          color: aktifkan
              ? const Color(0xFFE9F9A6)
              : Colors.white.withValues(alpha: 0.18),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: aktifkan ? onTap : null,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                aktif ? Icons.stop_rounded : Icons.play_arrow_rounded,
                color: aktifkan
                    ? const Color(0xFF101828)
                    : Colors.white.withValues(alpha: 0.55),
                size: 27,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dekorasi extends StatelessWidget {
  const _Dekorasi();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          Positioned(
            right: 34,
            bottom: -26,
            child: _Batang(tinggi: 118, lebar: 32, opacity: 0.11),
          ),
          Positioned(
            right: 82,
            bottom: -26,
            child: _Batang(tinggi: 86, lebar: 26, opacity: 0.10),
          ),
          Positioned(
            right: -10,
            top: 26,
            child: _Batang(tinggi: 72, lebar: 24, opacity: 0.08),
          ),
          Positioned(
            left: -24,
            top: 82,
            child: _Batang(tinggi: 66, lebar: 22, opacity: 0.07),
          ),
          Positioned(
            right: 130,
            bottom: -30,
            child: _Batang(tinggi: 62, lebar: 20, opacity: 0.07),
          ),
        ],
      ),
    );
  }
}

class _Batang extends StatelessWidget {
  const _Batang({
    required this.tinggi,
    required this.lebar,
    required this.opacity,
  });

  final double tinggi;
  final double lebar;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: lebar,
      height: tinggi,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: opacity),
        borderRadius: BorderRadius.circular(lebar),
      ),
    );
  }
}
