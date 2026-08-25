<?php
declare(strict_types=1);

require_once dirname(__DIR__, 2) . '/web/src/bootstrap.php';

$fixture = json_decode(
    file_get_contents(dirname(__DIR__) . '/fixtures/f36/edit-plan-cases.v1.json') ?: '{}',
    true,
    64,
    JSON_THROW_ON_ERROR
);
$checks = [];
$check = static function (bool $pass, string $name) use (&$checks): void {
    $checks[] = [$pass, $name];
    fwrite($pass ? STDOUT : STDERR, ($pass ? 'PASS ' : 'FAIL ') . $name . PHP_EOL);
};
$context = [
    'schema_version' => 'context-envelope.v1',
    'request_id' => 'fixture-plan-0001',
    'user_id' => 7,
    'workspace_id' => 11,
    'project_id' => 21,
    'video_id' => 31,
    'media_asset_id' => 51,
    'clip_candidate_id' => 71,
    'edit_version_id' => (int) $fixture['current_edit_version_id'],
    'guideline_version_id' => null,
    'generation_run_id' => 81,
    'processing_job_id' => 91,
    'release_snapshot_id' => 101,
    'project_defaults_revision' => 1,
    'policy_version_id' => 1,
];

$validated = EditPlanService::validateProposal(
    $fixture['valid_proposal'],
    $context,
    $fixture['current_state'],
    (int) $fixture['source_duration_ms'],
    (int) $fixture['current_edit_version_id'],
    []
);
$check($validated['schema_version'] === 'edit-plan.v1' && strlen($validated['plan_checksum']) === 64, 'valid proposal becomes a versioned trusted plan');
$check($validated['context'] === $context, 'trusted server context is preserved exactly');
$check($validated['preview']['affected_properties'] === ['caption_placement', 'hook_text'], 'preview lists deterministic affected properties');
$check($validated['preview']['preserved_properties'] === ['boundaries', 'music', 'reframe'], 'preview lists preserved property groups');
$compiled = EditPlanService::compileState($fixture['current_state'], $validated['actions']);
$check($compiled['hook_text'] === 'Three changes that protect your profit' && $compiled['caption_placement'] === 'top', 'compiler applies only allowlisted state changes');
$check($compiled['source_start_ms'] === $fixture['current_state']['source_start_ms'] && $compiled['music_mix_percent'] === $fixture['current_state']['music_mix_percent'], 'compiler preserves undeclared properties');

$reject = static function (callable $callback, string $expected) use ($check): void {
    $code = '';
    try {
        $callback();
    } catch (EditPlanConflict|InvalidArgumentException $exception) {
        $code = $exception instanceof EditPlanConflict ? $exception->errorCode : $exception->getMessage();
    }
    $check($code === $expected, "rejects {$expected}");
};

$unknown = $fixture['valid_proposal'];
$unknown['actions'][0]['action_type'] = 'run_shell';
$reject(fn () => EditPlanService::validateProposal($unknown, $context, $fixture['current_state'], 60000, 41), 'unknown_action');
$identity = $fixture['valid_proposal'];
$identity['workspace_id'] = 999;
$reject(fn () => EditPlanService::validateProposal($identity, $context, $fixture['current_state'], 60000, 41), 'model_supplied_trusted_identity');
$executable = $fixture['valid_proposal'];
$executable['actions'][0]['parameters']['command'] = 'ffmpeg -i source.mp4';
$reject(fn () => EditPlanService::validateProposal($executable, $context, $fixture['current_state'], 60000, 41), 'executable_parameter');
$bounds = $fixture['valid_proposal'];
$bounds['actions'] = [[
    'action_type' => 'set_boundaries', 'scope' => 'interval',
    'parameters' => ['start_ms' => -1, 'end_ms' => 70000],
    'reason' => 'Invalid fixture',
    'evidence' => [['kind' => 'transcript', 'start_ms' => 1000, 'end_ms' => 2000, 'reference' => 'segment:1']],
]];
$reject(fn () => EditPlanService::validateProposal($bounds, $context, $fixture['current_state'], 60000, 41), 'invalid_timestamp');
$reject(fn () => EditPlanService::validateProposal($fixture['valid_proposal'], $context, $fixture['current_state'], 60000, 40), 'stale_edit_version');
$reject(fn () => EditPlanService::validateProposal($fixture['valid_proposal'], $context, $fixture['current_state'], 60000, 41, ['captions']), 'lock_conflict');

$failed = count(array_filter($checks, static fn (array $row): bool => !$row[0]));
printf("%d/%d edit-plan unit checks passed\n", count($checks) - $failed, count($checks));
exit($failed ? 1 : 0);
