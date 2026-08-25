<?php
declare(strict_types=1);

$path = dirname(__DIR__, 2) . '/web/src/ProjectSettings.php';
if (!is_file($path)) {
    fwrite(STDERR, "FAIL ProjectSettings service does not exist\n");
    exit(1);
}
require_once $path;

$checks = [];
$check = static function (bool $condition, string $message) use (&$checks): void {
    $checks[] = [$condition, $message];
    fwrite($condition ? STDOUT : STDERR, ($condition ? 'PASS ' : 'FAIL ') . $message . PHP_EOL);
};

$defaults = ['target_platform' => 'YouTube Shorts', 'objective' => 'Teach one idea', 'min_duration_ms' => 15000, 'max_duration_ms' => 45000, 'edit_intensity' => 'balanced'];
$effective = ProjectSettings::resolveValues($defaults, ['objective' => 'Drive clicks']);
$check($effective['objective']['value'] === 'Drive clicks' && $effective['objective']['source'] === 'overridden', 'video override wins for exactly one field');
$check($effective['target_platform']['value'] === 'YouTube Shorts' && $effective['target_platform']['source'] === 'inherited', 'non-overridden value remains inherited');
$reset = ProjectSettings::resolveValues(['objective' => 'Grow reach'] + $defaults, []);
$check($reset['objective']['value'] === 'Grow reach' && $reset['objective']['source'] === 'inherited', 'reset immediately resolves the current project default');
$normalized = ProjectSettings::normalize(['min_duration_ms' => 30000, 'max_duration_ms' => 60000, 'edit_intensity' => 'energetic'], false);
$check($normalized['min_duration_ms'] === 30000 && $normalized['max_duration_ms'] === 60000, 'duration defaults normalize inside bounds');
$rejected = false;
try { ProjectSettings::normalize(['min_duration_ms' => 60000, 'max_duration_ms' => 30000], false); } catch (InvalidArgumentException) { $rejected = true; }
$check($rejected, 'invalid duration order fails closed');
$snapshot = ProjectSettings::snapshot($effective, 7);
$defaults['objective'] = 'Changed later';
$check($snapshot['objective'] === 'Drive clicks' && $snapshot['project_defaults_revision'] === 7, 'generation snapshot is detached from later default mutation');

$failed = count(array_filter($checks, static fn(array $item): bool => !$item[0]));
printf("%d/%d project-settings unit checks passed\n", count($checks) - $failed, count($checks));
exit($failed ? 1 : 0);
