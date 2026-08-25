<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

Http::requireMethod('GET');
try {
    Database::connection()->query('SELECT 1');
    Http::json(['status' => 'ok', 'database' => 'connected']);
} catch (PDOException $exception) {
    error_log('takeclipps database health check failed: ' . $exception->getMessage());
    Http::json(['status' => 'degraded', 'database' => 'unavailable'], 503);
}
