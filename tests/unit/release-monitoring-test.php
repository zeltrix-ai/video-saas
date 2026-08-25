<?php
declare(strict_types=1);
require_once dirname(__DIR__,2) . '/web/src/ReleaseService.php';

$fixture=json_decode(file_get_contents(dirname(__DIR__).'/fixtures/f48/monitoring-cases.v1.json'),true,64,JSON_THROW_ON_ERROR);
$checks=[];
$test=function(string $name,bool $ok) use (&$checks): void { $checks[]=$ok; echo ($ok?'PASS ':'FAIL ').$name.PHP_EOL; };

$test('owner manages releases',ReleaseService::canManage('owner'));
$test('admin manages releases',ReleaseService::canManage('admin'));
$test('editor cannot manage releases',!ReleaseService::canManage('editor'));
$safe=ReleaseService::sanitizeDimensions($fixture['safe_dimensions']);
$test('safe dimensions preserved',$safe['operation']==='generation' && $safe['duration_ms']===1250);
foreach($fixture['sensitive_dimensions'] as $index=>$dimensions){
    try { ReleaseService::sanitizeDimensions($dimensions); $test("sensitive dimension {$index} rejected",false); }
    catch(DomainException $e){ $test("sensitive dimension {$index} rejected",$e->getMessage()==='sensitive_dimension'); }
}
$isolated=ReleaseService::classifyAlert($fixture['isolated_events'],$fixture['alert_rule']);
$systemic=ReleaseService::classifyAlert($fixture['systemic_events'],$fixture['alert_rule']);
$test('one bad input isolated',$isolated['classification']==='isolated' && !$isolated['triggered']);
$test('multi-input threshold systemic',$systemic['classification']==='systemic' && $systemic['triggered']);
$sameBadInput=ReleaseService::classifyAlert([['input_key'=>'same','outcome'=>'failure'],['input_key'=>'same','outcome'=>'failure'],['input_key'=>'good-a','outcome'=>'success'],['input_key'=>'good-b','outcome'=>'success']],$fixture['alert_rule']);
$test('repeated one-input failure remains isolated',$sameBadInput['classification']==='isolated' && !$sameBadInput['triggered'] && $sameBadInput['distinct_input_count']===1);
$test('retention deterministic',ReleaseService::retentionExpiry('2026-08-24 00:00:00',30)==='2026-09-23 00:00:00.000');
$test('manifest requires every slot',ReleaseService::validateManifest(array_fill_keys($fixture['required_lineage_slots'],['availability'=>'unavailable','reason'=>'not applicable to fixture'])));

$passed=count(array_filter($checks)); $total=count($checks);
echo "\n{$passed}/{$total} checks passed\n";
exit($passed===$total?0:1);
