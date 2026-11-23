# probe-order-usd.ps1
# USD order probe against the USD-funded DEMO account (auto-detected from session).
# Places a minimal 1-share MARKET BUY on a US-listed stock, handles reply-confirm,
# then polls order status + position (shows how a fill is retrieved ASYNC / after open).
#
# Usage:  .\probe-order-usd.ps1 -Symbol SYF
#         .\probe-order-usd.ps1 -Symbol SYF -Quantity 1
#
# Safety: paper/demo account; single minimal order (qty 1) per run; no rapid-fire.
# Note:   if the US market is closed, the order stays "Submitted" and fills at open.
#         Re-run just the status poll later (see probe-order-status.ps1) to capture the fill.

param(
    [string]$Symbol   = "SYF",
    [int]$Quantity    = 1,
    [string]$Acct     = ""
)

$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "order-usd-output.txt"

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
"=== IBKR USD Order Probe ($Symbol) ($stamp) ===" | Set-Content $out
Write-Host "=== IBKR USD Order Probe ($Symbol) ($stamp) ===" -ForegroundColor Cyan

# 0. Session + account auto-detect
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

# 1. Resolve conid - pick the US STK listing (NASDAQ / NYSE / ARCA / AMEX)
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
Log "`n-> Resolved $Symbol conid = $conid"
Log "   (VERIFY this is the intended US STK listing.)"
if (-not $conid) { Log "No conid resolved; stopping."; return }

# 2. Place minimal MARKET BUY (USD buying power funds this on the demo account)
#    Unique cOID per run (IBKR rejects a re-used Local order ID as "already registered").
$cOID = "poc-usd-" + (Get-Date -Format "yyyyMMdd-HHmmss")
Log "`n[2] POST /iserver/account/$Acct/orders   (cOID = $cOID)"
$orderBody = @"
{
  "orders": [
    {
      "conid": $conid,
      "orderType": "MKT",
      "side": "BUY",
      "quantity": $Quantity,
      "tif": "DAY",
      "cOID": "$cOID"
    }
  ]
}
"@
Log "REQUEST BODY:"; Log $orderBody
$resp = CurlPost "/iserver/account/$Acct/orders" $orderBody
Log "RESPONSE:"; Log $resp

# 3. Answer any reply/confirmation prompts (up to 4)
for ($i = 0; $i -lt 4; $i++) {
    $replyId = $null
    try { $replyId = ($resp | ConvertFrom-Json | Where-Object { $_.id } | Select-Object -First 1).id } catch {}
    if (-not $replyId) { break }
    Log "`n[3.$($i+1)] POST /iserver/reply/$replyId (confirming)"
    $resp = CurlPost "/iserver/reply/$replyId" '{"confirmed":true}'
    Log "RESPONSE:"; Log $resp
}

# 4. Poll order status a few times (fill may be deferred to market open)
Log "`n[4] Poll GET /iserver/account/orders (status)"
for ($i = 1; $i -le 3; $i++) {
    Start-Sleep -Seconds 2
    Log "  -- poll $i --"
    Log (CurlGet "/iserver/account/orders")
}

# 5. Resulting position (populates once filled)
Log "`n[5] GET /portfolio/$Acct/positions/0"
Log (CurlGet "/portfolio/$Acct/positions/0")

Log "`n=== done ($stamp) ==="
Write-Host "`nUSD order probe complete. See order-usd-output.txt" -ForegroundColor Green
Write-Host ">> If market is closed, expect 'Submitted' now; re-check status after US open to see the fill." -ForegroundColor DarkYellow
