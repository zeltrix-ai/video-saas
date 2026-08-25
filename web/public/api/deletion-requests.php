<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';
Http::requireMethod('POST');$userId=currentUserId();Auth::requireCsrf();$body=Http::body();$scope=$body['scope']??'account';$confirmation=(string)($body['confirmation']??'');if(!in_array($scope,['feedback','training','personalization','account'],true)||$confirmation!=='DELETE')Http::json(['error'=>'verification_required','message'=>'Type DELETE to create a deletion request.'],422);
$pdo=Database::connection();$existing=$pdo->prepare("SELECT deletion_request_id,status FROM deletion_requests WHERE user_id=? AND request_scope=? AND status IN ('requested','verified','processing') ORDER BY requested_at DESC LIMIT 1");$existing->execute([$userId,$scope]);if($row=$existing->fetch())Http::json(['deletion_request_id'=>(int)$row['deletion_request_id'],'status'=>$row['status']],200);
$pdo->prepare("INSERT INTO deletion_requests(user_id,request_scope,status,outcome_notes) VALUES(?,?,'verified','Verified in-session request; background erasure and retention audit pending.')")->execute([$userId,$scope]);Http::json(['deletion_request_id'=>(int)$pdo->lastInsertId(),'status'=>'verified'],201);
