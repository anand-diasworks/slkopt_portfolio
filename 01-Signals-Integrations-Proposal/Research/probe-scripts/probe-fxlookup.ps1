$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "fxlookup-output.txt"
"=== IBKR FX Pair Lookup ($(Get-Date)) ===" | Set-Content $out

function CurlGet($path)  { return (curl.exe -k -s -X GET "$base$path") }

# Look up the USD cash contract / USD.INR pair
"`n[A] GET /iserver/secdef/search?symbol=USD&secType=CASH" | Add-Content $out
(CurlGet "/iserver/secdef/search?symbol=USD&secType=CASH") | Add-Content $out

"`n=== done ===" | Add-Content $out
