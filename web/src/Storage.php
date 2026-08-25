<?php
declare(strict_types=1);

final class Storage
{
    public static function root(): string
    {
        $configured = getenv('CLIP_DATA_ROOT') ?: dirname(__DIR__, 2) . DIRECTORY_SEPARATOR . 'data';
        return rtrim(str_replace(['/', '\\'], DIRECTORY_SEPARATOR, $configured), DIRECTORY_SEPARATOR);
    }

    public static function ensureDirectory(string $relative): string
    {
        $path = self::path($relative);
        if (!is_dir($path) && !mkdir($path, 0770, true) && !is_dir($path)) {
            throw new RuntimeException('Unable to create storage directory.');
        }
        return $path;
    }

    public static function path(string $storageKey): string
    {
        $normalized = str_replace('\\', '/', trim($storageKey, '/\\'));
        if ($normalized === '' || str_contains($normalized, '..') || str_contains($normalized, "\0")) {
            throw new InvalidArgumentException('Invalid storage key.');
        }
        return self::root() . DIRECTORY_SEPARATOR . str_replace('/', DIRECTORY_SEPARATOR, $normalized);
    }
}
