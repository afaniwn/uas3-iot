import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../model/data_sensor.dart';
import '../provider/provider_dashboard.dart';
import '../widget/grafik_sensor.dart';
import '../widget/indikator_sensor.dart';
import '../widget/pil_koneksi.dart';

class HalamanStatistik extends StatefulWidget {
  const HalamanStatistik({super.key});

  @override
  State<HalamanStatistik> createState() => _HalamanStatistikState();
}

class _HalamanStatistikState extends State<HalamanStatistik> {
  JenisSensor _terpilih = JenisSensor.suhu;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProviderDashboard>();
    final riwayat = provider.riwayat;
    final nilaiTerpilih = riwayat
        .map(_terpilih.nilaiDari)
        .toList(growable: false);
    final nilaiValid = nilaiTerpilih.whereType<double>().toList();
    final statistik = _Statistik.dari(nilaiValid);

    final nilaiGrafik = nilaiTerpilih.length > 40
        ? nilaiTerpilih.sublist(nilaiTerpilih.length - 40)
        : nilaiTerpilih;

    return ListView(
      key: const ValueKey<String>('daftar-statistik'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
      children: <Widget>[
        _HeaderStatistik(status: provider.statusKoneksi),
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            Expanded(
              child: _KotakInfo(
                ikon: Icons.layers_rounded,
                label: 'Sampel',
                nilai: '${provider.jumlahSampel}',
                warna: const Color(0xFF3D6BFF),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KotakInfo(
                ikon: Icons.schedule_rounded,
                label: 'Update',
                nilai: provider.waktuUpdateTeks,
                warna: const Color(0xFF12B5A5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const _JudulBagian(
          judul: 'Kondisi Saat Ini',
          keterangan: 'Nilai terakhir dari tiap sensor',
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: IndikatorSensor(
                label: JenisSensor.suhu.label,
                nilai: provider.nilaiSuhu,
                nilaiMinimum: JenisSensor.suhu.minimum,
                nilaiMaksimum: JenisSensor.suhu.maksimum,
                satuan: JenisSensor.suhu.satuan,
                ikon: JenisSensor.suhu.ikon,
                warna: JenisSensor.suhu.warna,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: IndikatorSensor(
                label: JenisSensor.kelembapan.label,
                nilai: provider.nilaiKelembapan,
                nilaiMinimum: JenisSensor.kelembapan.minimum,
                nilaiMaksimum: JenisSensor.kelembapan.maksimum,
                satuan: JenisSensor.kelembapan.satuan,
                ikon: JenisSensor.kelembapan.ikon,
                warna: JenisSensor.kelembapan.warna,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: IndikatorSensor(
                label: JenisSensor.lumen.label,
                nilai: provider.nilaiLumen?.toDouble(),
                nilaiMinimum: JenisSensor.lumen.minimum,
                nilaiMaksimum: JenisSensor.lumen.maksimum,
                satuan: JenisSensor.lumen.satuan,
                ikon: JenisSensor.lumen.ikon,
                warna: JenisSensor.lumen.warna,
                jumlahDesimal: 0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _KartuGrafik(
          terpilih: _terpilih,
          nilai: nilaiGrafik,
          statistik: statistik,
          jumlahData: nilaiValid.length,
          onPilih: (JenisSensor jenis) {
            setState(() => _terpilih = jenis);
          },
        ),
        const SizedBox(height: 14),
        _KartuRincian(riwayat: riwayat),
        const SizedBox(height: 14),
        _KartuHapusRiwayat(
          kosong: riwayat.isEmpty,
          onHapus: () => _konfirmasiHapus(context, provider),
        ),
      ],
    );
  }

  Future<void> _konfirmasiHapus(
    BuildContext context,
    ProviderDashboard provider,
  ) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text('Hapus riwayat?'),
          content: const Text(
            'Seluruh data statistik sesi ini akan dihapus. Data terbaru dari '
            'sensor tetap ditampilkan.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (setuju != true) {
      return;
    }
    provider.bersihkanRiwayat();
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Riwayat berhasil dihapus.')),
      );
  }
}

class _HeaderStatistik extends StatelessWidget {
  const _HeaderStatistik({required this.status});

  final StatusKoneksi status;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: Color(0xFFE9F9A6),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.insights_rounded,
            color: Color(0xFF101828),
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Statistik',
                style: TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Analisis data sensor sesi ini',
                style: TextStyle(
                  color: Color(0xFF7B8397),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        PilKoneksi(status: status, padat: true),
      ],
    );
  }
}

class _KotakInfo extends StatelessWidget {
  const _KotakInfo({
    required this.ikon,
    required this.label,
    required this.nilai,
    required this.warna,
  });

  final IconData ikon;
  final String label;
  final String nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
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
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(ikon, color: warna, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF8A91A3),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    nilai,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Color(0xFF101828),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuGrafik extends StatelessWidget {
  const _KartuGrafik({
    required this.terpilih,
    required this.nilai,
    required this.statistik,
    required this.jumlahData,
    required this.onPilih,
  });

  final JenisSensor terpilih;
  final List<double?> nilai;
  final _Statistik statistik;
  final int jumlahData;
  final ValueChanged<JenisSensor> onPilih;

  @override
  Widget build(BuildContext context) {
    final rentangSensor = terpilih.maksimum - terpilih.minimum;
    final nilaiMinimum = statistik.minimum ?? terpilih.minimum;
    final nilaiMaksimum = statistik.maksimum ?? terpilih.maksimum;
    final selisih = nilaiMaksimum - nilaiMinimum;
    final padding = selisih.abs() < 0.001 ? rentangSensor * 0.1 : selisih * 0.3;
    var batasBawah = (nilaiMinimum - padding).clamp(
      terpilih.minimum,
      terpilih.maksimum,
    );
    var batasAtas = (nilaiMaksimum + padding).clamp(
      terpilih.minimum,
      terpilih.maksimum,
    );
    if (batasAtas - batasBawah < 1) {
      batasBawah = (batasBawah - 0.5).clamp(
        terpilih.minimum,
        terpilih.maksimum,
      );
      batasAtas = (batasAtas + 0.5).clamp(terpilih.minimum, terpilih.maksimum);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF1B2A5B).withValues(alpha: 0.07),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Riwayat ${terpilih.label}',
                      style: const TextStyle(
                        color: Color(0xFF101828),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Perubahan nilai dari waktu ke waktu',
                      style: TextStyle(
                        color: Color(0xFF8A91A3),
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F9A6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$jumlahData data',
                  style: const TextStyle(
                    color: Color(0xFF2B3A12),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: <Widget>[
              for (var i = 0; i < JenisSensor.values.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 7),
                Expanded(
                  child: _PilPilihan(
                    label: JenisSensor.values[i].label,
                    aktif: JenisSensor.values[i] == terpilih,
                    onTap: () => onPilih(JenisSensor.values[i]),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          if (jumlahData == 0)
            const SizedBox(height: 170, child: _KondisiKosong())
          else
            GrafikGarisSensor(
              nilai: nilai,
              minimum: batasBawah,
              maksimum: batasAtas,
              warna: terpilih.warna,
            ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: _NilaiStatistik(
                  label: 'Min',
                  nilai: terpilih.format(statistik.minimum),
                  satuan: terpilih.satuan,
                ),
              ),
              const _PemisahVertikal(),
              Expanded(
                child: _NilaiStatistik(
                  label: 'Rata-rata',
                  nilai: terpilih.format(statistik.rataRata),
                  satuan: terpilih.satuan,
                ),
              ),
              const _PemisahVertikal(),
              Expanded(
                child: _NilaiStatistik(
                  label: 'Maks',
                  nilai: terpilih.format(statistik.maksimum),
                  satuan: terpilih.satuan,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PilPilihan extends StatelessWidget {
  const _PilPilihan({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: aktif ? const Color(0xFF3D6BFF) : const Color(0xFFF2F4FA),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: aktif ? Colors.white : const Color(0xFF6B7280),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NilaiStatistik extends StatelessWidget {
  const _NilaiStatistik({
    required this.label,
    required this.nilai,
    required this.satuan,
  });

  final String label;
  final String nilai;
  final String satuan;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF8A91A3),
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(
              text: nilai,
              style: const TextStyle(
                color: Color(0xFF101828),
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
              children: <TextSpan>[
                TextSpan(
                  text: ' $satuan',
                  style: const TextStyle(
                    color: Color(0xFF8A91A3),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PemisahVertikal extends StatelessWidget {
  const _PemisahVertikal();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 30, color: const Color(0xFFEDF0F7));
  }
}

class _KondisiKosong extends StatelessWidget {
  const _KondisiKosong();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFFF1F4FC),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.show_chart_rounded,
              color: Color(0xFF9AA1B4),
              size: 26,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Belum ada data',
            style: TextStyle(
              color: Color(0xFF30394D),
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Tekan START agar perangkat mulai mengirim data.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF8A91A3), fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

class _KartuRincian extends StatelessWidget {
  const _KartuRincian({required this.riwayat});

  final List<RiwayatSensor> riwayat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF1B2A5B).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Rincian Semua Sensor',
            style: TextStyle(
              color: Color(0xFF101828),
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          for (final jenis in JenisSensor.values) ...<Widget>[
            _BarisRincian(
              jenis: jenis,
              statistik: _Statistik.dari(
                riwayat
                    .map(jenis.nilaiDari)
                    .whereType<double>()
                    .toList(growable: false),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BarisRincian extends StatelessWidget {
  const _BarisRincian({required this.jenis, required this.statistik});

  final JenisSensor jenis;
  final _Statistik statistik;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: jenis.warna.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(jenis.ikon, color: jenis.warna, size: 18),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  jenis.label,
                  style: const TextStyle(
                    color: Color(0xFF30394D),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Min ${jenis.format(statistik.minimum)} · '
                  'Rata ${jenis.format(statistik.rataRata)} · '
                  'Maks ${jenis.format(statistik.maksimum)} ${jenis.satuan}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF8A91A3),
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuHapusRiwayat extends StatelessWidget {
  const _KartuHapusRiwayat({required this.kosong, required this.onHapus});

  final bool kosong;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF1B2A5B).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFE04242).withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFE04242),
              size: 19,
            ),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Hapus Riwayat',
                  style: TextStyle(
                    color: Color(0xFF30394D),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Statistik disimpan selama aplikasi berjalan.',
                  style: TextStyle(color: Color(0xFF8A91A3), fontSize: 9.5),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: kosong ? null : onHapus,
            child: const Text(
              'Hapus',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _JudulBagian extends StatelessWidget {
  const _JudulBagian({required this.judul, required this.keterangan});

  final String judul;
  final String keterangan;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Text(
            judul,
            style: const TextStyle(
              color: Color(0xFF101828),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          keterangan,
          style: const TextStyle(color: Color(0xFF8A91A3), fontSize: 9.5),
        ),
      ],
    );
  }
}

class _Statistik {
  const _Statistik({this.minimum, this.rataRata, this.maksimum});

  final double? minimum;
  final double? rataRata;
  final double? maksimum;

  factory _Statistik.dari(List<double> nilai) {
    if (nilai.isEmpty) {
      return const _Statistik();
    }
    var minimum = nilai.first;
    var maksimum = nilai.first;
    var total = 0.0;
    for (final angka in nilai) {
      if (angka < minimum) {
        minimum = angka;
      }
      if (angka > maksimum) {
        maksimum = angka;
      }
      total += angka;
    }
    return _Statistik(
      minimum: minimum,
      rataRata: total / nilai.length,
      maksimum: maksimum,
    );
  }
}
