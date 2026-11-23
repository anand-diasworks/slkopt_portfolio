# probe-snapshot.ps1
# Market-data snapshot for the alert instruments (SYF, HOOD, CCJ, ENPH).
# POC: captures live quote fields (last/open/close/bid/ask) for each underlying.
# NOTE: snapshot may require a market-data subscription; on a paper/trial account
#       some fields may be blank or delayed. Record whatever is returned.

$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "snapshot-output.txt"
"=== IBKR Market-Data Snapshot Probe ($(Get-Date)) ===" | Set-Content $out

# Field codes (IBKR CP Web API): 31=last, 84=bid, 86=ask, 87=volume,
# 7295=open, 7296=close. Confirm codes against live docs if ambiguous.
$fields = "31,84,86,87,7295,7296"

# Alert instruments from Research/data/Alert.JSon
$symbols = @("SYF","HOOD","CCJ","ENPH")

function CurlGet($path) { return (curl.exe -k -s -X GET "$base$path") }

# Confirm session first
"`n[0] POST /iserver/auth/status" | Add-Content $out
$tmp = [System.IO.Path]::GetTempFileName(); [System.IO.File]::WriteAllText($tmp, "{}")
(curl.exe -k -s -X POST "$base/iserver/auth/status" -H "Content-Type: application/json" --data-binary "@$tmp") | Add-Content $out
Remove-Item $tmp -Force

foreach ($sym in $symbols) {
    "`n---------------------------------------------" | Add-Content $out
    "[$sym] resolve conid" | Add-Content $out
    $search = CurlGet "/iserver/secdef/search?symbol=$sym"
    $conid = $null
    try {
        $parsed = $search | ConvertFrom-Json
        # pick the STK listing where possible
        $stk = $parsed | Where-Object { $_.symbol -eq $sym } | Select-Object -First 1
        $conid = if ($stk) { $stk.conid } else { $parsed[0].conid }
    } catch {}
    "-> $sym conid = $conid" | Add-Content $out
    if (-not $conid) { "   (no conid resolved; skipping snapshot)" | Add-Content $out; continue }

    # IBKR quirk: the FIRST snapshot call often returns metadata only.
    # Call twice - the second call returns the populated fields.
    "[$sym] GET /iserver/marketdata/snapshot (call 1 - priming)" | Add-Content $out
    (CurlGet "/iserver/marketdata/snapshot?conids=$conid&fields=$fields") | Add-Content $out
    Start-Sleep -Milliseconds 1500
    "[$sym] GET /iserver/marketdata/snapshot (call 2 - data)" | Add-Content $out
    (CurlGet "/iserver/marketdata/snapshot?conids=$conid&fields=$fields") | Add-Content $out
}

"`n=== done ===" | Add-Content $out
Write-Host "Snapshot probe complete. See snapshot-output.txt"
