<?php
/**
 * DegreeMate - Secure Admin Logout
 */

declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';

destroyAdminSession();
redirect('login.php?logged_out=1');

