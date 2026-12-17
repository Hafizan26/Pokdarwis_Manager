# Pokdarwis Manager

Aplikasi mobile berbasis **Flutter** untuk membantu pengelolaan operasional **Kelompok Sadar Wisata (Pokdarwis)** secara terpadu — mulai dari administrasi organisasi, arsip legalitas, paket wisata, kalkulator harga, hingga pesanan, invoice PDF, dan laporan keuangan Excel.

---

## Fitur Utama

1. **Autentikasi & Keamanan Akun**
   - Login menggunakan **Email & Kata Sandi** atau **Google Sign-In** (Firebase Authentication).
   - Registrasi akun baru dan pemulihan kata sandi (*Lupa Password*).
   - Isolasi data per akun menggunakan `ownerId` pada `firestore.rules`.

2. **Profil Pokdarwis, Pengurus, Anggota & Arsip Legalitas**
   - Pengelolaan profil organisasi Pokdarwis.
   - Pendataan pengurus dan anggota lengkap dengan foto profil.
   - Penyimpanan arsip dokumen legalitas (SK Pembentukan, surat izin, dll.) dalam format gambar (`JPG/PNG`) maupun `PDF` ke server lokal XAMPP (`pokdarwis_api`).

3. **Paket Wisata, Add-on & Kalkulator Harga**
   - Pengelolaan daftar paket wisata dan layanan tambahan (*add-on*).
   - Kalkulator harga otomatis yang menghitung harga pokok, biaya operasional, margin keuntungan, pajak **11%**, dan uang muka (**DP 50%**).

4. **Pesanan & Laporan Keuangan**
   - Pencatatan pesanan wisatawan beserta status pembayaran (**DP** / **Lunas**).
   - Pembuatan, cetak, dan bagikan **Invoice PDF** langsung dari aplikasi.
   - Ringkasan transaksi keuangan serta ekspor laporan ke format **Excel (`.xlsx`)**.

---

## Prasyarat Sistem

Sebelum menjalankan proyek ini dari kode sumber, pastikan perangkat Anda memiliki:

- **Flutter SDK** & **Dart SDK** (`^3.13.4`)
- **Android Studio / Android SDK** (`minSdkVersion 24`, `targetSdkVersion 36`)
- **Akun & Proyek Firebase** (Authentication & Cloud Firestore)
- **XAMPP** (Apache + PHP) untuk server penyimpanan berkas foto dan arsip dokumen

---

## Panduan Instalasi & Konfigurasi

### 1. Clone Repository & Pasang Dependensi

```bash
git clone https://github.com/Hafizan26/Pokdarwis_Manager.git
cd Pokdarwis_Manager
flutter pub get
```

### 2. Konfigurasi Firebase

Demi keamanan repository publik, file `android/app/google-services.json` dan `lib/firebase_options.dart` tidak disertakan di GitHub. Buat ulang keduanya untuk proyek Firebase Anda:

1. Buat proyek baru di [Firebase Console](https://console.firebase.google.com/).
2. Aktifkan **Authentication** dengan metode **Email/Password** dan **Google Sign-In**.
3. Aktifkan **Cloud Firestore**.
4. Pasang FlutterFire CLI dan hubungkan proyek:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Perintah ini akan menghasilkan `lib/firebase_options.dart` dan `android/app/google-services.json` secara otomatis.
5. Terapkan aturan keamanan Firestore:
   - Buka **Firebase Console → Firestore Database → Rules**, lalu salin isi file `firestore.rules` dan klik **Publish**.
   - Jika saat menjalankan query gabungan muncul pesan *index required*, klik tautan **Create Index** yang diberikan Firebase (atau deploy `firestore.indexes.json` via Firebase CLI).

### 3. Konfigurasi Server Berkas XAMPP (Wajib untuk Upload Foto & Dokumen)

Aplikasi menyimpan file fisik (foto profil, pengurus, anggota, paket, dan dokumen arsip) melalui API PHP di XAMPP:

1. Salin folder `xampp_server/pokdarwis_api/` ke direktori `htdocs` XAMPP Anda:
   ```text
   C:\xampp\htdocs\pokdarwis_api\
   ├── delete.php
   ├── ping.php
   └── upload.php
   ```
2. Buka **XAMPP Control Panel** lalu klik **Start** pada layanan **Apache**.
3. Pastikan server aktif dengan membuka alamat berikut di browser:
   ```text
   http://localhost/pokdarwis_api/ping.php
   ```
   Jika berhasil, browser akan menampilkan respons JSON dengan `"status": true`.

> **Catatan:** Folder `uploads/` akan otomatis dibuat oleh `upload.php` saat pertama kali ada foto atau dokumen yang diunggah.

### 4. Jalankan Aplikasi

Hubungkan emulator Android atau perangkat fisik (USB Debugging aktif), lalu jalankan:

```bash
flutter run
```

---

## Cara Menggunakan Aplikasi

### 1. Masuk atau Daftar Akun
- Buka aplikasi **Pokdarwis Manager**.
- Pilih **Daftar** untuk membuat akun Pokdarwis baru menggunakan email & kata sandi, atau langsung masuk dengan **Google Sign-In**.
- Setiap akun memiliki ruang data tersendiri yang aman (terpisah antar Pokdarwis).

### 2. Mengatur Koneksi Server XAMPP di Aplikasi
Agar fitur unggah & lihat foto/berkas berfungsi:
1. Masuk ke menu **Profil** atau **Arsip Legalitas**, lalu tekan ikon **Pengaturan Server XAMPP**.
2. Masukkan URL server sesuai perangkat yang Anda gunakan:
   - **Emulator Android:** `http://10.0.2.2/pokdarwis_api`
   - **HP Android Fisik (satu jaringan Wi-Fi dengan laptop):** `http://<IP-LAPTOP-ANDA>/pokdarwis_api`  
     *(Cek IP laptop di Windows lewat Command Prompt dengan mengetik `ipconfig`, lalu lihat bagian **IPv4 Address**, contoh: `http://192.168.1.15/pokdarwis_api`.)*
3. Tekan **Uji Koneksi** untuk memastikan status terhubung, lalu klik **Simpan**.

### 3. Mengelola Organisasi & Arsip
- **Profil Pokdarwis:** Lengkapi informasi identitas dan foto profil organisasi.
- **Pengurus & Anggota:** Tambah, ubah, lihat detail, atau hapus data pengurus dan anggota beserta foto profilnya.
- **Arsip Legalitas:** Unggah dokumen penting (SK, izin usaha, sertifikat) dalam format **JPG, PNG, atau PDF** (maksimal **10 MB** per berkas).

### 4. Mengelola Paket Wisata & Kalkulator Harga
- Buka menu **Paket Wisata** untuk menambahkan paket wisata baru lengkap dengan foto dan layanan tambahan (*Add-on*).
- Gunakan fitur **Kalkulator Harga** untuk menghitung rincian biaya produksi, operasional, margin keuntungan, pajak 11%, serta nominal DP 50% secara otomatis.

### 5. Mengelola Pesanan, Invoice & Keuangan
- Buka menu **Pesanan** untuk mencatat pemesanan paket wisata oleh tamu.
- Perbarui status pembayaran (DP / Lunas) pada halaman detail pesanan.
- Gunakan tombol **Invoice PDF** untuk mencetak atau membagikan tagihan ke wisatawan.
- Buka menu **Keuangan** untuk memantau ringkasan pemasukan/transaksi dan mengekspor laporan ke file **Excel (`.xlsx`)**.

---

## Struktur Direktori

```text
pokdarwis_manager/
├── android/                  # Konfigurasi proyek Android & Gradle
├── assets/images/            # Aset gambar & ikon aplikasi
├── integration_test/         # Pengujian End-to-End (E2E)
├── lib/
│   ├── main.dart             # Titik masuk aplikasi
│   ├── screens/              # Halaman UI (Home, Profil, Paket, Pesanan, Keuangan, dll.)
│   ├── services/             # Layanan Firestore & XamppFileService
│   ├── utils/                # Helper kalkulasi rupiah & UI
│   └── widgets/              # Komponen UI reusable (Avatar, Dialog XAMPP, dll.)
├── test/                     # Unit test, widget test, aksesibilitas & keamanan
├── xampp_server/
│   └── pokdarwis_api/        # Backend PHP lokal (upload.php, delete.php, ping.php)
├── firebase.json             # Konfigurasi proyek Firebase
├── firestore.rules           # Aturan keamanan Firestore (isolasi ownerId)
├── firestore.indexes.json    # Definisi index Firestore
├── pubspec.yaml              # Daftar dependensi Flutter
└── RELEASE_NOTES.md          # Catatan rilis versi aplikasi
```

---

## Pengujian & Build Rilis

### Analisis Kode & Pengujian
```bash
# Analisis statis
flutter analyze

# Menjalankan unit & widget test dengan coverage
flutter test --coverage

# Menjalankan integration test (pastikan emulator/perangkat terhubung)
flutter test integration_test/app_test.dart
```

### Build APK / App Bundle Rilis (Android)
1. Salin `android/key.properties.example` menjadi `android/key.properties`, lalu isi informasi keystore Anda.
2. Letakkan file keystore (`.jks`) pada lokasi yang sesuai di `android/app/`.
3. Jalankan perintah build:
   ```bash
   # Build Release APK
   flutter build apk --release

   # Build Android App Bundle (AAB)
   flutter build appbundle --release
   ```

---

## Pemecahan Masalah (Troubleshooting)

| Kendala | Solusi |
| :--- | :--- |
| Error `firebase_options.dart` tidak ditemukan | Jalankan `flutterfire configure` untuk membuat file konfigurasi Firebase Anda sendiri. |
| Foto/dokumen gagal diunggah atau tidak tampil | Pastikan **Apache** di XAMPP aktif, folder `pokdarwis_api` ada di `htdocs`, dan IP pada dialog **Pengaturan Server XAMPP** sudah sesuai (`10.0.2.2` untuk emulator atau IP Wi-Fi laptop untuk HP fisik). |
| Koneksi HP fisik ke XAMPP ditolak | Pastikan HP dan laptop berada di jaringan Wi-Fi yang sama, serta izinkan port `80` (Apache) pada **Windows Defender Firewall**. |
| Error `PERMISSION_DENIED` atau `FAILED_PRECONDITION` di Firestore | Pastikan `firestore.rules` sudah di-publish di Firebase Console dan buat index yang diminta melalui tautan pada pesan error log. |
