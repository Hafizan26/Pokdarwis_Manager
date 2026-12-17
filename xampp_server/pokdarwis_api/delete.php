<?php
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');
header('Content-Type: application/json; charset=utf-8');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

function kirimRespon(int $kodeHttp, bool $status, string $pesan): void {
    http_response_code($kodeHttp);
    echo json_encode([
        'status' => $status,
        'message' => $pesan,
    ]);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    kirimRespon(405, false, 'Metode request harus POST.');
}

// Mendukung form-data maupun JSON body
$inputJson = json_decode(file_get_contents('php://input'), true);
$folderRaw = $_POST['folder'] ?? ($inputJson['folder'] ?? '');
$fileNameRaw = $_POST['fileName'] ?? ($inputJson['fileName'] ?? '');

$daftarFolderValid = ['profil', 'pengurus', 'anggota', 'arsip', 'paket'];
$folder = strtolower(trim((string)$folderRaw));
$fileName = basename(trim((string)$fileNameRaw));

if (!in_array($folder, $daftarFolderValid, true)) {
    kirimRespon(400, false, 'Kategori folder tidak valid.');
}

if ($fileName === '' || $fileName === '.' || $fileName === '..') {
    kirimRespon(400, false, 'Nama berkas tidak valid.');
}

$targetPath = __DIR__ . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . $folder . DIRECTORY_SEPARATOR . $fileName;

if (is_file($targetPath)) {
    if (!@unlink($targetPath)) {
        kirimRespon(500, false, 'Gagal menghapus berkas dari server XAMPP.');
    }
    kirimRespon(200, true, 'Berkas berhasil dihapus dari server XAMPP.');
}

// Jika file memang sudah tidak ada, tetap kembalikan sukses agar sinkron dengan Firestore
kirimRespon(200, true, 'Berkas sudah tidak ditemukan di server.');
