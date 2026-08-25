<?php
declare(strict_types=1);

require_once dirname(__DIR__) . '/web/src/bootstrap.php';

$migrationDirectory = dirname(__DIR__) . '/database/migrations';
$host = getenv('CLIP_DB_HOST') ?: '127.0.0.1';
$port = getenv('CLIP_DB_PORT') ?: '3306';
$name = getenv('CLIP_DB_NAME') ?: 'clip_saas';
$user = getenv('CLIP_DB_MIGRATION_USER') ?: 'root';
$password = getenv('CLIP_DB_MIGRATION_PASSWORD') ?: '';
$pdo = new PDO("mysql:host={$host};port={$port};dbname={$name};charset=utf8mb4", $user, $password, [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$pdo->exec(
    'CREATE TABLE IF NOT EXISTS schema_migrations (
        migration_name VARCHAR(191) PRIMARY KEY,
        applied_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
    ) ENGINE=InnoDB'
);
$known = array_flip($pdo->query('SELECT migration_name FROM schema_migrations')->fetchAll(PDO::FETCH_COLUMN));
$applied = [];
foreach (glob($migrationDirectory . '/*.sql') ?: [] as $path) {
    $name = basename($path);
    if (isset($known[$name])) continue;
    $sql = preg_replace('/^\s*USE\s+[^;]+;/im', '', file_get_contents($path) ?: '');
    if (trim($sql) === '') continue;
    $pdo->beginTransaction();
    try {
        $pdo->exec($sql);
        $pdo->prepare('INSERT INTO schema_migrations (migration_name) VALUES (?)')->execute([$name]);
        // MySQL/MariaDB DDL performs an implicit commit. Only commit when the
        // driver still reports an active transaction after executing a file.
        if ($pdo->inTransaction()) $pdo->commit();
        $applied[] = $name;
    } catch (Throwable $exception) {
        if ($pdo->inTransaction()) $pdo->rollBack();
        throw $exception;
    }
}
echo json_encode(['applied' => $applied], JSON_THROW_ON_ERROR | JSON_UNESCAPED_SLASHES), PHP_EOL;
