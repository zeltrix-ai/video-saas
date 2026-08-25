<?php
declare(strict_types=1);
require_once dirname(__DIR__, 3) . '/src/bootstrap.php';

Http::requireMethod('POST');
Auth::requireUserId();
Auth::requireCsrf();
Auth::destroySession();
Http::json(['status' => 'signed_out']);
