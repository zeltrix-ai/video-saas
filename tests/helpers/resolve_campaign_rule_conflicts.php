<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/web/src/bootstrap.php';
if($argc!==12){fwrite(STDERR,"usage: project parentVersion scan user expectedVersion expectedRevision conflictId decision reason requestId output\n");exit(2);}
[$script,$project,$parent,$scan,$user,$expectedVersion,$expectedRevision,$conflictId,$decision,$reason,$requestId,$output]=$argv;
try{
    $result=CampaignRuleConflictService::resolve(Database::connection(),(int)$project,(int)$parent,(int)$scan,(int)$user,(string)$requestId,(int)$expectedVersion?:null,(int)$expectedRevision,[['conflict_id'=>(int)$conflictId,'decision'=>(string)$decision]],(string)$reason);
    file_put_contents($output,json_encode(['ok'=>true,'result'=>$result],JSON_THROW_ON_ERROR));
}catch(Throwable $exception){
    file_put_contents($output,json_encode(['ok'=>false,'error'=>$exception->getMessage()],JSON_THROW_ON_ERROR));
}
