<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/web/src/bootstrap.php';
if($argc!==8){fwrite(STDERR,"usage: project batch user expectedVersion expectedRevision requestId output\n");exit(2);}
[$script,$project,$batch,$user,$expectedVersion,$expectedRevision,$requestId,$output]=$argv;
try{
    $result=CampaignRuleConfirmationService::confirm(Database::connection(),(int)$project,(int)$batch,(int)$user,(string)$requestId,(int)$expectedVersion?:null,(int)$expectedRevision);
    file_put_contents($output,json_encode(['ok'=>true,'result'=>$result],JSON_THROW_ON_ERROR));
    exit(0);
}catch(Throwable $exception){
    file_put_contents($output,json_encode(['ok'=>false,'error'=>$exception->getMessage()],JSON_THROW_ON_ERROR));
    exit(0);
}
