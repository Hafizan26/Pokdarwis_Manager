# Release Notes — Pokdarwis Manager (`v1.0.0-rc.1`)

- **Versi:** `1.0.0+1` (`versionName: 1.0.0`, `versionCode: 1`, Release Candidate 1 / RC1)
- **Tanggal Rilis:** 10 Desember 2026
- **Target Platform:** Android (`minSdkVersion: 24`, `targetSdkVersion: 36` / Android 16)
- **Artefak Build:**
  - Signed Release APK: `build/app/outputs/flutter-apk/app-release.apk` (67,2 MB)
  - Signed Release App Bundle (AAB): `build/app/outputs/bundle/release/app-release.aab` (66,6 MB)

---

## Ringkasan Fitur Utama
1. **Autentikasi & Manajemen Akun:** Login Email/Password, Google Sign-In, Registrasi akun baru, dan pemulihan kata sandi via Firebase Auth.
2. **Manajemen Profil Pokdarwis, Pengurus, Anggota, & Arsip Legalitas:** Pengelolaan data organisasi, pengurus, anggota, serta arsip SK Pembentukan/dokumen legalitas dengan dukungan unggah foto & PDF ke server lokal XAMPP (`pokdarwis_api`).
3. **Paket Wisata, Add-on, & Kalkulator Harga:** Perhitungan otomatis harga pokok, biaya operasional, margin keuntungan, pajak 11%, dan DP 50%.
4. **Manajemen Pesanan & Keuangan:** Pencatatan pesanan wisata, status pembayaran (DP/Pelunasan), cetak/bagikan invoice PDF, serta ringkasan transaksi dan ekspor Excel (`.xlsx`).

---

## Peningkatan Kualitas pada RC1 (Phase 4 — Minggu 14)
1. **Automated Testing & Defect Resolution:** 53 skenario Unit, Widget, Accessibility, dan Security Validation Test lulus (`flutter test --coverage`), ditambah 1 skenario Integration Test *End-to-End* lulus pada emulator Android (`integration_test/app_test.dart`), serta perbaikan 6 defect (`DEF-01` s.d. `DEF-06`).
2. **Code Quality & Refactoring:** `flutter analyze` bersih (`No issues found!`), konsolidasi `KalkulatorHelper.formatRupiah`, ekstraksi `UiHelper.showSnackBar`, serta *Constructor Dependency Injection* pada seluruh 5 kelas service.
3. **Performance & Accessibility:** Penyesuaian tap target minimal `48×48 dp`, penambahan `tooltip` dan `Semantics` pada tombol/ikon/avatar, caching Firestore stream di `initState()` pada `HomeScreen`, dan efisiensi decoding gambar lewat `cacheWidth`.
4. **Security Hardening (OWASP MASVS-lite):** Penonaktifan `android:allowBackup="false"`, proteksi `android/key.properties` dan berkas keystore pada `.gitignore`, validasi URL server pada `XamppFileService`, serta aturan isolasi `ownerId` pada `firestore.rules`.
5. **Release Signing:** Penandatanganan rilis menggunakan keystore produksi (`upload-keystore.jks`, alias `upload`) pada `android/app/build.gradle.kts`.

---

## Release Checklist (Verifikasi Pra-Demo)
- [x] `flutter analyze` bersih (`No issues found!`)
- [x] `flutter test --coverage` lulus (`53/53`)
- [x] `flutter test integration_test/app_test.dart` lulus (`1/1`)
- [x] `flutter build apk --release` & `flutter build appbundle --release` berhasil
- [x] `apksigner verify` terverifikasi dan `targetSdkVersion` = `36`
- [x] APK RC1 berhasil dipasang dan dijalankan pada emulator Android (`emulator-5554`)
