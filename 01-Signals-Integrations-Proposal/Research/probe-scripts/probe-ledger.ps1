# probe-ledger.ps1  (READ-ONLY: session + ledger + account type. Places NO orders.)
# Auto-detects the account id from the live session unless -Acct is given.
# Usage:  .\probe-ledger.ps1            (auto-detect account)
#         .\probe-ledger.ps1 -Acct U22629924

param(
    [string]$Acct = ""
)

$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "ledger-output.txt"

function Log($msg) { $msg | Tee-Object -FilePath $out -Append }
function CurlGet($path)  { return (curl.exe -k -s -X GET "$base$path") }
function CurlPost($path, $body) {
    $tmp = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmp, $body)
    $r = curl.exe -k -s -X POST "$base$path" -H "Content-Type: application/json" --data-binary "@$tmp"
    Remove-Item $tmp -Force
    return $r
}

$stamp = Get-Date
"=== IBKR Session + Ledger Check ($stamp) ===" | Set-Content $out
Write-Host "=== IBKR Session + Ledger Check ($stamp) ===" -ForegroundColor Cyan

# 1. Session
Log "`n[1] POST /iserver/auth/status"
Log (CurlPost "/iserver/auth/status" "{}")

# 2. Accounts (also used to auto-detect account id + paper/live flags)
Log "`n[2] GET /iserver/accounts"
$acctResp = CurlGet "/iserver/accounts"
Log $acctResp

# Guard: if the session dropped, the response is empty / not authenticated.
if ([string]::IsNullOrWhiteSpace($acctResp) -or $acctResp -match "not authenticated" -or $acctResp -match "no bridge") {
    Write-Host "`n>> Session is NOT authenticated (empty or no-bridge response)." -ForegroundColor Red
    Write-Host ">> Re-login at https://localhost:5000 (client creds), then re-run this script promptly." -ForegroundColor Red
    Log "Session not authenticated; stopping."
    return
}

# Auto-detect account id if not supplied (simple regex, avoids parser quirks)
if (-not $Acct) {
    $m = [regex]::Match($acctResp, '"selectedAccount"\s*:\s*"([^"]+)"')
    if ($m.Success) { $Acct = $m.Groups[1].Value }
}
if (-not $Acct) {
    $m2 = [regex]::Match($acctResp, '"accounts"\s*:\s*\[\s*"([^"]+)"')
    if ($m2.Success) { $Acct = $m2.Groups[1].Value }
}

# Surface the paper/live flags plainly (no comparison logic)
$paperFlag = [regex]::Match($acctResp, '"isPaper"\s*:\s*(true|false)').Groups[1].Value
$ftFlag    = [regex]::Match($acctResp, '"isFT"\s*:\s*(true|false)').Groups[1].Value
Write-Host ""
Write-Host (">> Account : " + $Acct) -ForegroundColor Yellow
Write-Host (">> isPaper : " + $paperFlag + "   isFT : " + $ftFlag) -ForegroundColor Yellow
Write-Host ">> If isPaper is false, treat as a LIVE account until the client confirms. READ-ONLY only." -ForegroundColor Red

if (-not $Acct) { Log "No account id resolved; stopping."; return }

# 3. Prime the portfolio subsystem (IBKR often returns 503 on the first ledger
#    call after login until /portfolio/accounts initializes it).
Log "`n[3] GET /portfolio/accounts  (prime)"
Log (CurlGet "/portfolio/accounts")
Start-Sleep -Seconds 2

# 4. Ledger (read-only) - funding currency + balances, with a small retry for 503 warm-up
Log "`n[4] GET /portfolio/$Acct/ledger"
$ledger = ""
for ($i = 1; $i -le 4; $i++) {
    $ledger = CurlGet "/portfolio/$Acct/ledger"
    if ($ledger -notmatch "Service Unavailable" -and $ledger -notmatch '"statusCode":503') { break }
    Write-Host ("   ledger warming up (503), retry $i...") -ForegroundColor DarkYellow
    Start-Sleep -Seconds 2
}
Log $ledger

Log "`n=== done ($stamp) ==="
Write-Host "`nRead-only ledger check complete. See ledger-output.txt" -ForegroundColor Green
