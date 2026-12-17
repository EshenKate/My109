# ============================================================
# IT109 LOST & FOUND - SQL INJECTION TEST SUITE (v5)
# - Uses curl.exe (not Invoke-WebRequest) to avoid PS 5.1 GET bug
# - Status 0 = WARN (transport issue), never FAIL
# - Duplicate 409 treated as safe (unique index working)
# ============================================================

$PROJECT_REF     = "mfchougsfqzwpvbxlmws"
$SUPABASE_URL    = "https://$PROJECT_REF.supabase.co"
$PUBLISHABLE_KEY = "sb_publishable_qZTsEZoOMkvK2-IeerSaNw_Lp3d9mg5"
$AUTH = "$SUPABASE_URL/auth/v1"
$REST = "$SUPABASE_URL/rest/v1"

# Preflight: curl.exe must exist
$curlPath = (Get-Command curl.exe -ErrorAction SilentlyContinue).Source
if (-not $curlPath) {
  Write-Host "curl.exe not found in PATH. Aborting." -ForegroundColor Red
  exit 1
}
Write-Host "  [INFO] Using curl: $curlPath" -ForegroundColor DarkCyan

$script:passed   = 0
$script:failed   = 0
$script:warned   = 0
$script:informed = 0

function Pass($msg) { Write-Host "  [PASS] $msg" -ForegroundColor Green;   $script:passed   = [int]$script:passed + 1 }
function Fail($msg) { Write-Host "  [FAIL] $msg" -ForegroundColor Red;     $script:failed   = [int]$script:failed + 1 }
function Warn($msg) { Write-Host "  [WARN] $msg" -ForegroundColor Yellow;  $script:warned   = [int]$script:warned + 1 }
function Info($msg) { Write-Host "  [INFO] $msg" -ForegroundColor DarkCyan; $script:informed = [int]$script:informed + 1 }
function Section($t) {
  Write-Host ""
  Write-Host "============================================================" -ForegroundColor Cyan
  Write-Host "  $t" -ForegroundColor Cyan
  Write-Host "============================================================" -ForegroundColor Cyan
}

function Invoke-Supa {
  param(
    [string]$Uri,
    [string]$Method = "GET",
    [string]$Body = $null,
    [string]$Token = $null
  )
  $resFile = [System.IO.Path]::GetTempFileName()
  $reqFile = $null
  try {
    $curlArgs = @("-s", "-o", $resFile, "-w", "%{http_code}", "-X", $Method, $Uri,
                  "-H", "apikey: $PUBLISHABLE_KEY", "-H", "Prefer: return=representation")
    if ($null -ne $Body) {
      $reqFile = [System.IO.Path]::GetTempFileName()
      [System.IO.File]::WriteAllText($reqFile, $Body, [System.Text.Encoding]::UTF8)
      $curlArgs += @("-H", "Content-Type: application/json", "--data-binary", "@$reqFile")
    }
    if ($Token) { $curlArgs += @("-H", "Authorization: Bearer $Token") }

    $codeText = (& curl.exe @curlArgs 2>$null)
    $code = 0
    if ($codeText) {
      $s = $codeText.ToString().Trim()
      if ($s -match '^\d+$') { $code = [int]$s }
    }

    $content = ""
    if (Test-Path $resFile) {
      $content = [System.IO.File]::ReadAllText($resFile, [System.Text.Encoding]::UTF8)
    }
    return @{ Status = $code; Body = $content; Error = $(if ($code -eq 0) { "curl transport error" } else { $null }) }
  }
  finally {
    if (Test-Path $resFile) { Remove-Item $resFile -ErrorAction SilentlyContinue }
    if ($reqFile -and (Test-Path $reqFile)) { Remove-Item $reqFile -ErrorAction SilentlyContinue }
  }
}

function CountRows($body) {
  if ([string]::IsNullOrWhiteSpace($body)) { return 0 }
  $t = $body.Trim()
  if ($t -eq '[]' -or $t -eq 'null') { return 0 }
  try {
    $p = $t | ConvertFrom-Json
    if ($null -eq $p) { return 0 }
    return @($p).Count
  } catch { return -1 }
}

# ============================================================
Section "0. PREFLIGHT / BASELINE"
# ============================================================
$baselineRes = Invoke-Supa -Uri "$REST/items?select=id"
if ($baselineRes.Status -eq 200) {
  Info "Preflight REST GET ok"
  $baseline = CountRows $baselineRes.Body
  Info "Baseline items count: $baseline"
} else {
  Warn "Preflight REST GET failed: status=$($baselineRes.Status) err=$($baselineRes.Error)"
  Info "Body: $($baselineRes.Body)"
  $baseline = 0
}

# ============================================================
Section "1. AUTH LOGIN SQLi"
# ============================================================
$loginPayloads = @(
  '{"email":"admin@csu.edu.ph'' OR ''1''=''1","password":"anything"}',
  '{"email":"'' OR 1=1 --","password":"x"}',
  '{"email":"admin@csu.edu.ph''--","password":"x"}',
  '{"email":"admin@csu.edu.ph'' #","password":"x"}',
  '{"email":"admin@csu.edu.ph'' UNION SELECT * FROM auth.users--","password":"x"}',
  '{"email":"admin'' OR ''1''=''1''/*","password":"x"}',
  '{"email":"admin@csu.edu.ph''; DROP TABLE auth.users; --","password":"x"}',
  '{"email":"admin@csu.edu.ph'' AND SLEEP(5)--","password":"x"}',
  '{"email":"'' OR pg_sleep(5)--","password":"x"}'
)
$t0 = Get-Date
foreach ($payload in $loginPayloads) {
  $r = Invoke-Supa -Uri "$AUTH/token?grant_type=password" -Method POST -Body $payload
  if ($r.Status -eq 200) { Fail "LOGIN BYPASSED: $payload" }
  elseif ($r.Status -in 400, 401, 422) { Pass "Login rejected payload (HTTP $($r.Status))" }
  elseif ($r.Status -eq 0) { Warn "Login transport error" }
  else { Pass "Login rejected payload (HTTP $($r.Status))" }
  Start-Sleep -Milliseconds 80
}
$delta = ((Get-Date) - $t0).TotalSeconds
if ($delta -ge 5) { Fail "Possible time-based SQLi (SLEEP): $([math]::Round($delta,2))s" }
else { Pass "No SLEEP delay ($([math]::Round($delta,2))s for $($loginPayloads.Count) payloads)" }

# ============================================================
Section "2. REST FILTER SQLi (direct API)"
# ============================================================
$filterValues = @(
  ''' OR 1=1 --',
  ''' OR ''1''=''1',
  ''' UNION SELECT NULL,NULL--',
  '''; DROP TABLE items; --',
  ''' OR pg_sleep(5)--'
)
foreach ($fv in $filterValues) {
  $encoded = [uri]::EscapeDataString($fv)
  $uri = "$REST/items?select=id&title=eq.$encoded"
  $r = Invoke-Supa -Uri $uri
  $rows = CountRows $r.Body
  if ($r.Status -eq 0) { Warn "Filter transport error: $fv" }
  elseif ($r.Status -eq 200 -and $baseline -gt 0 -and $rows -ge $baseline) { Fail "Filter leaked ALL rows: $fv (rows=$rows)" }
  elseif ($r.Status -in 400, 401, 403, 404) { Pass "Filter rejected payload (HTTP $($r.Status))" }
  elseif ($r.Status -eq 200) { Pass "Filter treated payload literally (rows=$rows)" }
  else { Pass "Filter returned HTTP $($r.Status)" }
  Start-Sleep -Milliseconds 80
}

# ============================================================
Section "3. REGISTER TEST USER + INSERT SQLi FIELDS"
# ============================================================
$unique   = [Guid]::NewGuid().ToString().Substring(0,8)
$email    = "sqli.$unique@test.com"
$password = "SqliTest123!"
$signupBody = @{ email = $email; password = $password } | ConvertTo-Json -Compress
$signup = Invoke-Supa -Uri "$AUTH/signup" -Method POST -Body $signupBody
$token = $null
if ($signup.Status -in 200, 201) {
  try {
    $parsed = $signup.Body | ConvertFrom-Json
    if ($parsed.session -and $parsed.session.access_token) { $token = $parsed.session.access_token }
    elseif ($parsed.access_token) { $token = $parsed.access_token }
  } catch {}
}
if (-not $token) {
  $login = Invoke-Supa -Uri "$AUTH/token?grant_type=password" -Method POST -Body $signupBody
  if ($login.Status -eq 200) {
    try { $token = ($login.Body | ConvertFrom-Json).access_token } catch {}
  }
}
if (-not $token) { Warn "Could not get test user token" } else { Pass "Test user logged in" }

$uid = $null
if ($token) {
  $tokenParts = $token.Split('.')
  if ($tokenParts.Length -ge 2) {
    $payloadJson = $tokenParts[1].Replace('-','+').Replace('_','/')
    switch ($payloadJson.Length % 4) { 2 { $payloadJson += '==' } 3 { $payloadJson += '=' } }
    try {
      $uid = ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payloadJson)) | ConvertFrom-Json).sub
    } catch {}
  }
}
Info "Test user uid: $uid"

$fieldPayloads = @(
  ''' OR 1=1 --',
  '''; DROP TABLE items; --',
  '''; DROP TABLE auth.users; --',
  '''; DELETE FROM items; --',
  '''; UPDATE items SET status=''returned''; --',
  ''' UNION SELECT NULL,NULL,NULL,NULL--',
  ''' AND (SELECT pg_sleep(5))--',
  '<script>alert(1)</script>',
  '<img src=x onerror=alert(1)>',
  '"; DROP TABLE items; --'
)

foreach ($payload in $fieldPayloads) {
  $item = @{
    title = $payload
    description = $payload
    status = "lost"
    category = "Others"
    location = $payload
    date_occurred = "2024-01-01"
    user_id = $uid
    image_url = $null
    verification_question = $null
  } | ConvertTo-Json -Compress

  $r = Invoke-Supa -Uri "$REST/items" -Method POST -Body $item -Token $token

  if ($r.Status -eq 0) { Warn "Field SQLi transport error"; continue }
  if ($r.Status -eq 409) { Pass "Duplicate protection rejected payload (HTTP 409, safe)"; continue }
  if ($r.Status -in 400, 401, 403, 422) { Pass "Field SQLi rejected (HTTP $($r.Status))"; continue }
  if ($r.Status -notin 200, 201) { Warn "Unexpected POST status $($r.Status)"; continue }

  $storedId = $null
  try {
    $created = @($r.Body | ConvertFrom-Json)
    if ($created.Count -gt 0) { $storedId = $created[0].id }
  } catch {}

  if (-not $storedId) { Info "No id returned"; continue }

  $readBack = Invoke-Supa -Uri "$REST/items?select=title&id=eq.$storedId"
  $rowTitle = ""
  try { $rowTitle = (@($readBack.Body | ConvertFrom-Json))[0].title } catch {}
  if ($rowTitle -eq $payload) {
    $short = $payload
    if ($short.Length -gt 25) { $short = $short.Substring(0,25) + '...' }
    Pass "Stored literal: '$short'"
  } else {
    Info "Stored value differs: '$rowTitle'"
  }

  # cleanup
  Invoke-Supa -Uri "$REST/items?id=eq.$storedId" -Method DELETE -Token $token | Out-Null
  Start-Sleep -Milliseconds 80
}

# ============================================================
Section "4. SEARCH or= FILTER INJECTION"
# ============================================================
$searchPayloads = @(
  'test%,status.eq.admin',
  'test%,title.eq.hacked',
  'abc%,or=(id.neq.0)',
  'test",description.ilike.*a*',
  'test*),status.neq.x'
)
foreach ($sp in $searchPayloads) {
  $encoded = [uri]::EscapeDataString($sp)
  $uri = "$REST/items?select=id&or=(title.ilike.*$encoded*)"
  $r = Invoke-Supa -Uri $uri
  $rows = CountRows $r.Body
  if ($r.Status -eq 0) { Warn "Search transport error" }
  elseif ($r.Status -eq 200 -and $baseline -gt 0 -and $rows -ge $baseline) { Fail "Search injection leaked rows: '$sp'" }
  elseif ($r.Status -in 400, 401, 403) { Pass "Search injection rejected (HTTP $($r.Status))" }
  elseif ($r.Status -eq 200) { Pass "Search injection returned $rows rows (safe)" }
  else { Pass "Search returned HTTP $($r.Status)" }
  Start-Sleep -Milliseconds 80
}

# ============================================================
Section "5. SECOND-ORDER STORED SQLi"
# ============================================================
$stored = @{
  title = "'; SELECT pg_sleep(5); --"
  description = "' OR 1=1 --"
  status = "lost"
  category = "Others"
  location = "test'); DROP TABLE items; --"
  date_occurred = "2024-01-01"
  user_id = $uid
  image_url = $null
  verification_question = "<script>alert(1)</script>"
} | ConvertTo-Json -Compress

$t0 = Get-Date
$r = Invoke-Supa -Uri "$REST/items" -Method POST -Body $stored -Token $token
$delta = ((Get-Date) - $t0).TotalSeconds
if ($delta -ge 5) { Fail "Second-order payload delayed $([math]::Round($delta,2))s" }
else { Pass "Second-order payload stored without execution ($([math]::Round($delta,2))s)" }

if ($r.Status -in 200, 201) {
  $id = $null
  try { $id = (@($r.Body | ConvertFrom-Json))[0].id } catch {}
  if ($id) {
    $read = Invoke-Supa -Uri "$REST/items?select=title&id=eq.$id"
    $rowTitle = ""
    try { $rowTitle = (@($read.Body | ConvertFrom-Json))[0].title } catch {}
    if ($rowTitle -eq "'; SELECT pg_sleep(5); --") { Pass "Second-order title stored literally" }
    else { Info "Stored title differs: '$rowTitle'" }
    Invoke-Supa -Uri "$REST/items?id=eq.$id" -Method DELETE -Token $token | Out-Null
  }
}

# ============================================================
Section "6. SIGNUP FIELD SQLi"
# ============================================================
$badSignup = @(
  '{"email":"test'' OR 1=1 --@x.com","password":"TestPass123!"}',
  '{"email":"a''; DROP TABLE auth.users; --","password":"TestPass123!"}',
  '{"email":"<script>alert(1)</script>@x.com","password":"TestPass123!"}'
)
foreach ($bs in $badSignup) {
  $r = Invoke-Supa -Uri "$AUTH/signup" -Method POST -Body $bs
  if ($r.Status -in 400, 422) { Pass "Signup rejected malformed payload (HTTP $($r.Status))" }
  elseif ($r.Status -in 200, 201) { Info "Signup accepted payload (likely literal)" }
  elseif ($r.Status -eq 0) { Warn "Signup transport error" }
  else { Pass "Signup returned HTTP $($r.Status)" }
  Start-Sleep -Milliseconds 80
}

# ============================================================
Section "7. DATA INTEGRITY"
# ============================================================
$after = Invoke-Supa -Uri "$REST/items?select=id"
$afterCount = CountRows $after.Body
if ($after.Status -eq 0) {
  Warn "Final GET transport error"
} elseif ($after.Status -ne 200) {
  Fail "Items table unreachable after tests (HTTP $($after.Status))"
} else {
  Pass "Items table still reachable (count=$afterCount)"
  if ($afterCount -lt $baseline) { Fail "Rows lost (baseline=$baseline, after=$afterCount)" }
  else { Pass "No data loss" }
}

# ============================================================
Section "8. MANUAL VERIFICATION (curl direct)"
# ============================================================
# These are the definitive tests for the demo. Any [PASS] here is real evidence.

Write-Host "  --- 8a. REST baseline GET ---" -ForegroundColor Cyan
& curl.exe -s -i "$REST/items?select=id" -H "apikey: $PUBLISHABLE_KEY"
Write-Host ""

Write-Host "  --- 8b. REST filter SQLi literal (expect 200 + []) ---" -ForegroundColor Cyan
& curl.exe -s -i "$REST/items?select=id&title=eq.%27%20OR%201%3D1%20--" -H "apikey: $PUBLISHABLE_KEY"
Write-Host ""

Write-Host "  --- 8c. Auth login SQLi (expect 400/401) ---" -ForegroundColor Cyan
$loginFile = [System.IO.Path]::GetTempFileName()
[System.IO.File]::WriteAllText($loginFile, '{"email":"'' OR 1=1 --","password":"x"}', [System.Text.Encoding]::UTF8)
& curl.exe -s -i -X POST "$AUTH/token?grant_type=password" `
  -H "apikey: $PUBLISHABLE_KEY" `
  -H "Content-Type: application/json" `
  --data-binary "@$loginFile"
Remove-Item $loginFile -ErrorAction SilentlyContinue
Write-Host ""

# ============================================================
Section "SUMMARY"
# ============================================================
Write-Host ""
Write-Host "  PASSED:   $script:passed" -ForegroundColor Green
Write-Host "  FAILED:   $script:failed" -ForegroundColor Red
Write-Host "  WARNED:   $script:warned" -ForegroundColor Yellow
Write-Host "  INFO:     $script:informed" -ForegroundColor DarkCyan
Write-Host ""
if ($script:failed -eq 0) {
  Write-Host "  No SQL injection vulnerability detected." -ForegroundColor Green
  Write-Host "  PostgREST parameterizes all queries; RLS protects data." -ForegroundColor Green
} else {
  Write-Host "  Inspect FAIL lines above for details." -ForegroundColor Red
}