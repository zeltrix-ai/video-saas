<?php
declare(strict_types=1);

final class Auth
{
    private const COOKIE_NAME = 'takeclipps_session';
    private const SESSION_SECONDS = 2592000;

    public static function userId(): ?int
    {
        $rawToken = $_COOKIE[self::COOKIE_NAME] ?? '';
        if (!is_string($rawToken) || !preg_match('/^[a-f0-9]{64}$/', $rawToken)) {
            return null;
        }
        $sessionId = hash('sha256', $rawToken);
        $pdo = Database::connection();
        $statement = $pdo->prepare(
            'SELECT s.user_id FROM user_sessions s INNER JOIN users u ON u.user_id = s.user_id
             WHERE s.session_id = ? AND s.expires_at > UTC_TIMESTAMP(3) AND u.deleted_at IS NULL'
        );
        $statement->execute([$sessionId]);
        $userId = $statement->fetchColumn();
        if (!$userId) {
            self::clearCookie();
            return null;
        }
        $pdo->prepare('UPDATE user_sessions SET last_seen_at = UTC_TIMESTAMP(3) WHERE session_id = ?')->execute([$sessionId]);
        return (int)$userId;
    }

    public static function requireUserId(): int
    {
        $userId = self::userId();
        if ($userId === null) {
            Http::json(['error' => 'unauthorized', 'message' => 'Sign in to continue.'], 401);
        }
        return $userId;
    }

    public static function createSession(int $userId): array
    {
        $rawToken = bin2hex(random_bytes(32));
        $sessionId = hash('sha256', $rawToken);
        Database::connection()->prepare(
            'INSERT INTO user_sessions (session_id, user_id, expires_at) VALUES (?, ?, DATE_ADD(UTC_TIMESTAMP(3), INTERVAL 30 DAY))'
        )->execute([$sessionId, $userId]);
        setcookie(self::COOKIE_NAME, $rawToken, self::cookieOptions(time() + self::SESSION_SECONDS));
        $_COOKIE[self::COOKIE_NAME] = $rawToken;
        return ['csrf_token' => self::csrfToken($rawToken), 'expires_in' => self::SESSION_SECONDS];
    }

    public static function destroySession(): void
    {
        $rawToken = $_COOKIE[self::COOKIE_NAME] ?? '';
        if (is_string($rawToken) && preg_match('/^[a-f0-9]{64}$/', $rawToken)) {
            Database::connection()->prepare('DELETE FROM user_sessions WHERE session_id = ?')->execute([hash('sha256', $rawToken)]);
        }
        self::clearCookie();
    }

    public static function requireCsrf(): void
    {
        $rawToken = $_COOKIE[self::COOKIE_NAME] ?? '';
        $provided = $_SERVER['HTTP_X_CSRF_TOKEN'] ?? '';
        if (!is_string($rawToken) || !is_string($provided) || $provided === '' || !hash_equals(self::csrfToken($rawToken), $provided)) {
            Http::json(['error' => 'csrf_failed', 'message' => 'Refresh the page and try again.'], 403);
        }
    }

    public static function csrfForCurrentSession(): string
    {
        $rawToken = $_COOKIE[self::COOKIE_NAME] ?? '';
        if (!is_string($rawToken) || !preg_match('/^[a-f0-9]{64}$/', $rawToken)) {
            Http::json(['error' => 'unauthorized'], 401);
        }
        return self::csrfToken($rawToken);
    }

    public static function localModeEnabled(): bool
    {
        return filter_var(getenv('CLIP_LOCAL_MODE') ?: 'false', FILTER_VALIDATE_BOOLEAN);
    }

    private static function csrfToken(string $rawToken): string
    {
        return hash_hmac('sha256', 'takeclipps-csrf-v1', $rawToken);
    }

    private static function clearCookie(): void
    {
        setcookie(self::COOKIE_NAME, '', self::cookieOptions(time() - 3600));
        unset($_COOKIE[self::COOKIE_NAME]);
    }

    private static function cookieOptions(int $expires): array
    {
        $script = (string)($_SERVER['SCRIPT_NAME'] ?? '/');
        $marker = strpos($script, '/api/');
        $path = $marker === false ? '/' : substr($script, 0, $marker + 1);
        return [
            'expires' => $expires,
            'path' => $path ?: '/',
            'secure' => (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off'),
            'httponly' => true,
            'samesite' => 'Lax',
        ];
    }
}
