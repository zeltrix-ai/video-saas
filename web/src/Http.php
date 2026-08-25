<?php
declare(strict_types=1);

final class Http
{
    public static function json(array $payload, int $status = 200): never
    {
        http_response_code($status);
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode($payload, JSON_THROW_ON_ERROR | JSON_UNESCAPED_SLASHES);
        exit;
    }

    public static function requireMethod(string $method): void
    {
        if (strtoupper($_SERVER['REQUEST_METHOD'] ?? '') !== strtoupper($method)) {
            header("Allow: {$method}");
            self::json(['error' => 'method_not_allowed'], 405);
        }
    }

    public static function body(): array
    {
        $contentType = $_SERVER['CONTENT_TYPE'] ?? '';
        if (!str_contains(strtolower($contentType), 'application/json')) {
            self::json(['error' => 'unsupported_media_type', 'message' => 'Use application/json.'], 415);
        }

        $raw = file_get_contents('php://input');
        try {
            $value = json_decode($raw ?: '{}', true, 64, JSON_THROW_ON_ERROR);
        } catch (JsonException) {
            self::json(['error' => 'invalid_json'], 400);
        }
        if (!is_array($value)) {
            self::json(['error' => 'invalid_body'], 400);
        }
        return $value;
    }

    public static function text(array $body, string $key, int $maxLength, bool $required = true): ?string
    {
        $value = isset($body[$key]) ? trim((string)$body[$key]) : '';
        if ($required && $value === '') {
            self::json(['error' => 'validation_error', 'field' => $key], 422);
        }
        if (mb_strlen($value) > $maxLength) {
            self::json(['error' => 'validation_error', 'field' => $key, 'message' => "Maximum {$maxLength} characters."], 422);
        }
        return $value === '' ? null : $value;
    }
}
