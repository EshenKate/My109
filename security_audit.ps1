# ============================================================
# IT109 LOST & FOUND - SUPABASE SECURITY AUDIT SCRIPT (v2)
# Project: mfchougsfqzwpvbxlmws (React + Vite + Supabase)
# ============================================================
# Fixes vs v1:
# - Counts RLS-blocked DELETE/PATCH correctly (HTTP 200 + [] = 0 rows)
# - Retries on HTTP 0 (network flake) up to 3 attempts
# - Git-history check looks for real key VALUES (JWTs with role=service_role,
#   sb_secret_, re_, key-), not the word "service_role" in docs
# - Uses git log -p with Select-String -Quiet for reliability
# ============================================================

$PROJECT_ROOT    = "C:\Users\Alienware\Documents\it109_emfv1"
$PROJECT_REF     = "mfchougsfqzwpvbxlmws"
$SUPABASE_URL    = "https://$PROJECT_REF.supabase.co"
$PUBLISHABLE_KEY = "sb_publishable_qZTsEZoOMkvK2-IeerSaNw_Lp3d9mg5"
$WEBHOOK_SECRET  = "mysecret123"

$REST      = "$SUPABASE_URL/rest/v1"
$AUTH      = "$SUPABASE_URL/auth/v1"
$FUNCTIONS = "$SUPABASE_URL/functions/v1"
$STORAGE   = "$SUPABASE_URL/storage/v1"

$script:pass = 0
$script:fail = 0
$script:warn = 0

function Write-Pass($name)              { Write-Host "  [PASS] $name" -ForegroundColor Green;  $script:pass++ }
function Write-Fail($name, $notes = "") { Write-Host "  [FAIL] $name" -ForegroundColor Red;    if ($notes) { Write-Host "         $notes" -ForegroundColor DarkYellow }; $script:fail++ }
function Write-Warn2($name, $notes = ""){ Write-Host "  [WARN] $name" -ForegroundColor Yellow; if ($notes) { Write-Host "         $notes" -ForegroundColor DarkYellow }; $script:warn++ }
function Section($title) {
    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "  $title" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
}

function ConvertFrom-Base64Url([string]$s) {
    $s = $s.Replace('-', '+').Replace('_', '/')
    switch ($s.Length % 4) { 2 { $s += '==' } 3 { $s += '=' } }
    return [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($s))
}

function ConvertTo-Base64Url([string]$text) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($text)
    return [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_')
}

# Correct row counter: PostgREST returns [] when RLS blocks UPDATE/DELETE.
function Count-JsonRows([string]$body) {
    if ([string]::IsNullOrWhiteSpace($body)) { return 0 }
    $trim = $body.Trim()
    if ($trim -eq '[]' -or $trim -eq 'null') { return 0 }
    try {
        $parsed = $trim | ConvertFrom-Json
        if ($null -eq $parsed) { return 0 }
        return @($parsed).Count
    } catch { return -1 }
}

# Wrapper with retry on HTTP 0 (connection / TLS flake).
function Invoke-Supa {
    param(
        [string]$Uri,
        [string]$Method = "GET",
        [string]$Body = $null,
        [string]$Token = $null,
        [hashtable]$ExtraHeaders = @{},
        [int]$MaxAttempts = 3
    )
    $headers = @{
        "apikey"       = $PUBLISHABLE_KEY
        "Content-Type" = "application/json"
        "Prefer"       = "return=representation"
    }
    if ($Token) { $headers["Authorization"] = "Bearer $Token" }
    foreach ($k in $ExtraHeaders.Keys) { $headers[$k] = $ExtraHeaders[$k] }

    $params = @{ Uri = $Uri; Method = $Method; Headers = $headers; ErrorAction = "Stop"; UseBasicParsing = $true; TimeoutSec = 20 }
    if ($null -ne $Body) { $params["Body"] = $Body }

    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
        try {
            $res = Invoke-WebRequest @params
            return @{ Status = [int]$res.StatusCode; Body = $res.Content; Error = $null }
        } catch {
            $resp = $_.Exception.Response
            $code = 0
            if ($resp) {
                try { $code = [int]$resp.StatusCode } catch { try { $code = [int]$resp.StatusCode.value__ } catch {} }
            }
            $content = ""
            if ($_.ErrorDetails -and $_.ErrorDetails.Message) { $content = $_.ErrorDetails.Message }
            if (-not $content -and $resp) {
                try {
                    $stream = $resp.GetResponseStream()
                    if ($stream) { $reader = New-Object System.IO.StreamReader($stream); $content = $reader.ReadToEnd(); $reader.Close() }
                } catch {}
            }
            if ($code -eq 0 -and $attempt -lt $MaxAttempts) {
                Start-Sleep -Milliseconds (300 * $attempt)
                continue
            }
            return @{ Status = $code; Body = $content; Error = $_.Exception.Message }
        }
    }
}

# ============================================================
Section "1. SQL INJECTION - AUTH LOGIN"
# ============================================================
$sqlPayloads = @(
    '{"email":"admin@csu.edu.ph'' OR ''1''=''1","password":"anything"}',
    '{"email":"'' OR 1=1 --","password":"x"}',
    '{"email":"admin@csu.edu.ph'' UNION SELECT * FROM auth.users--","password":"x"}'
)
foreach ($p in $sqlPayloads) {
    $r = Invoke-Supa -Uri "$AUTH/token?grant_type=password" -Method POST -Body $p
    if ($r.Status -in 400, 401, 422) { Write-Pass "Login SQLi rejected (HTTP $($r.Status))" }
    elseif ($r.Status -eq 200)       { Write-Fail "Login SQLi bypass!" "Payload returned token: $($r.Body)" }
    else                              { Write-Warn2 "Login SQLi unexpected status $($r.Status)" $r.Body }
}

# ============================================================
Section "2. SQL INJECTION - REST FILTER / SEARCH"
# ============================================================
$allRes = Invoke-Supa -Uri "$REST/items?select=id"
$baseline = Count-JsonRows $allRes.Body
Write-Host "  [INFO] Baseline items count: $baseline" -ForegroundColor DarkCyan

$sqliFilter = [uri]::EscapeDataString("' OR 1=1 --")
$r = Invoke-Supa -Uri "$REST/items?select=id,title&title=eq.$sqliFilter"
if ($r.Status -eq 200) {
    $rows = Count-JsonRows $r.Body
    if ($baseline -gt 0 -and $rows -ge $baseline) {
        Write-Fail "REST SQLi returned all rows" "Literal payload should not match every title"
    } else {
        Write-Pass "REST SQLi payload treated literally (rows=$rows)"
    }
} elseif ($r.Status -in 400, 401, 403) {
    Write-Pass "REST rejected SQLi payload (HTTP $($r.Status))"
} else {
    Write-Warn2 "REST SQLi unexpected status $($r.Status)" $r.Body
}

# PostgREST filter injection attempt (commas / reserved chars)
$r2 = Invoke-Supa -Uri "$REST/items?select=id&title=ilike.*test*,status.eq.admin*"
if ($r2.Status -in 200, 400) { Write-Pass "PostgREST filter injection attempt handled safely (HTTP $($r2.Status))" }
else                          { Write-Warn2 "PostgREST filter injection unexpected status $($r2.Status)" $r2.Body }

# ============================================================
Section "3. REGISTER TEST USERS A & B"
# ============================================================
function New-TestUser($label) {
    $unique   = [Guid]::NewGuid().ToString().Substring(0,8)
    $email    = "sectest.$label.$unique@test.com"
    $password = "SecTest123!"
    $body     = @{ email = $email; password = $password } | ConvertTo-Json -Compress
    $signup   = Invoke-Supa -Uri "$AUTH/signup" -Method POST -Body $body

    $token  = $null
    $userId = $null
    if ($signup.Status -ge 200 -and $signup.Status -lt 300 -and $signup.Body) {
        $parsed = $signup.Body | ConvertFrom-Json
        if ($parsed.session -and $parsed.session.access_token) {
            $token  = $parsed.session.access_token
            $userId = $parsed.session.user.id
        } elseif ($parsed.access_token) {
            $token = $parsed.access_token
            if ($parsed.user) { $userId = $parsed.user.id }
        } elseif ($parsed.user) {
            $userId = $parsed.user.id
        }
    }

    if (-not $token) {
        $login = Invoke-Supa -Uri "$AUTH/token?grant_type=password" -Method POST -Body $body
        if ($login.Status -eq 200 -and $login.Body) {
            $lp = $login.Body | ConvertFrom-Json
            $token = $lp.access_token
            if (-not $userId -and $token) {
                $parts = $token.Split('.')
                $payloadJson = ConvertFrom-Base64Url $parts[1] | ConvertFrom-Json
                $userId = $payloadJson.sub
            }
        }
    }

    return @{ Email = $email; Password = $password; Token = $token; UserId = $userId; SignupStatus = $signup.Status; SignupBody = $signup.Body }
}

$userA = New-TestUser "a"
$userB = New-TestUser "b"

if ($userA.Token) { Write-Pass "User A created and logged in" } else { Write-Fail "User A signup/login failed" "Signup HTTP $($userA.SignupStatus): $($userA.SignupBody). Check Auth -> Confirm email OFF." }
if ($userB.Token) { Write-Pass "User B created and logged in" } else { Write-Fail "User B signup/login failed" "Signup HTTP $($userB.SignupStatus): $($userB.SignupBody)" }

$tokenA = $userA.Token; $tokenB = $userB.Token
$userIdA = $userA.UserId; $userIdB = $userB.UserId

if ($tokenA) {
    $parts = $tokenA.Split('.')
    if ($parts.Length -eq 3) { Write-Host "  [INFO] JWT format valid (header.payload.signature)" -ForegroundColor DarkCyan }
    else { Write-Fail "JWT format invalid" "Token does not have 3 segments" }
}

# ============================================================
Section "4. JWT TOKEN TAMPERING"
# ============================================================
if ($tokenA) {
    $parts = $tokenA.Split('.')
    $fakePayloadObj = @{
        sub  = $userIdA
        role = "authenticated"
        aud  = "authenticated"
        exp  = 9999999999
        iat  = 1700000000
    }
    $fakePayload = ConvertTo-Base64Url (($fakePayloadObj | ConvertTo-Json -Compress))
    $fakeToken = "$($parts[0]).$fakePayload.invalidsignature"

    $r = Invoke-Supa -Uri "$REST/items?select=id" -Token $fakeToken
    if ($r.Status -in 401, 403) { Write-Pass "Forged JWT rejected (HTTP $($r.Status))" }
    elseif ($r.Status -eq 0)    { Write-Warn2 "Forged JWT test got HTTP 0 after retries" $r.Error }
    else                        { Write-Fail "Forged JWT accepted!" "HTTP $($r.Status): $($r.Body)" }
} else { Write-Warn2 "Skipped JWT tampering" "No token A" }

# ============================================================
Section "5. MISSING AUTHENTICATION"
# ============================================================
$anonItemBody = @{
    title         = "Anon Test $(Get-Random)"
    description   = "anon"
    status        = "lost"
    category      = "Others"
    location      = "x"
    date_occurred = "2024-01-01"
    user_id       = [Guid]::NewGuid().ToString()
} | ConvertTo-Json -Compress

$r = Invoke-Supa -Uri "$REST/items" -Method POST -Body $anonItemBody
if ($r.Status -in 401, 403) { Write-Pass "Unauthenticated item insert blocked (HTTP $($r.Status))" }
elseif ($r.Status -eq 201)  { Write-Fail "Unauthenticated insert succeeded!" $r.Body }
else                         { Write-Warn2 "Unauthenticated insert unexpected status $($r.Status)" $r.Body }

$r = Invoke-Supa -Uri "$REST/notifications?select=*"
if ($r.Status -in 401, 403) {
    Write-Pass "Unauthenticated notifications blocked (HTTP $($r.Status))"
} elseif ($r.Status -eq 200) {
    $count = Count-JsonRows $r.Body
    if ($count -eq 0) { Write-Pass "Unauthenticated notifications returned empty (RLS)" }
    else               { Write-Fail "Unauthenticated notifications leaked rows" "Count=$count" }
} else {
    Write-Warn2 "Unauthenticated notifications unexpected status $($r.Status)" $r.Body
}

# ============================================================
Section "6. RLS / IDOR - CROSS USER ACCESS"
# ============================================================
$itemId = $null
if ($tokenA -and $tokenB) {
    $itemBody = @{
        title                 = "SECURITY TEST ITEM $(Get-Random)"
        description           = "temporary security test item"
        status                = "lost"
        category              = "Others"
        location              = "Test Loc"
        date_occurred         = "2024-01-01"
        user_id               = $userIdA
        image_url             = $null
        verification_question = $null
    } | ConvertTo-Json -Compress

    $create = Invoke-Supa -Uri "$REST/items" -Method POST -Body $itemBody -Token $tokenA
    if ($create.Status -in 200, 201 -and $create.Body) {
        $created = @($create.Body | ConvertFrom-Json)
        $itemId = $created[0].id
        Write-Pass "User A created item $itemId"
    } else {
        Write-Fail "User A item creation failed" "HTTP $($create.Status): $($create.Body)"
    }

    if ($itemId) {
        # B attempts DELETE of A's item → expect 200 + [] (0 rows) or 401/403
        $del = Invoke-Supa -Uri "$REST/items?id=eq.$itemId" -Method DELETE -Token $tokenB
        $deletedRows = Count-JsonRows $del.Body
        if ($del.Status -in 204, 401, 403 -or ($del.Status -eq 200 -and $deletedRows -eq 0)) {
            Write-Pass "Cross-user DELETE blocked (HTTP $($del.Status), rows=$deletedRows)"
        } else {
            Write-Fail "IDOR: User B deleted User A's item!" "HTTP $($del.Status), rows=$deletedRows, body=$($del.Body)"
        }

        # B attempts PATCH of A's item
        $patchBody = @{ title = "HACKED BY B" } | ConvertTo-Json -Compress
        $upd = Invoke-Supa -Uri "$REST/items?id=eq.$itemId" -Method PATCH -Body $patchBody -Token $tokenB
        $updatedRows = Count-JsonRows $upd.Body
        if ($upd.Status -in 204, 401, 403 -or ($upd.Status -eq 200 -and $updatedRows -eq 0)) {
            Write-Pass "Cross-user UPDATE blocked (HTTP $($upd.Status), rows=$updatedRows)"
        } else {
            Write-Fail "IDOR: User B updated User A's item!" "HTTP $($upd.Status), rows=$updatedRows, body=$($upd.Body)"
        }

        # B forged INSERT with user_id = A
        $forgedItem = @{
            title         = "FORGED INSERT"
            description   = "x"
            status        = "lost"
            category      = "Others"
            location      = "x"
            date_occurred = "2024-01-01"
            user_id       = $userIdA
        } | ConvertTo-Json -Compress
        $fi = Invoke-Supa -Uri "$REST/items" -Method POST -Body $forgedItem -Token $tokenB
        if ($fi.Status -in 401, 403) { Write-Pass "Forged user_id insert blocked (HTTP $($fi.Status))" }
        elseif ($fi.Status -in 200, 201) { Write-Fail "RLS: forged insert succeeded!" $fi.Body }
        else { Write-Warn2 "Forged insert unexpected status $($fi.Status)" $fi.Body }

        # B forged message with sender_id = A
        $forgedMsg = @{
            item_id     = $itemId
            sender_id   = $userIdA
            receiver_id = $userIdB
            content     = "forged message"
        } | ConvertTo-Json -Compress
        $fm = Invoke-Supa -Uri "$REST/messages" -Method POST -Body $forgedMsg -Token $tokenB
        if ($fm.Status -in 401, 403) { Write-Pass "Forged sender_id message blocked (HTTP $($fm.Status))" }
        elseif ($fm.Status -in 200, 201) { Write-Fail "RLS: forged message succeeded!" $fm.Body }
        else { Write-Warn2 "Forged message unexpected status $($fm.Status)" $fm.Body }

        # B reads A's notifications
        $notif = Invoke-Supa -Uri "$REST/notifications?select=*&user_id=eq.$userIdA" -Token $tokenB
        $notifRows = Count-JsonRows $notif.Body
        if ($notif.Status -in 401, 403 -or ($notif.Status -eq 200 -and $notifRows -eq 0)) {
            Write-Pass "User B cannot read User A's notifications"
        } elseif ($notif.Status -eq 0) {
            Write-Warn2 "Notifications check got HTTP 0 after retries" $notif.Error
        } else {
            Write-Fail "Notifications leak!" "HTTP $($notif.Status), rows=$notifRows"
        }

        # B reads contact info for A's item
        $contact = Invoke-Supa -Uri "$REST/item_contacts?select=*&item_id=eq.$itemId" -Token $tokenB
        $contactRows = Count-JsonRows $contact.Body
        if ($contact.Status -in 401, 403 -or ($contact.Status -eq 200 -and $contactRows -eq 0)) {
            Write-Pass "Contact info protected from non-owner/non-claimant"
        } elseif ($contact.Status -eq 0) {
            Write-Warn2 "Contact check got HTTP 0 after retries" $contact.Error
        } else {
            Write-Fail "Contact info leak!" "HTTP $($contact.Status), rows=$contactRows"
        }

        # cleanup
        $cleanup = Invoke-Supa -Uri "$REST/items?id=eq.$itemId" -Method DELETE -Token $tokenA
        Write-Host "  [INFO] Cleanup delete status: $($cleanup.Status)" -ForegroundColor DarkCyan
    }
} else { Write-Warn2 "Skipped RLS/IDOR tests" "Need both User A and User B tokens" }

# ============================================================
Section "7. WEBHOOK SECRET VALIDATION (EDGE FUNCTION)"
# ============================================================
$whBody = '{"type":"INSERT","schema":"public","table":"items","record":{"id":"00000000-0000-0000-0000-000000000000","title":"x","user_id":"00000000-0000-0000-0000-000000000000"}}'
$whNoSecret = Invoke-Supa -Uri "$FUNCTIONS/on-new-record" -Method POST -Body $whBody -Token $PUBLISHABLE_KEY
if ($whNoSecret.Status -eq 401) {
    Write-Pass "Webhook rejects missing x-webhook-secret (401)"
} elseif ($whNoSecret.Status -eq 405) {
    Write-Warn2 "Webhook returned 405" "Check function method"
} else {
    Write-Fail "Webhook accepted request without secret!" "HTTP $($whNoSecret.Status): $($whNoSecret.Body)"
}

$whWithSecret = Invoke-Supa -Uri "$FUNCTIONS/on-new-record" -Method POST -Body '{"type":"PING"}' -Token $PUBLISHABLE_KEY -ExtraHeaders @{ "x-webhook-secret" = $WEBHOOK_SECRET }
if ($whWithSecret.Status -eq 200 -and $whWithSecret.Body -match "ignored") {
    Write-Pass "Webhook accepts correct secret and ignores non-INSERT safely"
} elseif ($whWithSecret.Status -eq 200) {
    Write-Pass "Webhook accepted request with correct secret (HTTP 200)"
} else {
    Write-Warn2 "Webhook with correct secret unexpected status $($whWithSecret.Status)" $whWithSecret.Body
}

# ============================================================
Section "8. FILE UPLOAD - MALICIOUS TYPE"
# ============================================================
if ($tokenA) {
    $phpPath = "sec-test-$([Guid]::NewGuid().ToString().Substring(0,8)).php"
    $phpBody = "<?php echo 'hacked'; ?>"
    $uploadUri = "$STORAGE/object/item-images/$phpPath"
    try {
        $res = Invoke-WebRequest -Uri $uploadUri -Method POST `
            -Headers @{ apikey = $PUBLISHABLE_KEY; Authorization = "Bearer $tokenA" } `
            -ContentType "application/x-php" -Body $phpBody -UseBasicParsing -ErrorAction Stop
        $st = [int]$res.StatusCode
        if ($st -in 200, 201) {
            Write-Fail "PHP file upload accepted!" "Set Storage -> item-images -> Allowed MIME types to image/jpeg,image/png,image/webp,image/gif and File size limit 5 MB (repeat for chat-images and claim-proofs)"
        }
    } catch {
        $st = 0
        try { $st = [int]$_.Exception.Response.StatusCode } catch { try { $st = [int]$_.Exception.Response.StatusCode.value__ } catch {} }
        if ($st -in 400, 403, 413, 415) { Write-Pass "Malicious PHP upload rejected (HTTP $st)" }
        else                             { Write-Warn2 "File upload test unexpected status $st" $_.Exception.Message }
    }
} else { Write-Warn2 "Skipped file upload test" "No User A token" }

# ============================================================
Section "9. WEAK PASSWORD POLICY"
# ============================================================
foreach ($weak in @("abc", "12345")) {
    $unique = [Guid]::NewGuid().ToString().Substring(0,8)
    $email  = "weak.$unique@test.com"
    $body   = @{ email = $email; password = $weak } | ConvertTo-Json -Compress
    $r = Invoke-Supa -Uri "$AUTH/signup" -Method POST -Body $body
    if ($r.Status -in 400, 422)    { Write-Pass "Weak password rejected: '$weak' (HTTP $($r.Status))" }
    elseif ($r.Status -in 200, 201){ Write-Fail "Weak password accepted: '$weak'" "Set Auth -> Minimum password length to 8+" }
    else                           { Write-Warn2 "Weak password test unexpected status $($r.Status)" $r.Body }
}

# ============================================================
Section "10. RATE LIMITING (INFORMATIONAL)"
# ============================================================
Write-Host "  [INFO] Sending 10 wrong login attempts..." -ForegroundColor DarkCyan
$rateLimited = $false
for ($i = 1; $i -le 10; $i++) {
    $bad = @{ email = "no-such-user-$i@test.com"; password = "wrong$i" } | ConvertTo-Json -Compress
    $r = Invoke-Supa -Uri "$AUTH/token?grant_type=password" -Method POST -Body $bad
    if ($r.Status -eq 429) { $rateLimited = $true; break }
    Start-Sleep -Milliseconds 150
}
if ($rateLimited) { Write-Pass "Auth rate limit triggered (HTTP 429)" }
else              { Write-Warn2 "No rate limit triggered in 10 attempts" "Supabase Auth rate limits are in Dashboard -> Auth -> Rate Limits. Not critical." }

# ============================================================
Section "11. ERROR MESSAGE LEAKAGE"
# ============================================================
$errRes = Invoke-Supa -Uri "$AUTH/token?grant_type=password" -Method POST -Body '{}'
if ($errRes.Body -match "Traceback|at\s+\S+\.js:|node_modules|stack") {
    Write-Fail "Stack trace leaked in error" $errRes.Body
} else {
    Write-Pass "No stack trace in Auth error response (HTTP $($errRes.Status))"
}

$restErr = Invoke-Supa -Uri "$REST/items?select=does_not_exist_column"
if ($restErr.Body -match "Traceback|at\s+\S+\.js:|node_modules|stack") {
    Write-Fail "Stack trace leaked in REST error" $restErr.Body
} else {
    Write-Pass "REST error response has no stack trace (HTTP $($restErr.Status))"
}

# ============================================================
Section "12. SECRETS / REPO HYGIENE"
# ============================================================
$envPath       = Join-Path $PROJECT_ROOT ".env"
$gitignorePath = Join-Path $PROJECT_ROOT ".gitignore"
$envExample    = Join-Path $PROJECT_ROOT ".env.example"

if (Test-Path $envPath) {
    $envContent = Get-Content $envPath -Raw
    if ($envContent -match "otgyjrovbqoqsjnzrrat") { Write-Fail ".env still has OLD project ref" "Replace with mfchougsfqzwpvbxlmws" }
    else { Write-Pass ".env does not reference old project" }

    if ($envContent -match "sb_secret_|RESEND_API_KEY|MAILGUN_API_KEY|WEBHOOK_SECRET") {
        Write-Fail ".env contains server secret keys" "Frontend .env must only contain VITE_ publishable vars"
    } else { Write-Pass ".env contains no server secret keys" }
} else { Write-Warn2 ".env not found" "Expected at project root" }

if (Test-Path $gitignorePath) {
    $gi = Get-Content $gitignorePath -Raw
    if ($gi -match "(?m)^\s*\.env\s*$" -or $gi -match "\.env\b") { Write-Pass ".gitignore includes .env" }
    else { Write-Fail ".env not in .gitignore" "Add .env to .gitignore" }
} else { Write-Warn2 ".gitignore missing" "" }

if (Test-Path $envExample) {
    $ex = Get-Content $envExample -Raw
    $exHasRealSbSecret = $ex -match "sb_secret_"
    $exHasRealResend  = $ex -match "re_[A-Za-z0-9]{20,}"
    $exHasRealMailgun = $ex -match "key-[A-Za-z0-9]{15,}"
    $exHasRealAnon    = $ex -match $PUBLISHABLE_KEY
    if ($exHasRealSbSecret -or $exHasRealResend -or $exHasRealMailgun -or $exHasRealAnon) {
        Write-Warn2 ".env.example contains real key values" "Use placeholders only in .env.example"
    } else { Write-Pass ".env.example uses placeholders only" }
} else {
    Write-Warn2 ".env.example missing" "Create at project root: VITE_SUPABASE_URL=your_supabase_project_url / VITE_SUPABASE_ANON_KEY=your_supabase_publishable_key"
}

# Scan src/ for secret-looking values
$srcPath = Join-Path $PROJECT_ROOT "src"
$secretPatterns = @(
    "sb_secret_[A-Za-z0-9_-]{10,}",
    "re_[A-Za-z0-9]{20,}",
    "key-[A-Za-z0-9]{15,}"
)
$secretHits = @()
if (Test-Path $srcPath) {
    $srcFiles = Get-ChildItem -Path $srcPath -Recurse -File -Force
    foreach ($f in $srcFiles) {
        $content = Get-Content $f.FullName -Raw -ErrorAction SilentlyContinue
        if (-not $content) { continue }
        foreach ($pat in $secretPatterns) {
            if ($content -match $pat) { $secretHits += $f.FullName; break }
        }
    }
}
if ($secretHits.Count -eq 0) { Write-Pass "No secret-looking keys in src/ files" }
else { Write-Fail "Secret pattern found in src files" ($secretHits -join "; ") }

# Git checks — look for real key VALUES in history, not documentation words
$gitDir = Join-Path $PROJECT_ROOT ".git"
if (Test-Path $gitDir) {
    try {
        $trackedEnv = & git -C $PROJECT_ROOT ls-files .env 2>$null
        if ($trackedEnv) { Write-Fail ".env is tracked by Git!" "Run: git rm --cached .env" }
        else { Write-Pass ".env is not tracked by Git" }
    } catch { Write-Warn2 "Could not run git ls-files" $_.Exception.Message }

    try {
        # real secret values in history:
        $histSbSecret = (& git -C $PROJECT_ROOT log --all -p 2>$null | Select-String -Pattern 'sb_secret_[A-Za-z0-9_-]{10,}' -Quiet)
        $histResend   = (& git -C $PROJECT_ROOT log --all -p 2>$null | Select-String -Pattern 're_[A-Za-z0-9]{20,}' -Quiet)
        $histMailgun  = (& git -C $PROJECT_ROOT log --all -p 2>$null | Select-String -Pattern 'key-[A-Za-z0-9]{15,}' -Quiet)
        # legacy service_role JWT has payload role=service_role
        $histSvcJwt   = (& git -C $PROJECT_ROOT log --all -p 2>$null | Select-String -Pattern '"role"\s*:\s*"service_role"' -Quiet)

        $any = $histSbSecret -or $histResend -or $histMailgun -or $histSvcJwt
        if ($any) {
            $hits = @()
            if ($histSbSecret) { $hits += "sb_secret_..." }
            if ($histResend)   { $hits += "re_... (Resend)" }
            if ($histMailgun)  { $hits += "key-... (Mailgun)" }
            if ($histSvcJwt)   { $hits += "legacy service_role JWT" }
            Write-Fail "Secret VALUE in Git history" ("Found: " + ($hits -join ", ") + ". Rotate the exposed key, update Edge Function secret, and mention rotation to instructor.")
        } else {
            Write-Pass "Git history has no sb_secret_ / Resend / Mailgun / service_role JWT values"
            Write-Host "         (Note: word 'service_role' in docs/comments is not a leak)" -ForegroundColor DarkCyan
        }
    } catch { Write-Warn2 "Git history check failed" $_.Exception.Message }
} else { Write-Warn2 "No .git folder found" "Skip git history check" }

# ============================================================
Section "13. NPM AUDIT (optional)"
# ============================================================
if (Test-Path (Join-Path $PROJECT_ROOT "package.json")) {
    Push-Location $PROJECT_ROOT
    try {
        $auditText = (& npm audit --json 2>$null) -join "`n"
        if ($auditText) {
            $audit = $auditText | ConvertFrom-Json
            $high = [int]$audit.metadata.vulnerabilities.high
            $crit = [int]$audit.metadata.vulnerabilities.critical
            if ($high -eq 0 -and $crit -eq 0) { Write-Pass "npm audit: 0 high / 0 critical" }
            else { Write-Fail "npm audit: high=$high critical=$crit" "Run: npm audit fix" }
        } else { Write-Warn2 "npm audit returned no JSON" "Run manually in project root" }
    } catch { Write-Warn2 "Could not parse npm audit JSON" $_.Exception.Message }
    Pop-Location
} else { Write-Warn2 "package.json not found in project root" "" }

# ============================================================
Section "AUDIT COMPLETE"
# ============================================================
Write-Host ""
Write-Host "  PASSED:   $script:pass" -ForegroundColor Green
Write-Host "  FAILED:   $script:fail" -ForegroundColor Red
Write-Host "  WARNINGS: $script:warn" -ForegroundColor Yellow
Write-Host ""
if ($script:fail -eq 0) { Write-Host "  All critical security tests passed!" -ForegroundColor Green }
else                    { Write-Host "  Fix the failed tests before demo." -ForegroundColor Red }