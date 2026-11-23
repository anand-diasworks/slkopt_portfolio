$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "optionA-output.txt"
$acct = "DUR996658"
"=== IBKR Option A: FX Convert + Order ($(Get-Date)) ===" | Set-Content $out

function CurlGet($path) { return (curl.exe -k -s -X GET "$base$path") }
function CurlPost($path, $body) {
    $tmp = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmp, $body)
    $r = curl.exe -k -s -X POST "$base$path" -H "Content-Type: application/json" --data-binary "@$tmp"
    Remove-Item $tmp -Force
    return $r
}

# Auto-confirm any reply prompt chain (up to 5)
function ConfirmChain($resp, $label) {
    for ($i = 0; $i -lt 5; $i++) {
        $id = $null
        try {
            $p = $resp | ConvertFrom-Json
            $id = ($p | Where-Object { $_.id } | Select-Object -First 1).id
        } catch {}
        if (-not $id) { break }
        "`n[$label reply $($i+1)] POST /iserver/reply/$id (confirming)" | Add-Content $out
        $resp = CurlPost "/iserver/reply/$id" '{"confirmed":true}'
        $resp | Add-Content $out
    }
    return $resp
}

# 1. FX conversion: buy USD 6000 using INR
"`n[1] POST /iserver/account/$acct/orders  (FX convert INR->USD 6000)" | Add-Content $out
$fxBody = @"
{
  "orders": [
    {
      "conid": 42292708,
      "orderType": "MKT",
      "side": "BUY",
      "isCcyConv": true,
      "fxQty": 6000,
      "tif": "DAY",
      "cOID": "research-fx-usd-001"
    }
  ]
}
"@
$fxBody | Add-Content $out
$fxResp = CurlPost "/iserver/account/$acct/orders" $fxBody
"RESPONSE:" | Add-Content $out
$fxResp | Add-Content $out
ConfirmChain $fxResp "FX" | Out-Null

Start-Sleep -Seconds 3

# 2. Ledger recheck
"`n[2] GET /portfolio/$acct/ledger  (USD balance after conversion)" | Add-Content $out
$ledger = CurlGet "/portfolio/$acct/ledger"
try {
    $lj = $ledger | ConvertFrom-Json
    "USD cashbalance = $($lj.USD.cashbalance) ; settledcash = $($lj.USD.settledcash)" | Add-Content $out
    "INR cashbalance = $($lj.INR.cashbalance)" | Add-Content $out
} catch {
    $ledger | Add-Content $out
}

# 3. Resolve AAPL conid
"`n[3] GET /iserver/secdef/search?symbol=AAPL" | Add-Content $out
$search = CurlGet "/iserver/secdef/search?symbol=AAPL"
$conid = $null
try {
    $parsed = $search | ConvertFrom-Json
    $conid = ($parsed | Where-Object { $_.symbol -eq "AAPL" } | Select-Object -First 1).conid
} catch {}
"-> AAPL conid = $conid" | Add-Content $out

# 4. Place AAPL market order
"`n[4] POST /iserver/account/$acct/orders  (BUY 10 AAPL MKT)" | Add-Content $out
$orderBody = @"
{
  "orders": [
    {
      "conid": $conid,
      "orderType": "MKT",
      "side": "BUY",
      "quantity": 10,
      "tif": "DAY",
      "cOID": "research-mock-002"
    }
  ]
}
"@
$orderBody | Add-Content $out
$orderResp = CurlPost "/iserver/account/$acct/orders" $orderBody
"RESPONSE:" | Add-Content $out
$orderResp | Add-Content $out
ConfirmChain $orderResp "ORDER" | Out-Null

Start-Sleep -Seconds 3

# 5. Order status
"`n[5] GET /iserver/account/orders" | Add-Content $out
(CurlGet "/iserver/account/orders") | Add-Content $out

# 6. Positions
"`n[6] GET /portfolio/$acct/positions/0" | Add-Content $out
(CurlGet "/portfolio/$acct/positions/0") | Add-Content $out

"`n=== done ===" | Add-Content $out
