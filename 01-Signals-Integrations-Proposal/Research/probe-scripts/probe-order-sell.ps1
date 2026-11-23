# probe-order-sell.ps1
# SELL / CLOSE probe: sells an existing position on the USD demo account (auto-detected).
# Mimics the exit/close side (exitAlert -> SELL-to-close). Complements the BUY probe.
#
# Usage:  .\probe-order-sell.ps1 -Symbol SYF
#         .\probe-order-sell.ps1 -Symbol HOOD -Quantity 1
#
# SAFETY:
#   - Confirms you HOLD the symbol first, and CAPS the sell at the held quantity
#     (prevents accidentally opening a SHORT position). Refuses to sell if not held.
#   - Paper/DEMO account; single order per run; no rapid-fire.
#   - Shared account (DUT132444) -> visible to client; coordinate test activity.

param(
    [string]$Symbol   = "SYF",
    [int]$Quantity    = 1,
    [string]$Acct     = ""
)

$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "order-sell-output.txt"

function Log($msg) { $msg | Tee-Object -FilePath $out -Append }
function CurlGet($path) { return (curl.exe -k -s -X GET "$base$path") }
function CurlPost($path, $bodyJson) {
    $tmp = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmp, $bodyJson)
    $r = curl.exe -k -s -X POST "$base$path" -H "Content-Type: application/json" --data-binary "@$tmp"
    Remove-Item $tmp -Force
    return $r
}

$stamp = Get-Date
"=== IBKR SELL/Close Probe ($Symbol) ($stamp) ===" | Set-Content $out
Write-Host "=== IBKR SELL/Close Probe ($Symbol) ($stamp) ===" -ForegroundColor Cyan

# 0. Session + account
$acctResp = CurlGet "/iserver/accounts"
if ([string]::IsNullOrWhiteSpace($acctResp) -or $acctResp -match "not authenticated" -or $acctResp -match "no bridge") {
    Write-Host ">> Session NOT authenticated. Re-login at https://localhost:5000 then re-run." -ForegroundColor Red
    Log "Session not authenticated; stopping."; return
}
if (-not $Acct) {
    $m = [regex]::Match($acctResp, '"selectedAccount"\s*:\s*"([^"]+)"')
    if ($m.Success) { $Acct = $m.Groups[1].Value }
}
if (-not $Acct) { Log "No account id resolved; stopping."; return }
Write-Host (">> Account: $Acct") -ForegroundColor Yellow

# 1. Resolve conid - US STK listing
Log "`n[1] GET /iserver/secdef/search?symbol=$Symbol"
$search = CurlGet "/iserver/secdef/search?symbol=$Symbol"
Log $search
$conid = $null
try {
    $parsed = $search | ConvertFrom-Json
    $us = $parsed | Where-Object { "$($_.description)" -match "NASDAQ|NYSE|ARCA|AMEX|BATS" } | Select-Object -First 1
    $conid = if ($us) { $us.conid } else { ($parsed | Where-Object { $_.symbol -eq $Symbol } | Select-Object -First 1).conid }
    if (-not $conid) { $conid = ($parsed | Select-Object -First 1).conid }
} catch {}
if (-not $conid) { Log "No conid resolved; stopping."; return }
Log "-> $Symbol conid = $conid"

# 2. SAFETY: confirm we hold this conid and get the held quantity (prime portfolio first)
Log "`n[2] GET /portfolio/accounts (prime) + positions"
CurlGet "/portfolio/accounts" | Out-Null
Start-Sleep -Seconds 1
$posResp = CurlGet "/portfolio/$Acct/positions/0"
Log $posResp
$held = 0.0
try {
    $positions = $posResp | ConvertFrom-Json
    $p = $positions | Where-Object { $_.conid -eq [int]$conid } | Select-Object -First 1
    if ($p) { $held = [double]$p.position }
} catch {}
Write-Host (">> Held position in $Symbol = $held") -ForegroundColor Yellow
Log ">> Held position in $Symbol = $held"

if ($held -le 0) {
    Write-Host ">> NOT HELD (or short/zero). Refusing to SELL to avoid opening a short. Stopping." -ForegroundColor Red
    Log "Refusing to SELL: no long position in $Symbol (held=$held). (Short-selling is out of POC scope.)"
    return
}

# Cap the sell at the held quantity (no oversell -> no accidental short)
$sellQty = [math]::Min([double]$Quantity, $held)
if ($sellQty -lt $Quantity) {
    Write-Host (">> Requested $Quantity but only $held held; capping SELL at $sellQty.") -ForegroundColor DarkYellow
    Log ">> Capping SELL at held quantity: $sellQty"
}
$sellQtyInt = [int]$sellQty

# 3. Place SELL (close) - MKT, quantity capped to holding
$cOID = "poc-sell-" + (Get-Date -Format "yyyyMMdd-HHmmss")
Log "`n[3] POST /iserver/account/$Acct/orders   (SELL, cOID = $cOID)"
$orderBody = @"
{
  "orders": [
    {
      "conid": $conid,
      "orderType": "MKT",
      "side": "SELL",
      "quantity": $sellQtyInt,
      "tif": "DAY",
      "cOID": "$cOID"
    }
  ]
}
"@
Log "REQUEST BODY:"; Log $orderBody
$resp = CurlPost "/iserver/account/$Acct/orders" $orderBody
Log "RESPONSE:"; Log $resp

# 4. Reply/confirm prompts (up to 4)
for ($i = 0; $i -lt 4; $i++) {
    $replyId = $null
    try { $replyId = ($resp | ConvertFrom-Json | Where-Object { $_.id } | Select-Object -First 1).id } catch {}
    if (-not $replyId) { break }
    Log "`n[4.$($i+1)] POST /iserver/reply/$replyId (confirming)"
    $resp = CurlPost "/iserver/reply/$replyId" '{"confirmed":true}'
    Log "RESPONSE:"; Log $resp
}

# 5. Poll status (fill in seconds if market open)
Log "`n[5] Poll GET /iserver/account/orders (status)"
for ($i = 1; $i -le 3; $i++) {
    Start-Sleep -Seconds 2
    Log "  -- poll $i --"
    Log (CurlGet "/iserver/account/orders")
}

# 6. Position after close (expect 0 / gone) + realized P&L
Log "`n[6] GET /portfolio/$Acct/positions/0 (after close - expect position 0 / realizedPnl)"
Log (CurlGet "/portfolio/$Acct/positions/0")

Log "`n=== done ($stamp) ==="
Write-Host "`nSELL probe complete. See order-sell-output.txt" -ForegroundColor Green
