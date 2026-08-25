<?php
declare(strict_types=1);

require_once __DIR__ . '/Database.php';
require_once __DIR__ . '/Http.php';
require_once __DIR__ . '/Storage.php';
require_once __DIR__ . '/MediaProbe.php';
require_once __DIR__ . '/Auth.php';
require_once __DIR__ . '/CaptionBuilder.php';
require_once __DIR__ . '/VideoContext.php';
require_once __DIR__ . '/ProjectSettings.php';
require_once __DIR__ . '/GenerationService.php';
require_once __DIR__ . '/GuidelineService.php';
require_once __DIR__ . '/JobService.php';
require_once __DIR__ . '/EditHistoryService.php';
require_once __DIR__ . '/ReleaseService.php';
require_once __DIR__ . '/EditPlanService.php';
require_once __DIR__ . '/CampaignRuleService.php';
require_once __DIR__ . '/CampaignRuleConflictService.php';
require_once __DIR__ . '/CampaignRuleConfirmationService.php';

function loadLocalEnvironment(): void
{
    $path = dirname(__DIR__, 2) . '/.env.local';
    if (!is_file($path)) {
        return;
    }
    foreach (file($path, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) ?: [] as $line) {
        $line = trim($line);
        if ($line === '' || str_starts_with($line, '#') || !str_contains($line, '=')) {
            continue;
        }
        [$key, $value] = array_map('trim', explode('=', $line, 2));
        if ($key !== '' && getenv($key) === false) {
            putenv("{$key}={$value}");
            $_ENV[$key] = $value;
        }
    }
}

loadLocalEnvironment();

set_exception_handler(static function (Throwable $exception): void {
    error_log($exception->__toString());
    Http::json(['error' => 'internal_error', 'message' => 'The request could not be completed.'], 500);
});

header('X-Content-Type-Options: nosniff');
header('Referrer-Policy: strict-origin-when-cross-origin');
header('Permissions-Policy: camera=(), microphone=(), geolocation=()');

function currentUserId(): int
{
    return Auth::requireUserId();
}
