import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../model/data_sensor.dart';
import '../provider/provider_dashboard.dart';
import '../widget/grafik_sensor.dart';
import '../widget/kartu_ringkas.dart';
import '../widget/kartu_sensor.dart';
import '../widget/latar_gradien.dart';
import '../widget/pil_koneksi.dart';
import 'halaman_pengaturan.dart';
import 'halaman_statistik.dart';

class HalamanDashboard extends StatefulWidget {
  const HalamanDashboard({super.key});

  @override
  State<HalamanDashboard> createState() => _HalamanDashboardState();
}

class _HalamanDashboardState extends State<HalamanDashboard> {
  late final StreamSubscription<String> _langgananKesalahan;
  int _indeks = 0;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ProviderDashboard>();
    _langgananKesalahan = provider.aliranKesalahan.listen(_tampilkanKesalahan);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        provider.inisialisasi();
      }
    });
  }

  @override
  void dispose() {
    _langgananKesalahan.cancel();
    super.dispose();
  }

  void _tampilkanKesalahan(String pesan) {
    if (!mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(pesan),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFB3261E),
        ),
      );
  }

  Future<void> _kirimPerintah(ProviderDashboard provider) async {
    final perintah = provider.statusAktif ? 'STOP' : 'START';
    final berhasil = await provider.kirimPerintah(perintah);
    if (!mounted || berhasil) {
      return;
    }
    _tampilkanKesalahan('Gagal mengirim perintah. Periksa koneksi broker.');
  }

  void _bukaPengaturan() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const HalamanPengaturan()));
  }

  void _pilihNavigasi(int indeks) {
    if (indeks == 2) {
      _bukaPengaturan();
      return;
    }
    setState(() => _indeks = indeks);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProviderDashboard>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: LatarGradien(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: IndexedStack(
                  index: _indeks,
                  children: <Widget>[
                    _Beranda(
                      provider: provider,
                      onBukaStatistik: () => setState(() => _indeks = 1),
                      onBukaPengaturan: _bukaPengaturan,
                      onToggle: () => _kirimPerintah(provider),
                    ),
                    const HalamanStatistik(),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: _BilahNavigasi(
            indeks: _indeks,
            onPilih: _pilihNavigasi,
          ),
        ),
      ),
    );
  }
}

class _Beranda extends StatelessWidget {
  const _Beranda({
    required this.provider,
    required this.onBukaStatistik,
    required this.onBukaPengaturan,
    required this.onToggle,
  });

  final ProviderDashboard provider;
  final VoidCallback onBukaStatistik;
  final VoidCallback onBukaPengaturan;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final nama = _namaPengguna(provider);

    return ListView(
      key: const ValueKey<String>('daftar-beranda'),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
      children: <Widget>[
        _Header(
          nama: nama,
          status: provider.statusKoneksi,
          onStatusTap: () {
            if (provider.terhubung) {
              provider.putuskan();
            } else if (provider.statusKoneksi == StatusKoneksi.terputus) {
              provider.hubungkan();
            }
          },
          onBukaPengaturan: onBukaPengaturan,
        ),
        const SizedBox(height: 22),
        _JudulRingkasan(onLihatSemua: onBukaStatistik),
        const SizedBox(height: 12),
        KartuSensor(
          statusAktif: provider.statusAktif,
          terhubung: provider.terhubung,
          bolehMengontrol: provider.bolehMengontrol,
          waktuUpdateTeks: provider.waktuUpdateTeks,
          onToggle: onToggle,
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: KartuRingkas(
                label: JenisSensor.suhu.label,
                nilai: JenisSensor.suhu.format(provider.nilaiSuhu),
                satuan: JenisSensor.suhu.satuan,
                ikon: JenisSensor.suhu.ikon,
                warna: JenisSensor.suhu.warna,
                subjudul: 'DHT11 · real-time',
                latar: const Color(0xFFE9F9A6),
                onTap: onBukaStatistik,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KartuRingkas(
                label: JenisSensor.kelembapan.label,
                nilai: JenisSensor.kelembapan.format(provider.nilaiKelembapan),
                satuan: JenisSensor.kelembapan.satuan,
                ikon: JenisSensor.kelembapan.ikon,
                warna: JenisSensor.kelembapan.warna,
                subjudul: 'DHT11 · real-time',
                onTap: onBukaStatistik,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _KartuLumen(nilai: provider.nilaiLumen, onTap: onBukaStatistik),
        const SizedBox(height: 14),
        _KartuTren(provider: provider, onBukaStatistik: onBukaStatistik),
        const SizedBox(height: 14),
        _KartuKoneksi(provider: provider, onBukaPengaturan: onBukaPengaturan),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.nama,
    required this.status,
    required this.onStatusTap,
    required this.onBukaPengaturan,
  });

  final String nama;
  final StatusKoneksi status;
  final VoidCallback onStatusTap;
  final VoidCallback onBukaPengaturan;

  @override
  Widget build(BuildContext context) {
    final warna = warnaStatusKoneksi(status);
    final ikon = switch (status) {
      StatusKoneksi.terhubung => Icons.wifi_rounded,
      StatusKoneksi.menghubungkan => Icons.wifi_tethering_rounded,
      StatusKoneksi.terputus => Icons.wifi_off_rounded,
    };

    return Row(
      children: <Widget>[
        _Avatar(nama: nama),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Hello,',
                style: TextStyle(
                  color: Color(0xFF8A91A3),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '$nama!',
                  maxLines: 1,
                  style: const TextStyle(
                    color: Color(0xFF101828),
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        _TombolBulat(
          ikon: ikon,
          warna: warna,
          tooltip: 'Status koneksi: ${status.label}',
          onTap: status == StatusKoneksi.menghubungkan ? null : onStatusTap,
        ),
        const SizedBox(width: 8),
        _TombolBulat(
          ikon: Icons.settings_outlined,
          warna: const Color(0xFF30394D),
          tooltip: 'Pengaturan',
          onTap: onBukaPengaturan,
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.nama});

  final String nama;

  @override
  Widget build(BuildContext context) {
    final inisial = nama.isEmpty ? 'U' : nama.characters.first.toUpperCase();
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF5B8BFF), Color(0xFF2E5BFF)],
        ),
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF2E5BFF).withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Center(
        child: Text(
          inisial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _TombolBulat extends StatelessWidget {
  const _TombolBulat({
    required this.ikon,
    required this.warna,
    required this.tooltip,
    required this.onTap,
  });

  final IconData ikon;
  final Color warna;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: const Color(0xFF1B2A5B).withValues(alpha: 0.07),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(ikon, color: warna, size: 21),
            ),
          ),
        ),
      ),
    );
  }
}

class _JudulRingkasan extends StatelessWidget {
  const _JudulRingkasan({required this.onLihatSemua});

  final VoidCallback onLihatSemua;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Ringkasan Sensor',
                style: TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Data terbaru dari perangkat ESP32',
                style: TextStyle(
                  color: Color(0xFF8A91A3),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onLihatSemua,
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF3D6BFF),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Lihat semua',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _KartuTren extends StatelessWidget {
  const _KartuTren({required this.provider, required this.onBukaStatistik});

  final ProviderDashboard provider;
  final VoidCallback onBukaStatistik;

  @override
  Widget build(BuildContext context) {
    final nilaiSuhu = provider.riwayat
        .map((RiwayatSensor sampel) => sampel.suhu)
        .toList(growable: false);
    final nilaiValid = nilaiSuhu.whereType<double>().toList();
    final terakhir = nilaiValid.isEmpty ? null : nilaiValid.last;
    final rataRata = nilaiValid.isEmpty
        ? null
        : nilaiValid.reduce((double a, double b) => a + b) / nilaiValid.length;
    final nilaiBatang = nilaiSuhu.length > 8
        ? nilaiSuhu.sublist(nilaiSuhu.length - 8)
        : nilaiSuhu;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Tren Suhu',
                      style: TextStyle(
                        color: Color(0xFF101828),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Delapan pembacaan terakhir',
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
                  '${provider.jumlahSampel} sampel',
                  style: const TextStyle(
                    color: Color(0xFF2B3A12),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                terakhir == null ? '--' : terakhir.toStringAsFixed(1),
                style: const TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 4),
              const Text(
                '°C',
                style: TextStyle(
                  color: Color(0xFF8A91A3),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (rataRata != null) ...<Widget>[
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        'Rata-rata ${rataRata.toStringAsFixed(1)} °C',
                        style: const TextStyle(
                          color: Color(0xFF8A91A3),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (nilaiValid.isEmpty)
            Container(
              height: 96,
              alignment: Alignment.center,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.hourglass_empty_rounded,
                    size: 17,
                    color: Color(0xFF9AA1B4),
                  ),
                  SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'Menunggu data sensor masuk...',
                      style: TextStyle(color: Color(0xFF8A91A3), fontSize: 11),
                    ),
                  ),
                ],
              ),
            )
          else
            GrafikBatangMini(nilai: nilaiBatang),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onBukaStatistik,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF3D6BFF),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 14),
              label: const Text(
                'Lihat statistik',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuLumen extends StatelessWidget {
  const _KartuLumen({required this.nilai, required this.onTap});

  final int? nilai;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progres = nilai == null
        ? 0.0
        : (nilai! / JenisSensor.lumen.maksimum).clamp(0.0, 1.0);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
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
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: JenisSensor.lumen.warna.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        JenisSensor.lumen.ikon,
                        color: JenisSensor.lumen.warna,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Intensitas Cahaya',
                            style: TextStyle(
                              color: Color(0xFF5B6478),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: <Widget>[
                              Text(
                                JenisSensor.lumen.format(nilai?.toDouble()),
                                style: const TextStyle(
                                  color: Color(0xFF101828),
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  height: 1,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                'lux',
                                style: TextStyle(
                                  color: Color(0xFF8A91A3),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: Color(0xFF101828),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.north_east_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progres,
                          minHeight: 6,
                          backgroundColor: const Color(0xFFEDF0F7),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            JenisSensor.lumen.warna,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${(progres * 100).round()}%',
                      style: const TextStyle(
                        color: Color(0xFF8A91A3),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      '0–4095',
                      style: TextStyle(color: Color(0xFF8A91A3), fontSize: 9),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KartuKoneksi extends StatelessWidget {
  const _KartuKoneksi({required this.provider, required this.onBukaPengaturan});

  final ProviderDashboard provider;
  final VoidCallback onBukaPengaturan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF1B2A5B).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF3D6BFF).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.router_outlined,
                  color: Color(0xFF3D6BFF),
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'NIM ${provider.konfigurasi.nim}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF30394D),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${provider.konfigurasi.host}:${provider.konfigurasi.port}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF8A91A3),
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PilKoneksi(status: provider.statusKoneksi, padat: true),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(child: _tombolKoneksi(provider)),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Pengaturan',
                child: Material(
                  color: const Color(0xFFF2F4FA),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: onBukaPengaturan,
                    borderRadius: BorderRadius.circular(14),
                    child: const SizedBox(
                      width: 50,
                      height: 48,
                      child: Icon(
                        Icons.tune_rounded,
                        color: Color(0xFF30394D),
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tombolKoneksi(ProviderDashboard provider) {
    switch (provider.statusKoneksi) {
      case StatusKoneksi.terhubung:
        return SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: provider.putuskan,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFE04242),
              side: const BorderSide(color: Color(0xFFF3C4C4)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.link_off_rounded, size: 18),
            label: const Text(
              'Putuskan',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        );
      case StatusKoneksi.menghubungkan:
        return SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: null,
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            label: const Text(
              'Menghubungkan...',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        );
      case StatusKoneksi.terputus:
        return SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: provider.hubungkan,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF3D6BFF),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.link_rounded, size: 18),
            label: const Text(
              'Hubungkan',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        );
    }
  }
}

class _BilahNavigasi extends StatelessWidget {
  const _BilahNavigasi({required this.indeks, required this.onPilih});

  final int indeks;
  final ValueChanged<int> onPilih;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(34),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF1B2A5B).withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _ItemNav(
                  ikon: Icons.home_rounded,
                  label: 'Beranda',
                  aktif: indeks == 0,
                  onTap: () => onPilih(0),
                ),
                const SizedBox(width: 6),
                _ItemNav(
                  ikon: Icons.bar_chart_rounded,
                  label: 'Statistik',
                  aktif: indeks == 1,
                  onTap: () => onPilih(1),
                ),
                const SizedBox(width: 6),
                _ItemNav(
                  ikon: Icons.settings_outlined,
                  label: 'Pengaturan',
                  aktif: false,
                  onTap: () => onPilih(2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemNav extends StatelessWidget {
  const _ItemNav({
    required this.ikon,
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  final IconData ikon;
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        selected: aktif,
        button: true,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: aktif
                    ? const Color(0xFFE9F9A6)
                    : const Color(0xFFF2F4FA),
                shape: BoxShape.circle,
              ),
              child: Icon(
                ikon,
                color: aktif
                    ? const Color(0xFF101828)
                    : const Color(0xFF9AA1B4),
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _namaPengguna(ProviderDashboard provider) {
  final bagian = provider.konfigurasi.username
      .split('_')
      .where((String teks) => teks.trim().isNotEmpty)
      .toList();
  final nama = bagian.isEmpty ? '' : bagian.last.trim();
  if (nama.isEmpty) {
    return 'Pengguna';
  }
  return nama[0].toUpperCase() + nama.substring(1);
}
