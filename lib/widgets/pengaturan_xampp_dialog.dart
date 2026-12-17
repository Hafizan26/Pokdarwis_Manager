import 'package:flutter/material.dart';

import '../services/xampp_file_service.dart';

const Color _oceanBlue = Color(0xFF087EAB);
const Color _deepBlue = Color(0xFF006591);
const Color _paleBlue = Color(0xFFE8F4FF);
const Color _navyText = Color(0xFF163B50);
const Color _secondaryText = Color(0xFF66808D);

Future<bool?> tampilkanDialogPengaturanXampp(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (_) => const _DialogPengaturanXampp(),
  );
}

class _DialogPengaturanXampp extends StatefulWidget {
  const _DialogPengaturanXampp();

  @override
  State<_DialogPengaturanXampp> createState() =>
      _DialogPengaturanXamppState();
}

class _DialogPengaturanXamppState
    extends State<_DialogPengaturanXampp> {
  final XamppFileService _xamppService = XamppFileService.instance;
  late final TextEditingController _urlController;

  bool _sedangTes = false;
  bool? _statusTerhubung;
  String? _pesanTes;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: _xamppService.baseUrl,
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _ujiKoneksi() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _sedangTes = true;
      _pesanTes = null;
    });

    final hasil = await _xamppService.cekKoneksiServer(
      urlUji: _urlController.text.trim(),
    );

    if (!mounted) return;

    setState(() {
      _sedangTes = false;
      _statusTerhubung = hasil.berhasil;
      _pesanTes = hasil.pesan;
    });
  }

  Future<void> _simpanPengaturan() async {
    final input = _urlController.text.trim();
    if (input.isEmpty) {
      setState(() {
        _statusTerhubung = false;
        _pesanTes = 'Alamat URL server tidak boleh kosong.';
      });
      return;
    }

    await _xamppService.simpanBaseUrl(input);

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  Widget _tombolPreset({
    required String label,
    required String url,
    required IconData icon,
  }) {
    final bool aktif = _urlController.text.trim() == url;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _sedangTes
            ? null
            : () {
                setState(() {
                  _urlController.text = url;
                  _pesanTes = null;
                  _statusTerhubung = null;
                });
              },
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: 9,
            horizontal: 8,
          ),
          decoration: BoxDecoration(
            color: aktif ? _oceanBlue : _paleBlue,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: aktif ? Colors.white : _deepBlue,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: aktif ? Colors.white : _deepBlue,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: const Row(
        children: [
          Icon(Icons.dns_outlined, color: _deepBlue, size: 22),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Server Penyimpanan XAMPP',
              style: TextStyle(
                color: _deepBlue,
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih mode perangkat atau masukkan alamat IPv4 laptop yang menjalankan Apache XAMPP:',
              style: TextStyle(
                color: _secondaryText,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _tombolPreset(
                  label: 'Emulator',
                  url: XamppFileService.urlDefaultEmulator,
                  icon: Icons.computer_rounded,
                ),
                const SizedBox(width: 8),
                _tombolPreset(
                  label: 'HP (Wi-Fi)',
                  url: XamppFileService.urlDefaultWifiLaptop,
                  icon: Icons.smartphone_rounded,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(
                color: _navyText,
                fontSize: 12.5,
              ),
              decoration: InputDecoration(
                labelText: 'URL API XAMPP',
                hintText: 'http://192.168.x.x/pokdarwis_api',
                filled: true,
                fillColor: _paleBlue,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _sedangTes ? null : _ujiKoneksi,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _deepBlue,
                  side: const BorderSide(color: _oceanBlue),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: _sedangTes
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _oceanBlue,
                        ),
                      )
                    : const Icon(Icons.wifi_find_rounded, size: 17),
                label: Text(
                  _sedangTes
                      ? 'Menghubungi Server...'
                      : 'Tes Koneksi Server',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (_pesanTes != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _statusTerhubung == true
                      ? const Color(0xFFE7F7ED)
                      : const Color(0xFFFFEEEE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _statusTerhubung == true
                          ? Icons.check_circle_rounded
                          : Icons.error_outline_rounded,
                      size: 16,
                      color: _statusTerhubung == true
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        _pesanTes!,
                        style: TextStyle(
                          color: _statusTerhubung == true
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text(
            'Tutup',
            style: TextStyle(color: _secondaryText),
          ),
        ),
        ElevatedButton(
          onPressed: _sedangTes ? null : _simpanPengaturan,
          style: ElevatedButton.styleFrom(
            backgroundColor: _deepBlue,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
          child: const Text('Simpan URL'),
        ),
      ],
    );
  }
}
