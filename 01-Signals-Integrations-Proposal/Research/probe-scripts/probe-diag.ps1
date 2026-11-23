$base = "https://localhost:5000/v1/api"
$out  = Join-Path $PSScriptRoot "diag-output.txt"
$acct = "DUR996658"
"=== IBKR Diagnostic ($(Get-Date)) ===" | Set-Content $out

function CurlGet($path) { return (curl.exe -k -s -X GET "$base$path") }

# Ledger (full) - what currencies and balances
"`n[1] Ledger USD/INR summary" | Add-Content $out
$ledger = CurlGet "/portfolio/$acct/ledger"
try {
    $lj = $ledger | ConvertFrom-Json
    "USD cashbalance = $($lj.USD.cashbalance)" | Add-Content $out
    "INR cashbalance = $($lj.INR.cashbalance)" | Add-Content $out
    "BASE currency net = $($lj.BASE.netliquidationvalue)" | Add-Content $out
} catch { $ledger | Add-Content $out }

# Account allowed asset types (permissions)
"`n[2] Account allowed asset types" | Add-Content $out
$acc = CurlGet "/iserver/accounts"
try {
    $aj = $acc | ConvertFrom-Json
    "allowedAssetTypes = $($aj.allowFeatures.allowedAssetTypes)" | Add-Content $out
    "allowFXConv = $($aj.allowFeatures.allowFXConv)" | Add-Content $out
} catch { $acc | Add-Content $out }

"`n=== done ===" | Add-Content $out
