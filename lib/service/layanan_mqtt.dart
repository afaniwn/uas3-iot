import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import '../model/data_sensor.dart';

typedef CallbackStatusKoneksi = void Function(StatusKoneksi status);
typedef CallbackPesanMqtt = void Function(String topik, String payload);
typedef CallbackKesalahanMqtt = void Function(String pesan);

/// Membungkus seluruh proses koneksi, langganan, dan publikasi MQTT.
///
/// Kelas ini sengaja tidak bergantung pada widget/provider agar mudah diuji
/// dan agar seluruh aturan protokol MQTT berada di satu tempat.
class LayananMqtt {
  MqttServerClient? _klien;
  MqttServerClient? _klienLangganan;
  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _langgananPesan;
  int _generasi = 0;
  bool _sudahBerlangganan = false;

  StatusKoneksi statusKoneksi = StatusKoneksi.terputus;

  /// Dipanggil setiap kali status koneksi berubah.
  CallbackStatusKoneksi? onPerubahanStatus;

  /// Dipanggil untuk setiap pesan MQTT yang masuk.
  CallbackPesanMqtt? onPesanDiterima;

  /// Dipanggil ketika terjadi kesalahan yang perlu diberitahukan ke pengguna.
  CallbackKesalahanMqtt? onKesalahan;

  /// Menghubungkan aplikasi ke broker menggunakan [konfigurasi].
  ///
  /// Jika sudah ada koneksi lama, koneksi tersebut akan diputuskan terlebih
  /// dahulu. Metode ini tidak melempar error koneksi ke pemanggil; semua
  /// kegagalan dilaporkan melalui [onKesalahan] dan [onPerubahanStatus].
  Future<void> hubungkan(KonfigurasiMqtt konfigurasi) async {
    final generasi = ++_generasi;

    await _lepasKlienLama();
    if (generasi != _generasi) {
      return;
    }

    _sudahBerlangganan = false;
    _perbaruiStatus(StatusKoneksi.menghubungkan);

    final klien = MqttServerClient.withPort(
      konfigurasi.host,
      _buatClientId(),
      konfigurasi.port,
      maxConnectionAttempts: 1,
    );
    _klien = klien;

    klien
      ..keepAlivePeriod = 20
      ..autoReconnect = true
      ..resubscribeOnAutoReconnect = true
      ..connectTimeoutPeriod = 5000
      ..connectionTimeout = 5000
      ..logging(on: false)
      ..secure = false;
    // Default library adalah MQTT 3.1, jadi versi harus dinaikkan ke 3.1.1.
    klien.setProtocolV311();

    klien.onConnected = () {
      if (!_klienSaatIni(klien)) {
        return;
      }
      _perbaruiStatus(StatusKoneksi.terhubung);
      _mulaiBerlangganan(klien, konfigurasi);
    };
    klien.onDisconnected = () {
      if (!_klienSaatIni(klien)) {
        return;
      }
      _perbaruiStatus(StatusKoneksi.terputus);
    };
    klien.onAutoReconnect = () {
      if (!_klienSaatIni(klien)) {
        return;
      }
      // Koneksi benar-benar terputus; library akan mencoba menyambung ulang
      // secara otomatis setelah status ini ditampilkan.
      _perbaruiStatus(StatusKoneksi.terputus);
    };
    klien.onAutoReconnected = () {
      if (!_klienSaatIni(klien)) {
        return;
      }
      _perbaruiStatus(StatusKoneksi.terhubung);
    };

    try {
      final namaPengguna = konfigurasi.username.trim().isEmpty
          ? null
          : konfigurasi.username;
      final kataSandi = konfigurasi.password.isEmpty
          ? null
          : konfigurasi.password;

      final hasil = await klien.connect(namaPengguna, kataSandi);
      if (generasi != _generasi) {
        return;
      }

      final terhubung =
          hasil?.state == MqttConnectionState.connected ||
          klien.connectionStatus?.state == MqttConnectionState.connected;

      if (!terhubung) {
        final kode = klien.connectionStatus?.returnCode;
        if (kode == MqttConnectReturnCode.badUsernameOrPassword ||
            kode == MqttConnectReturnCode.notAuthorized) {
          _laporkanKesalahan('Autentikasi gagal');
        } else {
          _laporkanKesalahan('Broker tidak dapat terjangkau');
        }
        _perbaruiStatus(StatusKoneksi.terputus);
        await _bersihkanKlien(klien);
        return;
      }

      // Callback onConnected biasanya sudah melakukan langganan. Pemanggilan
      // ini bersifat idempoten sebagai pengaman bila callback tidak terpanggil.
      _perbaruiStatus(StatusKoneksi.terhubung);
      _mulaiBerlangganan(klien, konfigurasi);
    } on NoConnectionException {
      if (generasi != _generasi) {
        return;
      }
      _laporkanKesalahan('Broker tidak dapat terjangkau');
      _perbaruiStatus(StatusKoneksi.terputus);
      await _bersihkanKlien(klien);
    } on SocketException {
      if (generasi != _generasi) {
        return;
      }
      _laporkanKesalahan('Broker tidak dapat terjangkau');
      _perbaruiStatus(StatusKoneksi.terputus);
      await _bersihkanKlien(klien);
    } on TimeoutException {
      if (generasi != _generasi) {
        return;
      }
      _laporkanKesalahan('Broker tidak dapat terjangkau');
      _perbaruiStatus(StatusKoneksi.terputus);
      await _bersihkanKlien(klien);
    } catch (_) {
      if (generasi != _generasi) {
        return;
      }
      _laporkanKesalahan('Broker tidak dapat terjangkau');
      _perbaruiStatus(StatusKoneksi.terputus);
      await _bersihkanKlien(klien);
    }
  }

  /// Memutuskan koneksi secara manual dan menghentikan auto-reconnect.
  Future<void> putuskan() async {
    _generasi++;
    await _lepasKlienLama();
    _perbaruiStatus(StatusKoneksi.terputus);
  }

  /// Mengirim perintah START/STOP ke topik status dengan QoS 1.
  ///
  /// Mengembalikan `true` bila pesan berhasil dimasukkan ke antrean publikasi.
  Future<bool> kirimPerintah(String perintah) async {
    final klien = _klien;
    if (klien == null ||
        klien.connectionStatus?.state != MqttConnectionState.connected) {
      return false;
    }

    try {
      final pembangun = MqttClientPayloadBuilder()
        ..addString(perintah.trim().toUpperCase());
      klien.publishMessage(
        KonfigurasiMqtt.topikStatus,
        MqttQos.atLeastOnce,
        pembangun.payload!,
        retain: false,
      );
      return true;
    } catch (_) {
      _laporkanKesalahan('Gagal mengirim perintah ke broker');
      return false;
    }
  }

  /// Menghentikan seluruh sumber daya yang masih aktif.
  void dispose() {
    _generasi++;
    final langganan = _langgananPesan;
    _langgananPesan = null;
    _klienLangganan = null;
    if (langganan != null) {
      unawaited(langganan.cancel());
    }

    final klien = _klien;
    _klien = null;
    if (klien != null) {
      klien.autoReconnect = false;
      try {
        klien.disconnect();
      } catch (_) {
        // Abaikan kegagalan saat pembersihan.
      }
    }

    onPerubahanStatus = null;
    onPesanDiterima = null;
    onKesalahan = null;
  }

  void _mulaiBerlangganan(MqttServerClient klien, KonfigurasiMqtt konfigurasi) {
    if (klien.connectionStatus?.state != MqttConnectionState.connected) {
      return;
    }

    if (!identical(_klienLangganan, klien)) {
      final langgananLama = _langgananPesan;
      _langgananPesan = klien.updates?.listen(_tanganiPesanMasuk);
      _klienLangganan = klien;
      if (langgananLama != null) {
        unawaited(langgananLama.cancel());
      }
    } else {
      _langgananPesan ??= klien.updates?.listen(_tanganiPesanMasuk);
    }

    if (_sudahBerlangganan) {
      return;
    }
    _sudahBerlangganan = true;

    for (final topik in konfigurasi.daftarTopikLangganan) {
      try {
        klien.subscribe(topik, MqttQos.atMostOnce);
      } catch (_) {
        // Topik lain tetap dicoba; kegagalan langganan akan terlihat dari
        // tidak adanya data yang masuk.
      }
    }
  }

  void _tanganiPesanMasuk(List<MqttReceivedMessage<MqttMessage>> daftarPesan) {
    for (final pesan in daftarPesan) {
      final isi = pesan.payload;
      if (isi is! MqttPublishMessage) {
        continue;
      }
      final payload = MqttPublishPayload.bytesToStringAsString(
        isi.payload.message,
      );
      onPesanDiterima?.call(pesan.topic, payload);
    }
  }

  Future<void> _lepasKlienLama() async {
    final langganan = _langgananPesan;
    _langgananPesan = null;
    _klienLangganan = null;
    if (langganan != null) {
      await langganan.cancel();
    }

    final lama = _klien;
    _klien = null;
    if (lama == null) {
      return;
    }

    lama.autoReconnect = false;
    try {
      lama.disconnect();
    } catch (_) {
      // Klien mungkin belum pernah terhubung; tidak ada yang perlu dilakukan.
    }
  }

  Future<void> _bersihkanKlien(MqttServerClient klien) async {
    if (!identical(_klien, klien)) {
      return;
    }
    final langganan = _langgananPesan;
    _langgananPesan = null;
    _klienLangganan = null;
    if (langganan != null) {
      await langganan.cancel();
    }

    _klien = null;
    klien.autoReconnect = false;
    try {
      klien.disconnect();
    } catch (_) {
      // Abaikan kegagalan pembersihan.
    }
  }

  bool _klienSaatIni(MqttServerClient klien) => identical(_klien, klien);

  void _perbaruiStatus(StatusKoneksi status) {
    statusKoneksi = status;
    onPerubahanStatus?.call(status);
  }

  void _laporkanKesalahan(String pesan) {
    onKesalahan?.call(pesan);
  }

  String _buatClientId() {
    final acak = Random.secure()
        .nextInt(0xFFFF)
        .toRadixString(16)
        .padLeft(4, '0');
    return 'android-uas-${DateTime.now().millisecondsSinceEpoch}-$acak';
  }
}
