<?php
declare(strict_types=1);

$servicePath = dirname(__DIR__, 2) . '/web/src/EditHistoryService.php';
if (!is_file($servicePath)) {
    fwrite(STDERR, "FAIL EditHistoryService does not exist\n");
    exit(1);
}
require_once $servicePath;

$fixture = json_decode(file_get_contents(dirname(__DIR__) . '/fixtures/f45/edit-history-cases.v1.json') ?: '{}', true, 32, JSON_THROW_ON_ERROR);
$checks = [];
$check = static function (bool $condition, string $name) use (&$checks): void {
    $checks[] = [$condition, $name];
    fwrite($condition ? STDOUT : STDERR, ($condition ? 'PASS ' : 'FAIL ') . $name . PHP_EOL);
};

$root = EditHistoryService::normalizeState($fixture['states']['root'], 10000);
$manual = EditHistoryService::normalizeState($fixture['states']['manual'], 10000);
$check($root['source_start_ms'] === 1000 && $root['source_end_ms'] === 5000, 'state boundaries normalize inside source');
$check(EditHistoryService::affectedProperties($root, $manual) === ['hook_text','reframe_mode','source_start_ms'], 'affected properties are deterministic and sorted');
$check(in_array('caption_cues', EditHistoryService::preservedProperties($root, $manual), true), 'unchanged caption state is preserved');
$check(EditHistoryService::normalizeLocks($fixture['locks']) === ['captions','music'], 'allowlisted locks normalize');

$rejected = false;
try { EditHistoryService::normalizeSourceKind('repair', false); } catch (InvalidArgumentException) { $rejected = true; }
$check($rejected, 'untrusted caller cannot claim repair source');
$check(EditHistoryService::normalizeSourceKind('repair', true) === 'repair', 'trusted server path can record repair source');

$invalid = false;
try { EditHistoryService::normalizeState(['source_start_ms' => 9000, 'source_end_ms' => 1000], 10000); } catch (InvalidArgumentException) { $invalid = true; }
$check($invalid, 'invalid media bounds fail closed');
$checksumA = EditHistoryService::stateChecksum($manual);
$checksumB = EditHistoryService::stateChecksum(EditHistoryService::normalizeState($fixture['states']['manual'], 10000));
$check(strlen($checksumA) === 64 && hash_equals($checksumA, $checksumB), 'state checksum is deterministic');

$failed = count(array_filter($checks, static fn(array $item): bool => !$item[0]));
printf("%d/%d edit-history unit checks passed\n", count($checks) - $failed, count($checks));
exit($failed ? 1 : 0);
