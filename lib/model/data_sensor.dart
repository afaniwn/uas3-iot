import 'package:flutter/material.dart';

/// Status koneksi aplikasi terhadap broker MQTT.
enum StatusKoneksi { terputus, menghubungkan, terhubung }

/// Keterangan singkat untuk setiap status koneksi.
extension KeteranganStatusKoneksi on StatusKoneksi {
  String get label {
    switch (this) {
      case StatusKoneksi.terputus:
        return 'Terputus';
      case StatusKoneksi.menghubungkan:
        return 'Menghubungkan';
      case StatusKoneksi.terhubung:
        return 'Terhubung';
    }
  }
}

/// Konfigurasi koneksi MQTT yang digunakan aplikasi.
///
/// Topik sensor selalu dibentuk dari [nim] agar konsisten dengan perangkat
/// ESP32 yang digunakan pada praktikum.
@immutable
class KonfigurasiMqtt {
  const KonfigurasiMqtt({
    required this.host,
    required this.port,
    required this.username,
    required this.password,
    required this.nim,
  });

  static const String hostBawaan = '10.242.121.200';
  static const int portBawaan = 1883;
  static const String usernameBawaan = 'uas25_afanin';
  static const String passwordBawaan = 'uas25_afanin';
  static const String usernameAdmin = 'uas26_admin';
  static const String nimBawaan = '33425002';
  static const String awalanTopik = 'UAS25-IOT';
  static const String topikStatus = '$awalanTopik/Status';

  final String host;
  final int port;
  final String username;
  final String password;
  final String nim;

  /// Konfigurasi awal sesuai spesifikasi UAS.
  factory KonfigurasiMqtt.bawaan() {
    return const KonfigurasiMqtt(
      host: hostBawaan,
      port: portBawaan,
      username: usernameBawaan,
      password: passwordBawaan,
      nim: nimBawaan,
    );
  }

  static String topikSuhuUntuk(String nim) => '$awalanTopik/$nim/SUHU';
  static String topikKelembapanUntuk(String nim) =>
      '$awalanTopik/$nim/KELEMBAPAN';
  static String topikLumenUntuk(String nim) => '$awalanTopik/$nim/LUMEN';

  String get topikSuhu => topikSuhuUntuk(nim);
  String get topikKelembapan => topikKelembapanUntuk(nim);
  String get topikLumen => topikLumenUntuk(nim);

  /// Daftar seluruh topik yang perlu di-subscribe aplikasi.
  List<String> get daftarTopikLangganan => <String>[
    topikSuhu,
    topikKelembapan,
    topikLumen,
    topikStatus,
  ];

  KonfigurasiMqtt salinDengan({
    String? host,
    int? port,
    String? username,
    String? password,
    String? nim,
  }) {
    return KonfigurasiMqtt(
      host: host ?? this.host,
      port: port ?? this.port,
      username: username ?? this.username,
      password: password ?? this.password,
      nim: nim ?? this.nim,
    );
  }
}

/// Representasi nilai sensor terakhir yang diterima dari broker.
@immutable
class DataSensor {
  const DataSensor({
    this.nilaiSuhu,
    this.nilaiKelembapan,
    this.nilaiLumen,
    this.statusAktif = false,
    this.waktuUpdate,
  });

  final double? nilaiSuhu;
  final double? nilaiKelembapan;
  final int? nilaiLumen;
  final bool statusAktif;
  final DateTime? waktuUpdate;

  DataSensor salinDengan({
    double? nilaiSuhu,
    double? nilaiKelembapan,
    int? nilaiLumen,
    bool? statusAktif,
    DateTime? waktuUpdate,
  }) {
    return DataSensor(
      nilaiSuhu: nilaiSuhu ?? this.nilaiSuhu,
      nilaiKelembapan: nilaiKelembapan ?? this.nilaiKelembapan,
      nilaiLumen: nilaiLumen ?? this.nilaiLumen,
      statusAktif: statusAktif ?? this.statusAktif,
      waktuUpdate: waktuUpdate ?? this.waktuUpdate,
    );
  }
}

/// Satu titik riwayat pembacaan sensor.
///
/// Nilai disimpan sebagai snapshot agar halaman statistik dapat menghitung
/// minimum, rata-rata, dan maksimum tanpa bergantung pada data broker.
@immutable
class RiwayatSensor {
  const RiwayatSensor({
    required this.waktu,
    this.suhu,
    this.kelembapan,
    this.lumen,
  });

  final DateTime waktu;
  final double? suhu;
  final double? kelembapan;
  final int? lumen;
}

/// Jenis sensor yang ditampilkan pada ringkasan dan halaman statistik.
enum JenisSensor {
  suhu(
    label: 'Suhu',
    satuan: '°C',
    minimum: 0,
    maksimum: 50,
    ikon: Icons.thermostat_rounded,
    warna: Color(0xFF3D6BFF),
  ),
  kelembapan(
    label: 'Kelembapan',
    satuan: '%',
    minimum: 0,
    maksimum: 100,
    ikon: Icons.water_drop_rounded,
    warna: Color(0xFF12B5A5),
  ),
  lumen(
    label: 'Lumen',
    satuan: 'lux',
    minimum: 0,
    maksimum: 4095,
    ikon: Icons.light_mode_rounded,
    warna: Color(0xFFF2B01E),
  );

  const JenisSensor({
    required this.label,
    required this.satuan,
    required this.minimum,
    required this.maksimum,
    required this.ikon,
    required this.warna,
  });

  final String label;
  final String satuan;
  final double minimum;
  final double maksimum;
  final IconData ikon;
  final Color warna;

  /// Mengambil nilai sensor ini dari satu sampel riwayat.
  double? nilaiDari(RiwayatSensor sampel) {
    switch (this) {
      case JenisSensor.suhu:
        return sampel.suhu;
      case JenisSensor.kelembapan:
        return sampel.kelembapan;
      case JenisSensor.lumen:
        return sampel.lumen?.toDouble();
    }
  }

  /// Format nilai sesuai karakter sensor.
  String format(double? nilai) {
    if (nilai == null) {
      return '--';
    }
    if (this == JenisSensor.lumen) {
      return nilai.round().toString();
    }
    return nilai.toStringAsFixed(1);
  }
}
