<?php
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Content-Type: application/json; charset=utf-8');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

date_default_timezone_set('Asia/Jakarta');

echo json_encode([
    'status' => true,
    'message' => 'Server XAMPP Pokdarwis Manager aktif dan siap menerima file.',
    'serverTime' => date('Y-m-d H:i:s'),
]);
