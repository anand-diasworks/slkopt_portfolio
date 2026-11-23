# probe-snapshot.ps1
# Market-data snapshot for the alert instruments (SYF, HOOD, CCJ, ENPH).
# POC: captures live quote fields (last/open/close/bid/ask) for each underlying.
# NOTE: snapshot may require a market-data subscription; on a paper/trial account
#       some fields may be blank or delayed. Record whatever is returned.
# Output is echoed to the terminal AND written to snapshot-output.txt.

$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "snapshot-output.txt"

function Log($msg) { $msg | Tee-Object -FilePath $out -Append }

$stamp = Get-Date
"=== IBKR Market-Data Snapshot Probe ($stamp) ===" | Set-Content $out
Write-Host "=== IBKR Market-Data Snapshot Probe ($stamp) ===" -ForegroundColor Cyan
Write-Host "Writing to: $out" -ForegroundColor Cyan

# Field codes (IBKR CP Web API): 31=last, 84=bid, 86=ask, 87=volume,
# 7295=open, 7296=close. Confirm codes against live docs if ambiguous.
$fields = "31,84,86,87,7295,7296"

# Alert instruments from Research/data/Alert.JSon
$symbols = @("SYF","HOOD","CCJ","ENPH")

function CurlGet($path) { return (curl.exe -k -s -X GET "$base$path") }

# Confirm session first
Log "`n[0] POST /iserver/auth/status"
$tmp = [System.IO.Path]::GetTempFileName(); [System.IO.File]::WriteAllText($tmp, "{}")
Log (curl.exe -k -s -X POST "$base/iserver/auth/status" -H "Content-Type: application/json" --data-binary "@$tmp")
Remove-Item $tmp -Force

foreach ($sym in $symbols) {
    Log "`n---------------------------------------------"
    Log "[$sym] resolve conid"
    $search = CurlGet "/iserver/secdef/search?symbol=$sym"
    $conid = $null
    try {
        $parsed = $search | ConvertFrom-Json
        $stk = $parsed | Where-Object { $_.symbol -eq $sym } | Select-Object -First 1
        $conid = if ($stk) { $stk.conid } else { $parsed[0].conid }
    } catch {}
    Log "-> $sym conid = $conid"
    if (-not $conid) { Log "   (no conid resolved; skipping snapshot)"; continue }

    # IBKR quirk: the FIRST snapshot call often returns metadata only.
    # Call twice - the second call returns the populated fields.
    Log "[$sym] GET /iserver/marketdata/snapshot (call 1 - priming)"
    Log (CurlGet "/iserver/marketdata/snapshot?conids=$conid&fields=$fields")
    Start-Sleep -Milliseconds 1500
    Log "[$sym] GET /iserver/marketdata/snapshot (call 2 - data)"
    Log (CurlGet "/iserver/marketdata/snapshot?conids=$conid&fields=$fields")
}

Log "`n=== done ($stamp) ==="
Write-Host "`nSnapshot probe complete. See snapshot-output.txt" -ForegroundColor Green
