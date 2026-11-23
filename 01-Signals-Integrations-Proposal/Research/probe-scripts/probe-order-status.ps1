# probe-order-status.ps1  (READ-ONLY: check order status + positions. Places NO orders.)
# Use this AFTER submitting an order (e.g. after US market open) to see if it filled.
# Usage:  .\probe-order-status.ps1

param([string]$Acct = "")

$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "order-status-output.txt"
function Log($msg) { $msg | Tee-Object -FilePath $out -Append }
function CurlGet($path) { return (curl.exe -k -s -X GET "$base$path") }

$stamp = Get-Date
"=== IBKR Order Status Check ($stamp) ===" | Set-Content $out
Write-Host "=== IBKR Order Status Check ($stamp) ===" -ForegroundColor Cyan

$acctResp = CurlGet "/iserver/accounts"
if ([string]::IsNullOrWhiteSpace($acctResp) -or $acctResp -match "not authenticated" -or $acctResp -match "no bridge") {
    Write-Host ">> Session NOT authenticated. Re-login at https://localhost:5000 then re-run." -ForegroundColor Red
    Log "Session not authenticated; stopping."; return
}
if (-not $Acct) {
    $m = [regex]::Match($acctResp, '"selectedAccount"\s*:\s*"([^"]+)"')
    if ($m.Success) { $Acct = $m.Groups[1].Value }
}
Write-Host (">> Account: $Acct") -ForegroundColor Yellow

Log "`n[1] GET /iserver/account/orders (all orders + status)"
Log (CurlGet "/iserver/account/orders")

Log "`n[2] GET /portfolio/accounts (prime)"
Log (CurlGet "/portfolio/accounts")
Start-Sleep -Seconds 2

Log "`n[3] GET /portfolio/$Acct/positions/0 (positions)"
Log (CurlGet "/portfolio/$Acct/positions/0")

Log "`n=== done ($stamp) ==="
Write-Host "`nStatus check complete. See order-status-output.txt" -ForegroundColor Green
