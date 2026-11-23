$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "probe-output.txt"
$stamp = Get-Date
"=== IBKR Gateway Probe via curl ($stamp) ===" | Tee-Object -FilePath $out
Write-Host "Writing to: $out" -ForegroundColor Cyan

function Fire($label, $method, $path, $body) {
    "`n[$label] $method $path" | Tee-Object -FilePath $out -Append
    $url = "$base$path"
    if ($method -eq "POST") {
        # Always send a JSON body so Content-Length is set (gateway rejects length-less POSTs with 411)
        if (-not $body) { $body = "{}" }
        $tmp = [System.IO.Path]::GetTempFileName()
        [System.IO.File]::WriteAllText($tmp, $body)
        $status = curl.exe -k -s -X POST $url -H "Content-Type: application/json" --data-binary "@$tmp" -w "`nHTTP %{http_code}"
        Remove-Item $tmp -Force
    } else {
        $status = curl.exe -k -s -X GET $url -w "`nHTTP %{http_code}"
    }
    $status | Tee-Object -FilePath $out -Append
}

# 1. Tickle - lightweight session keep-alive / status
Fire "1 tickle" "POST" "/tickle" "{}"

# 2. Auth status
Fire "2 auth-status" "POST" "/iserver/auth/status" "{}"

# 3. Accounts
Fire "3 accounts" "GET" "/iserver/accounts" ""

"`n=== done ($stamp) ===" | Tee-Object -FilePath $out -Append
