$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "order-output.txt"
$acct = "DUR996658"
"=== IBKR Mock Order Probe ($(Get-Date)) ===" | Set-Content $out

function CurlGet($path) {
    return (curl.exe -k -s -X GET "$base$path")
}
function CurlPost($path, $bodyJson) {
    $tmp = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmp, $bodyJson)
    $r = curl.exe -k -s -X POST "$base$path" -H "Content-Type: application/json" --data-binary "@$tmp"
    Remove-Item $tmp -Force
    return $r
}

# 4. Resolve conid for AAPL
"`n[4] GET /iserver/secdef/search?symbol=AAPL" | Add-Content $out
$search = CurlGet "/iserver/secdef/search?symbol=AAPL"
$search | Add-Content $out
$conid = $null
try {
    $parsed = $search | ConvertFrom-Json
    $conid = ($parsed | Where-Object { $_.symbol -eq "AAPL" } | Select-Object -First 1).conid
    if (-not $conid) { $conid = $parsed[0].conid }
} catch {}
"`n-> Resolved AAPL conid = $conid" | Add-Content $out

if (-not $conid) {
    "No conid resolved; stopping." | Add-Content $out
    return
}

# 5. Place mock market order
"`n[5] POST /iserver/account/$acct/orders" | Add-Content $out
$orderBody = @"
{
  "orders": [
    {
      "conid": $conid,
      "orderType": "MKT",
      "side": "BUY",
      "quantity": 10,
      "tif": "DAY",
      "cOID": "research-mock-001"
    }
  ]
}
"@
"REQUEST BODY:" | Add-Content $out
$orderBody | Add-Content $out
$orderResp = CurlPost "/iserver/account/$acct/orders" $orderBody
"RESPONSE:" | Add-Content $out
$orderResp | Add-Content $out

# 6. If a reply prompt (confirmation question) is returned, confirm it
$replyId = $null
try {
    $op = $orderResp | ConvertFrom-Json
    $replyId = ($op | Where-Object { $_.id } | Select-Object -First 1).id
} catch {}

if ($replyId) {
    "`n[6] POST /iserver/reply/$replyId  (confirming)" | Add-Content $out
    $confirm = CurlPost "/iserver/reply/$replyId" '{"confirmed":true}'
    "RESPONSE:" | Add-Content $out
    $confirm | Add-Content $out

    # Chase up to 3 further prompts
    for ($i = 0; $i -lt 3; $i++) {
        $nextId = $null
        try {
            $cp = $confirm | ConvertFrom-Json
            $nextId = ($cp | Where-Object { $_.id } | Select-Object -First 1).id
        } catch {}
        if (-not $nextId) { break }
        "`n[6.$($i+2)] POST /iserver/reply/$nextId  (confirming)" | Add-Content $out
        $confirm = CurlPost "/iserver/reply/$nextId" '{"confirmed":true}'
        "RESPONSE:" | Add-Content $out
        $confirm | Add-Content $out
    }
} else {
    "`n[6] No reply prompt returned (order accepted/rejected directly)." | Add-Content $out
}

# 7. Order status
Start-Sleep -Seconds 2
"`n[7] GET /iserver/account/orders" | Add-Content $out
$status = CurlGet "/iserver/account/orders"
$status | Add-Content $out

"`n=== done ===" | Add-Content $out
