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
"=== IBKR INR Order Probe ($Symbol) ($(Get-Date)) ===" | Set-Content $out

function CurlGet($path) { return (curl.exe -k -s -X GET "$base$path") }
function CurlPost($path, $bodyJson) {
    $tmp = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmp, $bodyJson)
    $r = curl.exe -k -s -X POST "$base$path" -H "Content-Type: application/json" --data-binary "@$tmp"
    Remove-Item $tmp -Force
    return $r
}

# 1. Resolve conid, filtering to the NSE listing (INR-denominated)
"`n[1] GET /iserver/secdef/search?symbol=$Symbol" | Add-Content $out
$search = CurlGet "/iserver/secdef/search?symbol=$Symbol"
$search | Add-Content $out
$conid = $null
try {
    $parsed = $search | ConvertFrom-Json
    # Prefer a listing whose description/exchange references NSE; else first match.
    $nse = $parsed | Where-Object { "$($_.description)" -match "NSE" -or "$($_.companyHeader)" -match "NSE" } | Select-Object -First 1
    $conid = if ($nse) { $nse.conid } else { ($parsed | Select-Object -First 1).conid }
} catch {}
"`n-> Resolved $Symbol conid = $conid" | Add-Content $out
"   (VERIFY this is the NSE/INR listing before trusting a fill.)" | Add-Content $out
if (-not $conid) { "No conid resolved; stopping." | Add-Content $out; return }

# 2. Place a small MARKET BUY (INR buying power funds this)
"`n[2] POST /iserver/account/$acct/orders" | Add-Content $out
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
"REQUEST BODY:" | Add-Content $out; $orderBody | Add-Content $out
$resp = CurlPost "/iserver/account/$acct/orders" $orderBody
"RESPONSE:" | Add-Content $out; $resp | Add-Content $out

# 3. Answer any reply/confirmation prompts (up to 4 in a chain)
for ($i = 0; $i -lt 4; $i++) {
    $replyId = $null
    try { $replyId = ($resp | ConvertFrom-Json | Where-Object { $_.id } | Select-Object -First 1).id } catch {}
    if (-not $replyId) { break }
    "`n[3.$($i+1)] POST /iserver/reply/$replyId (confirming)" | Add-Content $out
    $resp = CurlPost "/iserver/reply/$replyId" '{"confirmed":true}'
    "RESPONSE:" | Add-Content $out; $resp | Add-Content $out
}

# 4. Order status + resulting position
Start-Sleep -Seconds 2
"`n[4] GET /iserver/account/orders" | Add-Content $out
(CurlGet "/iserver/account/orders") | Add-Content $out
"`n[5] GET /portfolio/$acct/positions/0" | Add-Content $out
(CurlGet "/portfolio/$acct/positions/0") | Add-Content $out

"`n=== done ===" | Add-Content $out
Write-Host "INR order probe complete. See order-inr-output.txt"
