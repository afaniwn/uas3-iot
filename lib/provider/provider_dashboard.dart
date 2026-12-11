import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/data_sensor.dart';
import '../service/layanan_mqtt.dart';

/// Menyimpan seluruh state dashboard dan menjembatani UI dengan [LayananMqtt].
class ProviderDashboard extends ChangeNotifier {
  ProviderDashboard({
    LayananMqtt? layananMqtt,
    KonfigurasiMqtt? konfigurasi,
  }) : _layanan = layananMqtt ?? LayananMqtt(),
       _konfigurasi = konfigurasi ?? KonfigurasiMqtt.bawaan() {
    _layanan.onPerubahanStatus = _saatStatusKoneksiBerubah;
    _layanan.onPesanDiterima = _saatPesanDiterima;
    _layanan.onKesalahan = _saatTerjadiKesalahan;
  }

  static const String _kunciHost = 'mqtt_host';
  static const String _kunciPort = 'mqtt_port';
  static const String _kunciUsername = 'mqtt_username';
  static const String _kunciPassword = 'mqtt_password';
  static const String _kunciNim = 'mqtt_nim';

  final LayananMqtt _layanan;
  final StreamController<String> _pengendaliKesalahan =
      StreamController<String>.broadcast();
  final List<RiwayatSensor> _riwayat = <RiwayatSensor>[];

  static const int _batasRiwayat = 120;

  KonfigurasiMqtt _konfigurasi;
  StatusKoneksi _statusKoneksi = StatusKoneksi.terputus;
  double? _nilaiSuhu;
  double? _nilaiKelembapan;
  int? _nilaiLumen;
  bool _statusAktif = false;
  DateTime? _waktuUpdate;
  bool _sudahInisialisasi = false;
  bool _sudahDibuang = false;

  KonfigurasiMqtt get konfigurasi => _konfigurasi;
  StatusKoneksi get statusKoneksi => _statusKoneksi;
  double? get nilaiSuhu => _nilaiSuhu;
  double? get nilaiKelembapan => _nilaiKelembapan;
  int? get nilaiLumen => _nilaiLumen;
  bool get statusAktif => _statusAktif;
  DateTime? get waktuUpdate => _waktuUpdate;
  bool get terhubung => _statusKoneksi == StatusKoneksi.terhubung;
  bool get bolehMengontrol =>
      _konfigurasi.username != KonfigurasiMqtt.usernameAdmin;

  /// Riwayat pembacaan sensor selama aplikasi berjalan.
  List<RiwayatSensor> get riwayat => List<RiwayatSensor>.unmodifiable(_riwayat);

  /// Jumlah sampel yang tersimpan pada riwayat.
  int get jumlahSampel => _riwayat.length;

  /// Kejadian kesalahan untuk ditampilkan sebagai SnackBar oleh halaman.
  Stream<String> get aliranKesalahan => _pengendaliKesalahan.stream;

  /// Snapshot nilai sensor dalam satu objek.
  DataSensor get dataSensor => DataSensor(
    nilaiSuhu: _nilaiSuhu,
    nilaiKelembapan: _nilaiKelembapan,
    nilaiLumen: _nilaiLumen,
    statusAktif: _statusAktif,
    waktuUpdate: _waktuUpdate,
  );

  /// Waktu update terakhir dalam format HH:mm:ss.
  String get waktuUpdateTeks {
    final waktu = _waktuUpdate;
    if (waktu == null) {
      return '--:--:--';
    }
    final jam = waktu.hour.toString().padLeft(2, '0');
    final menit = waktu.minute.toString().padLeft(2, '0');
    final detik = waktu.second.toString().padLeft(2, '0');
    return '$jam:$menit:$detik';
  }

  /// Memuat konfigurasi yang tersimpan lalu menghubungkan secara otomatis.
  Future<void> inisialisasi() async {
    if (_sudahInisialisasi || _sudahDibuang) {
      return;
    }
    _sudahInisialisasi = true;

    try {
      final preferensi = await SharedPreferences.getInstance();
      final portTersimpan = preferensi.getInt(_kunciPort);
      _konfigurasi = KonfigurasiMqtt(
        host: preferensi.getString(_kunciHost) ?? KonfigurasiMqtt.hostBawaan,
        port: portTersimpan ?? KonfigurasiMqtt.portBawaan,
        username:
            preferensi.getString(_kunciUsername) ??
            KonfigurasiMqtt.usernameBawaan,
        password:
            preferensi.getString(_kunciPassword) ??
            KonfigurasiMqtt.passwordBawaan,
        nim: preferensi.getString(_kunciNim) ?? KonfigurasiMqtt.nimBawaan,
      );
    } catch (_) {
      _konfigurasi = KonfigurasiMqtt.bawaan();
    }

    _beritahuPerubahan();
    await hubungkan();
  }

  /// Menghubungkan ulang menggunakan konfigurasi aktif.
  Future<void> hubungkan() async {
    if (_sudahDibuang) {
      return;
    }
    _statusKoneksi = StatusKoneksi.menghubungkan;
    _beritahuPerubahan();

    try {
      await _layanan.hubungkan(_konfigurasi);
    } catch (_) {
      if (_sudahDibuang) {
        return;
      }
      _statusKoneksi = StatusKoneksi.terputus;
      _beritahuPerubahan();
      _saatTerjadiKesalahan('Broker tidak dapat terjangkau');
    }
  }

  /// Memutuskan koneksi dari broker.
  Future<void> putuskan() async {
    await _layanan.putuskan();
    if (_sudahDibuang) {
      return;
    }
    _statusKoneksi = StatusKoneksi.terputus;
    _beritahuPerubahan();
  }

  /// Menyimpan konfigurasi baru lalu memulai koneksi ulang di latar belakang.
  Future<void> simpanDanHubungkanUlang(KonfigurasiMqtt konfigurasiBaru) async {
    final preferensi = await SharedPreferences.getInstance();
    await preferensi.setString(_kunciHost, konfigurasiBaru.host);
    await preferensi.setInt(_kunciPort, konfigurasiBaru.port);
    await preferensi.setString(_kunciUsername, konfigurasiBaru.username);
    await preferensi.setString(_kunciPassword, konfigurasiBaru.password);
    await preferensi.setString(_kunciNim, konfigurasiBaru.nim);

    _konfigurasi = konfigurasiBaru;
    _setelUlangNilaiSensor();
    _beritahuPerubahan();
    unawaited(hubungkan());
  }

  /// Mengirim START/STOP dan memperbarui status lokal setelah berhasil.
  Future<bool> kirimPerintah(String perintah) async {
    final teks = perintah.trim().toUpperCase();
    if (teks != 'START' && teks != 'STOP') {
      return false;
    }
    if (!bolehMengontrol || _statusKoneksi != StatusKoneksi.terhubung) {
      return false;
    }

    final berhasil = await _layanan.kirimPerintah(teks);
    if (berhasil && !_sudahDibuang) {
      _statusAktif = teks == 'START';
      _beritahuPerubahan();
    }
    return berhasil;
  }

  void _saatStatusKoneksiBerubah(StatusKoneksi status) {
    if (_sudahDibuang) {
      return;
    }
    _statusKoneksi = status;
    _beritahuPerubahan();
  }

  void _saatPesanDiterima(String topik, String payload) {
    if (_sudahDibuang) {
      return;
    }

    final teks = payload.trim();
    if (teks.isEmpty) {
      return;
    }

    if (topik == KonfigurasiMqtt.topikStatus) {
      switch (teks.toUpperCase()) {
        case 'START':
          _statusAktif = true;
          _beritahuPerubahan();
          return;
        case 'STOP':
          _statusAktif = false;
          _beritahuPerubahan();
          return;
        default:
          // Payload status yang tidak dikenal diabaikan.
          return;
      }
    }

    final konfigurasi = _konfigurasi;
    if (topik == konfigurasi.topikSuhu) {
      final nilai = double.tryParse(teks);
      if (nilai == null) {
        return;
      }
      _nilaiSuhu = nilai;
    } else if (topik == konfigurasi.topikKelembapan) {
      final nilai = double.tryParse(teks);
      if (nilai == null) {
        return;
      }
      _nilaiKelembapan = nilai;
    } else if (topik == konfigurasi.topikLumen) {
      final nilai = int.tryParse(teks);
      if (nilai == null) {
        return;
      }
      _nilaiLumen = nilai;
    } else {
      return;
    }

    final sekarang = DateTime.now();
    _waktuUpdate = sekarang;
    _catatRiwayat(sekarang);
    _beritahuPerubahan();
  }

  /// Menyimpan snapshot sensor terbaru ke riwayat.
  ///
  /// Beberapa topik sensor dikirim hampir bersamaan oleh ESP32. Jika sampel
  /// terakhir masih sangat baru, sampel tersebut diperbarui agar grafik tidak
  /// dipenuhi titik duplikat.
  void _catatRiwayat(DateTime waktu) {
    final sampel = RiwayatSensor(
      waktu: waktu,
      suhu: _nilaiSuhu,
      kelembapan: _nilaiKelembapan,
      lumen: _nilaiLumen,
    );

    if (_riwayat.isNotEmpty &&
        waktu.difference(_riwayat.last.waktu).inMilliseconds < 700) {
      _riwayat[_riwayat.length - 1] = sampel;
      return;
    }

    _riwayat.add(sampel);
    if (_riwayat.length > _batasRiwayat) {
      _riwayat.removeAt(0);
    }
  }

  /// Menghapus seluruh riwayat statistik sesi ini.
  void bersihkanRiwayat() {
    if (_riwayat.isEmpty || _sudahDibuang) {
      return;
    }
    _riwayat.clear();
    _beritahuPerubahan();
  }

  void _saatTerjadiKesalahan(String pesan) {
    if (_sudahDibuang || _pengendaliKesalahan.isClosed) {
      return;
    }
    _pengendaliKesalahan.add(pesan);
  }

  void _setelUlangNilaiSensor() {
    _nilaiSuhu = null;
    _nilaiKelembapan = null;
    _nilaiLumen = null;
    _statusAktif = false;
    _waktuUpdate = null;
    _riwayat.clear();
  }

  void _beritahuPerubahan() {
    if (!_sudahDibuang) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sudahDibuang = true;
    _layanan.dispose();
    _pengendaliKesalahan.close();
    super.dispose();
  }
}
