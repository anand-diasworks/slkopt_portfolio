# probe-order-inr.ps1
# POSITIVE-FILL path: place a small BUY on an INR-denominated NSE instrument,
# using the account's real INR buying power (settled INR 1,000,000).
# Proves order MECHANICS end-to-end: submit -> reply-confirm -> status/fill.
# (Mechanics only - NOT the SleekOptions USD trading domain. USD->USD fill
#  requires a provisioned USD account; see POC-Questions.md B3.)
#
# Usage:  powershell -File probe-order-inr.ps1 -Symbol INFY
# Safety: single minimal order (qty 1), paper account only, no rapid-fire.

param(
    [string]$Symbol = "INFY",   # NSE ticker; try RELIANCE / TCS if INFY doesn't resolve
    [int]$Quantity  = 1
)

$base = "https://localhost:5000/v1/api"
$acct = "DUR996658"
$out  = Join-Path $PSScriptRoot "order-inr-output.txt"

function Log($msg) { $msg | Tee-Object -FilePath $out -Append }

$stamp = Get-Date
"=== IBKR INR Order Probe ($Symbol) ($stamp) ===" | Set-Content $out
Write-Host "=== IBKR INR Order Probe ($Symbol) ($stamp) ===" -ForegroundColor Cyan
Write-Host "Writing to: $out" -ForegroundColor Cyan

function CurlGet($path) { return (curl.exe -k -s -X GET "$base$path") }
function CurlPost($path, $bodyJson) {
    $tmp = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmp, $bodyJson)
    $r = curl.exe -k -s -X POST "$base$path" -H "Content-Type: application/json" --data-binary "@$tmp"
    Remove-Item $tmp -Force
    return $r
}

# 1. Resolve conid, filtering to the NSE listing (INR-denominated)
Log "`n[1] GET /iserver/secdef/search?symbol=$Symbol"
$search = CurlGet "/iserver/secdef/search?symbol=$Symbol"
Log $search
$conid = $null
try {
    $parsed = $search | ConvertFrom-Json
    # Prefer a listing whose description/exchange references NSE; else first match.
    $nse = $parsed | Where-Object { "$($_.description)" -match "NSE" -or "$($_.companyHeader)" -match "NSE" } | Select-Object -First 1
    $conid = if ($nse) { $nse.conid } else { ($parsed | Select-Object -First 1).conid }
} catch {}
Log "`n-> Resolved $Symbol conid = $conid"
Log "   (VERIFY this is the NSE/INR listing before trusting a fill.)"
if (-not $conid) { Log "No conid resolved; stopping."; return }

# 2. Place a small MARKET BUY (INR buying power funds this)
Log "`n[2] POST /iserver/account/$acct/orders"
$orderBody = @"
{
  "orders": [
    {
      "conid": $conid,
      "orderType": "MKT",
      "side": "BUY",
      "quantity": $Quantity,
      "tif": "DAY",
      "cOID": "poc-inr-001"
    }
  ]
}
"@
Log "REQUEST BODY:"; Log $orderBody
$resp = CurlPost "/iserver/account/$acct/orders" $orderBody
Log "RESPONSE:"; Log $resp

# 3. Answer any reply/confirmation prompts (up to 4 in a chain)
for ($i = 0; $i -lt 4; $i++) {
    $replyId = $null
    try { $replyId = ($resp | ConvertFrom-Json | Where-Object { $_.id } | Select-Object -First 1).id } catch {}
    if (-not $replyId) { break }
    Log "`n[3.$($i+1)] POST /iserver/reply/$replyId (confirming)"
    $resp = CurlPost "/iserver/reply/$replyId" '{"confirmed":true}'
    Log "RESPONSE:"; Log $resp
}

# 4. Order status + resulting position
Start-Sleep -Seconds 2
Log "`n[4] GET /iserver/account/orders"
Log (CurlGet "/iserver/account/orders")
Log "`n[5] GET /portfolio/$acct/positions/0"
Log (CurlGet "/portfolio/$acct/positions/0")

Log "`n=== done ($stamp) ==="
Write-Host "`nINR order probe complete. See order-inr-output.txt" -ForegroundColor Green
