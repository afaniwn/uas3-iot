import 'package:flutter_test/flutter_test.dart';
import 'package:uas/model/data_sensor.dart';
import 'package:uas/provider/provider_dashboard.dart';
import 'package:uas/service/layanan_mqtt.dart';

class _LayananMqttPencatat extends LayananMqtt {
  int jumlahPerintah = 0;

  @override
  Future<bool> kirimPerintah(String perintah) async {
    jumlahPerintah++;
    return true;
  }
}

void main() {
  group('KonfigurasiMqtt', () {
    test('nilai bawaan sesuai spesifikasi UAS', () {
      final konfigurasi = KonfigurasiMqtt.bawaan();

      expect(konfigurasi.host, '10.242.121.200');
      expect(konfigurasi.port, 1883);
      expect(konfigurasi.username, 'uas25_afanin');
      expect(konfigurasi.password, 'uas25_afanin');
      expect(konfigurasi.nim, '33425002');
    });

    test('topik dibentuk dari NIM', () {
      final konfigurasi = KonfigurasiMqtt.bawaan();

      expect(konfigurasi.topikSuhu, 'UAS25-IOT/33425002/SUHU');
      expect(konfigurasi.topikKelembapan, 'UAS25-IOT/33425002/KELEMBAPAN');
      expect(konfigurasi.topikLumen, 'UAS25-IOT/33425002/LUMEN');
      expect(KonfigurasiMqtt.topikStatus, 'UAS25-IOT/Status');
      expect(konfigurasi.daftarTopikLangganan, <String>[
        'UAS25-IOT/33425002/SUHU',
        'UAS25-IOT/33425002/KELEMBAPAN',
        'UAS25-IOT/33425002/LUMEN',
        'UAS25-IOT/Status',
      ]);
    });

    test('salinDengan mengganti NIM tanpa mengubah nilai lain', () {
      final konfigurasi = KonfigurasiMqtt.bawaan().salinDengan(nim: '12345678');

      expect(konfigurasi.nim, '12345678');
      expect(konfigurasi.topikSuhu, 'UAS25-IOT/12345678/SUHU');
      expect(konfigurasi.host, KonfigurasiMqtt.hostBawaan);
    });
  });

  group('DataSensor', () {
    test('salinDengan mempertahankan nilai yang tidak diubah', () {
      final awal = DataSensor(
        nilaiSuhu: 29.5,
        nilaiKelembapan: 84,
        waktuUpdate: DateTime(2026, 12, 11, 10, 30, 15),
      );

      final baru = awal.salinDengan(nilaiLumen: 904, statusAktif: true);

      expect(baru.nilaiSuhu, 29.5);
      expect(baru.nilaiKelembapan, 84);
      expect(baru.nilaiLumen, 904);
      expect(baru.statusAktif, isTrue);
      expect(baru.waktuUpdate, awal.waktuUpdate);
    });
  });

  test('label status koneksi berbahasa Indonesia', () {
    expect(StatusKoneksi.terhubung.label, 'Terhubung');
    expect(StatusKoneksi.terputus.label, 'Terputus');
    expect(StatusKoneksi.menghubungkan.label, 'Menghubungkan');
  });

  group('ProviderDashboard', () {
    late LayananMqtt layanan;
    late ProviderDashboard provider;

    setUp(() {
      layanan = LayananMqtt();
      provider = ProviderDashboard(layananMqtt: layanan);
    });

    tearDown(() {
      provider.dispose();
    });

    test('memproses payload sensor dan status dengan benar', () {
      layanan.onPesanDiterima!('UAS25-IOT/33425002/SUHU', '29.5');
      layanan.onPesanDiterima!('UAS25-IOT/33425002/KELEMBAPAN', '84.0');
      layanan.onPesanDiterima!('UAS25-IOT/33425002/LUMEN', '904');

      expect(provider.nilaiSuhu, 29.5);
      expect(provider.nilaiKelembapan, 84.0);
      expect(provider.nilaiLumen, 904);
      expect(provider.waktuUpdate, isNotNull);

      layanan.onPesanDiterima!('UAS25-IOT/Status', ' start ');
      expect(provider.statusAktif, isTrue);

      layanan.onPesanDiterima!('UAS25-IOT/Status', 'STOP');
      expect(provider.statusAktif, isFalse);
    });

    test('mengabaikan payload sensor dan status yang tidak valid', () {
      layanan.onPesanDiterima!('UAS25-IOT/33425002/SUHU', 'panas');
      layanan.onPesanDiterima!('UAS25-IOT/33425002/LUMEN', '904.5');
      layanan.onPesanDiterima!('UAS25-IOT/Status', 'NYALA');

      expect(provider.nilaiSuhu, isNull);
      expect(provider.nilaiLumen, isNull);
      expect(provider.statusAktif, isFalse);
      expect(provider.waktuUpdate, isNull);
    });

    test('akun admin tidak dapat mengirim perintah kontrol', () async {
      final layananAdmin = _LayananMqttPencatat();
      final providerAdmin = ProviderDashboard(
        layananMqtt: layananAdmin,
        konfigurasi: KonfigurasiMqtt.bawaan().salinDengan(
          username: KonfigurasiMqtt.usernameAdmin,
        ),
      );
      addTearDown(providerAdmin.dispose);
      layananAdmin.onPerubahanStatus!(StatusKoneksi.terhubung);

      expect(providerAdmin.bolehMengontrol, isFalse);
      expect(await providerAdmin.kirimPerintah('START'), isFalse);
      expect(layananAdmin.jumlahPerintah, 0);
    });

    test('mencatat riwayat sensor dan dapat membersihkannya', () {
      layanan.onPesanDiterima!('UAS25-IOT/33425002/SUHU', '29.5');
      layanan.onPesanDiterima!('UAS25-IOT/33425002/KELEMBAPAN', '84.0');
      layanan.onPesanDiterima!('UAS25-IOT/33425002/LUMEN', '904');

      expect(provider.jumlahSampel, 1);
      final sampel = provider.riwayat.single;
      expect(sampel.suhu, 29.5);
      expect(sampel.kelembapan, 84.0);
      expect(sampel.lumen, 904);

      layanan.onPesanDiterima!('UAS25-IOT/Status', 'START');
      expect(provider.jumlahSampel, 1);

      provider.bersihkanRiwayat();
      expect(provider.jumlahSampel, 0);
      expect(provider.riwayat, isEmpty);
    });
  });
}
