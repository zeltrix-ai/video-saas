<?php
declare(strict_types=1);
require_once dirname(__DIR__, 3) . '/src/bootstrap.php';

Http::requireMethod('POST');
$body = Http::body();
$email = mb_strtolower(Http::text($body, 'email', 254) ?? '');
$password = (string)($body['password'] ?? '');
if ($password === '' || strlen($password) > 1024) Http::json(['error' => 'validation_error', 'field' => 'password'], 422);
$statement = Database::connection()->prepare('SELECT user_id, password_hash FROM users WHERE email = ? AND deleted_at IS NULL');
$statement->execute([$email]);
$user = $statement->fetch();
if (!$user || !is_string($user['password_hash']) || !password_verify($password, $user['password_hash'])) {
    usleep(150000);
    Http::json(['error' => 'invalid_credentials', 'message' => 'Email or password is incorrect.'], 401);
}
if (password_needs_rehash($user['password_hash'], PASSWORD_DEFAULT)) {
    Database::connection()->prepare('UPDATE users SET password_hash = ? WHERE user_id = ?')->execute([password_hash($password, PASSWORD_DEFAULT), $user['user_id']]);
}
$session = Auth::createSession((int)$user['user_id']);
Http::json(['status' => 'signed_in'] + $session);
