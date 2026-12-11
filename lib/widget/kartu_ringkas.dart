import 'package:flutter/material.dart';

/// Kartu ringkas satu nilai sensor dengan gaya kartu pada referensi desain.
class KartuRingkas extends StatelessWidget {
  const KartuRingkas({
    super.key,
    required this.label,
    required this.nilai,
    required this.satuan,
    required this.ikon,
    required this.warna,
    required this.subjudul,
    this.latar,
    this.onTap,
  });

  final String label;
  final String nilai;
  final String satuan;
  final IconData ikon;
  final Color warna;
  final String subjudul;
  final Color? latar;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final warnaKartu = latar ?? Colors.white;
    final gelap = warnaKartu == const Color(0xFFE9F9A6);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: warnaKartu,
          borderRadius: BorderRadius.circular(24),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: const Color(0xFF1B2A5B).withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(ikon, size: 16, color: warna),
                    const SizedBox(width: 5),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            color: gelap
                                ? const Color(0xFF2B3A12)
                                : const Color(0xFF5B6478),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const _TombolPanah(),
                  ],
                ),
                const SizedBox(height: 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Text(
                        nilai,
                        style: const TextStyle(
                          color: Color(0xFF101828),
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                      if (satuan.isNotEmpty) ...<Widget>[
                        const SizedBox(width: 3),
                        Text(
                          satuan,
                          style: const TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subjudul,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF8A91A3),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TombolPanah extends StatelessWidget {
  const _TombolPanah();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 27,
      height: 27,
      decoration: const BoxDecoration(
        color: Color(0xFF101828),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.north_east_rounded,
        size: 15,
        color: Colors.white,
      ),
    );
  }
}
