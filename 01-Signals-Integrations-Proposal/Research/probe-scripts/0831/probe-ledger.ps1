$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "ledger-output.txt"
$acct = "DUR996658"
"=== IBKR Session + Ledger Check ($(Get-Date)) ===" | Set-Content $out

function CurlGet($path)  { return (curl.exe -k -s -X GET "$base$path") }
function CurlPost($path, $body) {
    $tmp = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmp, $body)
    $r = curl.exe -k -s -X POST "$base$path" -H "Content-Type: application/json" --data-binary "@$tmp"
    Remove-Item $tmp -Force
    return $r
}

"`n[1] POST /iserver/auth/status" | Add-Content $out
(CurlPost "/iserver/auth/status" "{}") | Add-Content $out

"`n[2] GET /portfolio/$acct/ledger" | Add-Content $out
(CurlGet "/portfolio/$acct/ledger") | Add-Content $out

"`n=== done ===" | Add-Content $out
