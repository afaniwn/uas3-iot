import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../model/data_sensor.dart';
import '../provider/provider_dashboard.dart';
import '../widget/latar_gradien.dart';

class HalamanPengaturan extends StatefulWidget {
  const HalamanPengaturan({super.key});

  @override
  State<HalamanPengaturan> createState() => _HalamanPengaturanState();
}

class _HalamanPengaturanState extends State<HalamanPengaturan> {
  final GlobalKey<FormState> _kunciForm = GlobalKey<FormState>();

  late final TextEditingController _pengendaliHost;
  late final TextEditingController _pengendaliPort;
  late final TextEditingController _pengendaliUsername;
  late final TextEditingController _pengendaliPassword;
  late final TextEditingController _pengendaliNim;

  bool _sembunyikanPassword = true;
  bool _sedangMenyimpan = false;

  @override
  void initState() {
    super.initState();
    final konfigurasi = context.read<ProviderDashboard>().konfigurasi;
    _pengendaliHost = TextEditingController(text: konfigurasi.host);
    _pengendaliPort = TextEditingController(text: konfigurasi.port.toString());
    _pengendaliUsername = TextEditingController(text: konfigurasi.username);
    _pengendaliPassword = TextEditingController(text: konfigurasi.password);
    _pengendaliNim = TextEditingController(text: konfigurasi.nim);
  }

  @override
  void dispose() {
    _pengendaliHost.dispose();
    _pengendaliPort.dispose();
    _pengendaliUsername.dispose();
    _pengendaliPassword.dispose();
    _pengendaliNim.dispose();
    super.dispose();
  }

  String? _validasiWajib(String? nilai, String nama) {
    if (nilai == null || nilai.trim().isEmpty) {
      return '$nama wajib diisi';
    }
    return null;
  }

  String? _validasiPort(String? nilai) {
    if (nilai == null || nilai.trim().isEmpty) {
      return 'Port wajib diisi';
    }
    final port = int.tryParse(nilai.trim());
    if (port == null || port < 1 || port > 65535) {
      return 'Port harus berupa angka 1–65535';
    }
    return null;
  }

  String? _validasiNim(String? nilai) {
    final teks = nilai?.trim() ?? '';
    if (teks.isEmpty) {
      return 'NIM wajib diisi';
    }
    if (RegExp(r'[\s/+#]').hasMatch(teks)) {
      return 'NIM tidak boleh mengandung spasi, /, +, atau #';
    }
    return null;
  }

  Future<void> _simpan() async {
    if (_sedangMenyimpan || !_kunciForm.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _sedangMenyimpan = true);

    final provider = context.read<ProviderDashboard>();
    final messenger = ScaffoldMessenger.of(context);
    final konfigurasiBaru = KonfigurasiMqtt(
      host: _pengendaliHost.text.trim(),
      port: int.parse(_pengendaliPort.text.trim()),
      username: _pengendaliUsername.text.trim(),
      password: _pengendaliPassword.text,
      nim: _pengendaliNim.text.trim(),
    );

    try {
      await provider.simpanDanHubungkanUlang(konfigurasiBaru);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _sedangMenyimpan = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan konfigurasi'),
          backgroundColor: Color(0xFFB3261E),
        ),
      );
      return;
    }

    if (!mounted) {
      return;
    }
    setState(() => _sedangMenyimpan = false);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Konfigurasi tersimpan. Menghubungkan ulang...'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LatarGradien(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Pengaturan')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _kunciForm,
                child: ListView(
                  key: const ValueKey<String>('daftar-pengaturan'),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF0FF),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFD8E3FF)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            Icons.info_outline_rounded,
                            color: Color(0xFF3D6BFF),
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Pengaturan disimpan di perangkat. Topik MQTT '
                              'dibentuk otomatis dari NIM yang diisi.',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.45,
                                color: Color(0xFF33415C),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const _JudulBagian(
                      judul: 'Koneksi Broker',
                      ikon: Icons.router_outlined,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _pengendaliHost,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: const InputDecoration(
                        labelText: 'Host',
                        hintText: '10.242.121.200',
                        prefixIcon: Icon(Icons.dns_outlined),
                      ),
                      validator: (nilai) => _validasiWajib(nilai, 'Host'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pengendaliPort,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Port',
                        hintText: '1883',
                        prefixIcon: Icon(Icons.lan_outlined),
                      ),
                      validator: _validasiPort,
                    ),
                    const SizedBox(height: 20),
                    const _JudulBagian(
                      judul: 'Autentikasi',
                      ikon: Icons.lock_outline_rounded,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _pengendaliUsername,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        hintText: 'uas25_afanin',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pengendaliPassword,
                      obscureText: _sembunyikanPassword,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.key_rounded),
                        suffixIcon: IconButton(
                          tooltip: _sembunyikanPassword
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          onPressed: () {
                            setState(
                              () =>
                                  _sembunyikanPassword = !_sembunyikanPassword,
                            );
                          },
                          icon: Icon(
                            _sembunyikanPassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const _JudulBagian(
                      judul: 'Identitas Perangkat',
                      ikon: Icons.badge_outlined,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _pengendaliNim,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'NIM',
                        hintText: '33425002',
                        prefixIcon: Icon(Icons.tag_rounded),
                      ),
                      validator: _validasiNim,
                    ),
                    const SizedBox(height: 16),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _pengendaliNim,
                      builder:
                          (BuildContext context, TextEditingValue nilai, _) {
                            final nim = nilai.text.trim().isEmpty
                                ? '{NIM}'
                                : nilai.text.trim();
                            return _PratinjauTopik(nim: nim);
                          },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _sedangMenyimpan ? null : _simpan,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF3D6BFF),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        icon: _sedangMenyimpan
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_rounded),
                        label: Text(
                          _sedangMenyimpan
                              ? 'Menyimpan...'
                              : 'Simpan & Hubungkan Ulang',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JudulBagian extends StatelessWidget {
  const _JudulBagian({required this.judul, required this.ikon});

  final String judul;
  final IconData ikon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(ikon, size: 18, color: const Color(0xFF3D6BFF)),
        const SizedBox(width: 7),
        Text(
          judul,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Color(0xFF30394D),
          ),
        ),
      ],
    );
  }
}

class _PratinjauTopik extends StatelessWidget {
  const _PratinjauTopik({required this.nim});

  final String nim;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4E8F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Topik yang digunakan',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF5B6478),
            ),
          ),
          const SizedBox(height: 8),
          _BarisTopik(topik: KonfigurasiMqtt.topikSuhuUntuk(nim)),
          _BarisTopik(topik: KonfigurasiMqtt.topikKelembapanUntuk(nim)),
          _BarisTopik(topik: KonfigurasiMqtt.topikLumenUntuk(nim)),
          const _BarisTopik(topik: KonfigurasiMqtt.topikStatus),
        ],
      ),
    );
  }
}

class _BarisTopik extends StatelessWidget {
  const _BarisTopik({required this.topik});

  final String topik;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.chevron_right_rounded,
            size: 15,
            color: Color(0xFF3D6BFF),
          ),
          const SizedBox(width: 3),
          Expanded(
            child: Text(
              topik,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF6B7280),
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
