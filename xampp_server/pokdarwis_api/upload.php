<?php
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');
header('Content-Type: application/json; charset=utf-8');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

date_default_timezone_set('Asia/Jakarta');

function kirimRespon(int $kodeHttp, bool $status, string $pesan, array $dataTambahan = []): void {
    http_response_code($kodeHttp);
    echo json_encode(array_merge([
        'status' => $status,
        'message' => $pesan,
    ], $dataTambahan));
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    kirimRespon(405, false, 'Metode request harus POST.');
}

// 1. Validasi folder tujuan (whitelist ketat)
$daftarFolderValid = ['profil', 'pengurus', 'anggota', 'arsip', 'paket'];
$folder = isset($_POST['folder']) ? strtolower(trim($_POST['folder'])) : '';

if (!in_array($folder, $daftarFolderValid, true)) {
    kirimRespon(400, false, 'Kategori folder tujuan tidak valid.');
}

// 2. Pastikan file dikirim
if (!isset($_FILES['file'])) {
    kirimRespon(400, false, 'Tidak ada berkas yang dikirim.');
}

$file = $_FILES['file'];

if ($file['error'] !== UPLOAD_ERR_OK) {
    kirimRespon(400, false, 'Gagal menerima berkas (kode error: ' . $file['error'] . ').');
}

// 3. Validasi ukuran maksimal (10 MB)
$batasUkuran = 10 * 1024 * 1024;
if ($file['size'] <= 0 || $file['size'] > $batasUkuran) {
    kirimRespon(400, false, 'Ukuran berkas maksimal 10 MB.');
}

// 4. Validasi ekstensi dan tipe MIME asli
$namaAsli = $file['name'] ?? '';
$ekstensi = strtolower(pathinfo($namaAsli, PATHINFO_EXTENSION));

$ekstensiGambar = ['jpg', 'jpeg', 'png'];
$ekstensiArsip = ['pdf', 'jpg', 'jpeg', 'png'];

$ekstensiDiizinkan = ($folder === 'arsip') ? $ekstensiArsip : $ekstensiGambar;

if (!in_array($ekstensi, $ekstensiDiizinkan, true)) {
    $daftarTeks = strtoupper(implode(', ', $ekstensiDiizinkan));
    kirimRespon(400, false, 'Format berkas tidak didukung. Gunakan: ' . $daftarTeks . '.');
}

$finfo = finfo_open(FILEINFO_MIME_TYPE);
$mimeType = finfo_file($finfo, $file['tmp_name']);
finfo_close($finfo);

$mimeValidGambar = ['image/jpeg', 'image/png'];
$mimeValidArsip = ['application/pdf', 'image/jpeg', 'image/png'];
$mimeDiizinkan = ($folder === 'arsip') ? $mimeValidArsip : $mimeValidGambar;

if (!in_array($mimeType, $mimeDiizinkan, true)) {
    kirimRespon(400, false, 'Tipe isi berkas tidak sesuai dengan format yang diizinkan.');
}

// 5. Siapkan direktori penyimpanan uploads/<folder>
$targetDir = __DIR__ . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . $folder;
if (!is_dir($targetDir)) {
    if (!mkdir($targetDir, 0755, true)) {
        kirimRespon(500, false, 'Gagal membuat folder penyimpanan di server XAMPP.');
    }
}

// 6. Buat nama file unik yang aman
$pokdarwisIdRaw = isset($_POST['pokdarwisId']) ? $_POST['pokdarwisId'] : '';
$pokdarwisIdBersih = preg_replace('/[^a-zA-Z0-9]/', '', $pokdarwisIdRaw);
$potonganId = substr($pokdarwisIdBersih, 0, 8);
if ($potonganId === '') {
    $potonganId = 'umum';
}

$acak = bin2hex(random_bytes(4));
$namaFileBaru = $folder . '_' . $potonganId . '_' . date('Ymd_His') . '_' . $acak . '.' . $ekstensi;
$targetPath = $targetDir . DIRECTORY_SEPARATOR . $namaFileBaru;

if (!move_uploaded_file($file['tmp_name'], $targetPath)) {
    kirimRespon(500, false, 'Gagal menyimpan berkas ke folder uploads XAMPP.');
}

// 7. Hapus file lama jika dikirim (saat ganti foto / ganti berkas)
if (!empty($_POST['oldFileName'])) {
    $namaLamaAman = basename(trim($_POST['oldFileName']));
    if ($namaLamaAman !== '' && $namaLamaAman !== $namaFileBaru) {
        $pathLama = $targetDir . DIRECTORY_SEPARATOR . $namaLamaAman;
        if (is_file($pathLama)) {
            @unlink($pathLama);
        }
    }
}

// 8. Bangun URL akses file
$skema = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? 'https' : 'http';
$host = $_SERVER['HTTP_HOST'] ?? 'localhost';
$baseFolderUrl = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'])), '/');
$relativePath = 'uploads/' . $folder . '/' . $namaFileBaru;
$fileUrl = $skema . '://' . $host . $baseFolderUrl . '/' . $relativePath;

kirimRespon(200, true, 'Berkas berhasil diunggah ke server XAMPP.', [
    'fileName' => $namaFileBaru,
    'originalName' => basename($namaAsli),
    'folder' => $folder,
    'fileType' => $ekstensi,
    'relativePath' => $relativePath,
    'fileUrl' => $fileUrl,
]);
