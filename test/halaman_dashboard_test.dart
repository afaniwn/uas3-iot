import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:uas/halaman/halaman_dashboard.dart';
import 'package:uas/halaman/halaman_pengaturan.dart';
import 'package:uas/halaman/halaman_statistik.dart';
import 'package:uas/model/data_sensor.dart';
import 'package:uas/provider/provider_dashboard.dart';
import 'package:uas/service/layanan_mqtt.dart';
import 'package:uas/widget/grafik_sensor.dart';

/// Provider tanpa inisialisasi otomatis agar widget test tidak membuka
/// koneksi jaringan maupun plugin penyimpanan.
class _ProviderUji extends ProviderDashboard {
  _ProviderUji({super.layananMqtt, super.konfigurasi});

  @override
  Future<void> inisialisasi() async {}
}

void main() {
  testWidgets('dashboard dan halaman statistik merender data sensor', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 1600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final layanan = LayananMqtt();
    final provider = _ProviderUji(layananMqtt: layanan);
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ProviderDashboard>.value(
        value: provider,
        child: const MaterialApp(home: HalamanDashboard()),
      ),
    );
    await tester.pump();

    expect(find.text('Hello,'), findsOneWidget);
    expect(find.text('Afanin!'), findsOneWidget);
    expect(find.text('Kontrol Perangkat'), findsOneWidget);
    expect(find.text('Ringkasan Sensor'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
    expect(find.textContaining('--:--:--'), findsOneWidget);
    expect(find.byTooltip('Beranda'), findsOneWidget);
    expect(find.byTooltip('Statistik'), findsOneWidget);

    layanan.onPesanDiterima!('UAS25-IOT/33425002/SUHU', '29.5');
    layanan.onPesanDiterima!('UAS25-IOT/33425002/KELEMBAPAN', '84.0');
    layanan.onPesanDiterima!('UAS25-IOT/33425002/LUMEN', '904');
    layanan.onPesanDiterima!('UAS25-IOT/Status', 'START');
    layanan.onPerubahanStatus!(StatusKoneksi.terhubung);
    await tester.pump();

    expect(find.text('29.5'), findsWidgets);
    expect(find.text('84.0'), findsWidgets);
    expect(find.text('904'), findsWidgets);
    expect(find.text('On'), findsOneWidget);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    expect(find.text('Putuskan'), findsOneWidget);

    await tester.tap(find.byTooltip('Statistik'));
    await tester.pumpAndSettle();

    expect(find.byType(HalamanStatistik), findsOneWidget);
    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('Kondisi Saat Ini'), findsOneWidget);
    expect(find.text('Riwayat Suhu'), findsOneWidget);
    expect(find.byType(GrafikGarisSensor), findsOneWidget);
    expect(find.text('1 data'), findsOneWidget);
    expect(find.text('Rincian Semua Sensor'), findsOneWidget);
    expect(find.text('Hapus Riwayat'), findsOneWidget);

    await tester.tap(find.byTooltip('Beranda'));
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan Sensor'), findsOneWidget);

    await tester.tap(find.byTooltip('Pengaturan').first);
    await tester.pumpAndSettle();

    expect(find.byType(HalamanPengaturan), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Simpan & Hubungkan Ulang'), findsOneWidget);
  });

  testWidgets('beranda dapat digulir hingga kartu koneksi terlihat', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final layanan = LayananMqtt();
    final provider = _ProviderUji(layananMqtt: layanan);
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ProviderDashboard>.value(
        value: provider,
        child: const MaterialApp(home: HalamanDashboard()),
      ),
    );
    await tester.pump();

    final daftar = find.byKey(const ValueKey<String>('daftar-beranda'));
    expect(daftar, findsOneWidget);
    expect(find.text('NIM 33425002'), findsNothing);

    await tester.drag(daftar, const Offset(0, -700));
    await tester.pumpAndSettle();

    expect(find.text('NIM 33425002'), findsOneWidget);
    expect(find.text('Hubungkan'), findsOneWidget);
  });

  testWidgets('akun admin tidak dapat menekan tombol START/STOP', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 1600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final layanan = LayananMqtt();
    final provider = _ProviderUji(
      layananMqtt: layanan,
      konfigurasi: KonfigurasiMqtt.bawaan().salinDengan(
        username: KonfigurasiMqtt.usernameAdmin,
      ),
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ProviderDashboard>.value(
        value: provider,
        child: const MaterialApp(home: HalamanDashboard()),
      ),
    );
    layanan.onPerubahanStatus!(StatusKoneksi.terhubung);
    await tester.pump();

    final tombolAdmin = find.byTooltip('Akun admin hanya dapat melihat data');
    expect(tombolAdmin, findsOneWidget);
    await tester.tap(tombolAdmin);
    await tester.pump();

    expect(
      find.text('Gagal mengirim perintah. Periksa koneksi broker.'),
      findsNothing,
    );
  });
}
