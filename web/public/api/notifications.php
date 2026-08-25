<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';
$pdo=Database::connection();$method=strtoupper($_SERVER['REQUEST_METHOD']??'GET');
if($method==='GET'){$query=$pdo->prepare('SELECT notification_id,project_id,notification_kind,title,body,read_at,created_at FROM notifications WHERE user_id=? ORDER BY created_at DESC LIMIT 100');$query->execute([currentUserId()]);$items=$query->fetchAll();Http::json(['unread_count'=>count(array_filter($items,static fn($item)=>$item['read_at']===null)),'notifications'=>$items]);}
if($method==='PATCH'){Auth::requireCsrf();$body=Http::body();$id=filter_var($body['notification_id']??null,FILTER_VALIDATE_INT);if($id){$pdo->prepare('UPDATE notifications SET read_at=COALESCE(read_at,UTC_TIMESTAMP(3)) WHERE notification_id=? AND user_id=?')->execute([$id,currentUserId()]);}else{$pdo->prepare('UPDATE notifications SET read_at=UTC_TIMESTAMP(3) WHERE user_id=? AND read_at IS NULL')->execute([currentUserId()]);}Http::json(['status'=>'read']);}
header('Allow: GET, PATCH');Http::json(['error'=>'method_not_allowed'],405);
