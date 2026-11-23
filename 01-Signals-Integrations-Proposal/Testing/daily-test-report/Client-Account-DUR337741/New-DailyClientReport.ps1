<#
.SYNOPSIS
  Builds the daily client-facing trade report (HTML only) for an IBKR account.

.DESCRIPTION
  Reads, from the day folder (for example .\10-Nov-2026\):
    - Website-Alerts-*.csv   : alerts listed on the Sleek Options website (what was received)
    - webhook_900_log.txt    : payloads sent to IBKR and the IBKR response (what was executed)
  Writes Daily-Report-<Account>-<DDMonYYYY>.html next to this script.

  Times are shown in US Eastern Time (ET) to match the Sleek Options website.
  Orders in the log that are not on the website list (for example symbols outside the list)
  are excluded from the report and named in the console output.

.EXAMPLE
  .\New-DailyClientReport.ps1 -Day 10-Nov-2026
#>
param(
  [Parameter(Mandatory = $true)][string]$Day,
  [string]$Account = 'DUR337741'
)

$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
$root = $PSScriptRoot
$dayDir = Join-Path $root $Day
$tradeDate = [datetime]::ParseExact($Day, 'dd-MMM-yyyy', $inv)
$eastern = [TimeZoneInfo]::FindSystemTimeZoneById('Eastern Standard Time')

function E($s) { [System.Net.WebUtility]::HtmlEncode([string]$s) }
function Money($v) {
  if ($null -eq $v -or "$v" -eq '') { return '&mdash;' }
  return '$' + ([double]$v).ToString('0.00', $inv)
}
function Pill($label, $raw) {
  switch ($label) {
    'Filled'       { $c = 'p-done' }
    'Open'         { $c = 'p-prog' }
    'Not executed' { $c = 'p-block' }
    default        { $c = 'p-pending' }
  }
  $html = '<span class="pill ' + $c + '">' + (E $label) + '</span>'
  if ($raw -and $label -ne $raw) { $html += '<br><span class="raw">' + (E $raw) + '</span>' }
  return $html
}
function ParseOption($s) {
  # "Nov-20 9 Calls" or "Dec-18 45 Puts | ..." (first part only). Returns expiry yyyyMMdd, strike, right.
  $s = ($s -split '\|')[0] -replace '\(exp\)', ''
  $s = $s.Trim()
  if ($s -notmatch '^([A-Za-z]{3})-(\d{1,2})\s+([\d\.]+)\s+(Calls|Puts)$') { return $null }
  $mon = [datetime]::ParseExact($Matches[1], 'MMM', $inv).Month
  $dd = [int]$Matches[2]
  $strike = [double]::Parse($Matches[3], $inv)
  $right = if ($Matches[4] -eq 'Calls') { 'C' } else { 'P' }
  $yr = $tradeDate.Year
  if ($mon -lt $tradeDate.Month) { $yr++ }
  [pscustomobject]@{
    Expiry = ([datetime]::new($yr, $mon, $dd)).ToString('yyyyMMdd')
    Strike = $strike.ToString('0.####', $inv)
    Right  = $right
  }
}
function Key($sym, $right, $strike, $expiry) {
  "$sym|$right|" + ([double]$strike).ToString('0.####', $inv) + "|$expiry"
}

# ---------------------------------------------------------------- orders from the webhook log
$logFile = Join-Path $dayDir 'webhook_900_log.txt'
if (-not (Test-Path -LiteralPath $logFile)) { throw "Missing $logFile" }
$orders = @()
foreach ($b in ((Get-Content -LiteralPath $logFile -Raw) -split '-{20,}')) {
  if ($b -notmatch '(?m)^\s*(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})Z\s*\|\s*Status:\s*(\d+)') { continue }
  $ts = $Matches[1]; $http = [int]$Matches[2]
  if ($b -notmatch '(?m)^Payload:\s*(\{.*\})\s*$') { continue }
  $p = $Matches[1] | ConvertFrom-Json
  $r = $null
  if ($b -match '(?m)^Response:\s*(\{.*\})\s*$') { $r = $Matches[1] | ConvertFrom-Json }
  $utc = [datetime]::SpecifyKind([datetime]::ParseExact($ts, 'yyyy-MM-dd HH:mm:ss', $inv), 'Utc')
  $et = [TimeZoneInfo]::ConvertTimeFromUtc($utc, $eastern)
  if ($et.Date -ne $tradeDate.Date) { continue }

  $raw = ''
  if ($r) { if ($r.orderStatus) { $raw = [string]$r.orderStatus } else { $raw = [string]$r.status } }
  if ($http -ge 400 -or $raw -eq 'NOT_EXECUTED') { $label = 'Not executed' }
  elseif ($raw -eq 'Filled') { $label = 'Filled' }
  elseif ($raw -in @('Submitted', 'PreSubmitted', 'PendingSubmit')) { $label = 'Open' }
  elseif ($raw -eq 'Rejected') { $label = 'Rejected' }
  else { $label = $raw }

  $reason = ''
  if ($label -eq 'Not executed' -and $r) {
    if ($r.attemptedContract -and "$($r.reason)" -match 'not available') {
      $reason = "IBKR had no matching option contract ($($r.attemptedContract))."
    } else { $reason = [string]$r.reason }
  }
  $fill = $null
  if ($r -and $null -ne $r.fillPrice) { $fill = $r.fillPrice }

  $orders += [pscustomobject]@{
    Et = $et; Symbol = $p.symbol; Side = $p.side; Qty = $p.quantity
    Key = (Key $p.symbol $p.right $p.strike $p.expiry)
    Label = $label; Raw = $raw; Fill = $fill; Reason = $reason; Matched = $false
  }
}

# ---------------------------------------------------------------- alerts from the website export
$webFile = Get-ChildItem -LiteralPath $dayDir -Filter 'Website-Alerts*.csv' | Select-Object -First 1
if (-not $webFile) { throw "Missing Website-Alerts*.csv in $dayDir" }
$web = @(Import-Csv -LiteralPath $webFile.FullName)

$alerts = @()
$combined = @()
foreach ($row in $web) {
  if ($row.Type -eq 'Straddle' -and $row.Option -match '\|') { $combined += $row; continue }
  $opt = ParseOption $row.Option
  if (-not $opt) { Write-Warning "Cannot parse option: $($row.Option)"; continue }
  $sym = $row.Symbol
  $exitPrices = @()
  foreach ($c in 'ExitAlert1', 'ExitAlert2', 'ExitAlert3') {
    $v = [string]$row.$c
    if ($v -match '^\$[\d\.]+') { $exitPrices += $Matches[0] }
  }
  $alerts += [pscustomobject]@{
    Posted = [datetime]::ParseExact($row.AlertPostedOn, 'M/d/yy, h:mm tt', $inv)
    Symbol = $sym; Option = $row.Option; Type = $row.Type; Strategy = $row.Strategy
    Price = $row.PriceAlerted; ExitPrices = $exitPrices
    Key = (Key $sym $opt.Right $opt.Strike $opt.Expiry)
  }
}
$alerts = @($alerts | Sort-Object Posted)

# ---------------------------------------------------------------- build report rows
$sb = New-Object System.Text.StringBuilder
$offsets = @()
$n = 0
foreach ($a in $alerts) {
  $n++
  $entries = @($orders | Where-Object { $_.Key -eq $a.Key -and $_.Side -eq 'BUY' } | Sort-Object Et)
  $exits = @($orders | Where-Object { $_.Key -eq $a.Key -and $_.Side -eq 'SELL' } | Sort-Object Et)
  $typeHtml = (E $a.Type) + '<br><span class="raw">' + (E $a.Strategy) + '</span>'

  if ($entries.Count -eq 0) {
    [void]$sb.AppendLine('<tr><td>' + $n + '</td><td>' + $a.Posted.ToString('h:mm tt', $inv) + '</td><td><b>' + (E $a.Symbol) + '</b></td><td>' + (E $a.Option) + '</td><td>' + $typeHtml + '</td><td>' + (E $a.Price) + '</td><td>&mdash;</td><td>&mdash;</td><td>' + (Pill 'No order recorded' '') + '</td><td>&mdash;</td></tr>')
  }
  foreach ($o in $entries) {
    $o.Matched = $true
    $offsets += ($a.Posted - $o.Et).TotalMinutes
    if ($o.Label -eq 'Not executed') {
      $status = (Pill $o.Label '') + '<br><span class="raw">See section 3</span>'
    } else {
      $status = Pill $o.Label $o.Raw
    }
    [void]$sb.AppendLine('<tr><td>' + $n + '</td><td>' + $a.Posted.ToString('h:mm tt', $inv) + '</td><td><b>' + (E $a.Symbol) + '</b></td><td>' + (E $a.Option) + '</td><td>' + $typeHtml + '</td><td>' + (E $a.Price) + '</td><td>' + $o.Et.ToString('h:mm tt', $inv) + '</td><td>BUY ' + $o.Qty + '</td><td>' + $status + '</td><td>' + (Money $o.Fill) + '</td></tr>')
  }
  $i = 0
  foreach ($x in $exits) {
    $x.Matched = $true
    $px = if ($i -lt $a.ExitPrices.Count) { $a.ExitPrices[$i] } else { '&mdash;' }
    $i++
    [void]$sb.AppendLine('<tr class="sub"><td></td><td></td><td>&#8627;</td><td>Exit ' + $i + '</td><td></td><td>' + $px + '</td><td>' + $x.Et.ToString('h:mm tt', $inv) + '</td><td>SELL ' + $x.Qty + '</td><td>' + (Pill $x.Label $x.Raw) + '</td><td>' + (Money $x.Fill) + '</td></tr>')
  }
}
$alertRows = $sb.ToString()

# ---------------------------------------------------------------- summary numbers
$placed = @($orders | Where-Object { $_.Matched -and $_.Label -ne 'Not executed' })
$nFilled = @($orders | Where-Object { $_.Matched -and $_.Label -eq 'Filled' }).Count
$nOpen = @($orders | Where-Object { $_.Matched -and $_.Label -eq 'Open' }).Count
$nRej = @($orders | Where-Object { $_.Matched -and $_.Label -eq 'Rejected' }).Count
$notExec = @($orders | Where-Object { $_.Matched -and $_.Label -eq 'Not executed' })
$nEntries = @($placed | Where-Object { $_.Side -eq 'BUY' }).Count
$nExits = @($placed | Where-Object { $_.Side -eq 'SELL' }).Count
$nSingle = @($alerts | Where-Object { $_.Type -eq 'Single' }).Count
$nStr = @($alerts | Where-Object { $_.Type -eq 'Straddle' }).Count
$excluded = @($orders | Where-Object { -not $_.Matched })

# Not traded section
$ntSb = New-Object System.Text.StringBuilder
foreach ($x in $notExec) {
  [void]$ntSb.AppendLine('<tr><td><b>' + (E $x.Symbol) + '</b></td><td>' + $x.Et.ToString('h:mm tt', $inv) + '</td><td>Order not executed</td><td>' + (E $x.Reason) + '</td></tr>')
}
foreach ($c in $combined) {
  [void]$ntSb.AppendLine('<tr><td><b>' + (E $c.Symbol) + '</b></td><td>' + ([datetime]::ParseExact($c.AlertPostedOn, 'M/d/yy, h:mm tt', $inv)).ToString('h:mm tt', $inv) + '</td><td>Straddle (both-legs listing) not traded</td><td>' + (E $c.Option) + ' &mdash; Phase 1 trades single-leg alerts only.</td></tr>')
}
$notTradedRows = $ntSb.ToString()

$offNote = ''
if ($offsets.Count -gt 0) {
  $avg = [math]::Round(($offsets | Measure-Object -Average).Average)
  $offNote = '<li>In today&#8217;s data the website lists each alert about ' + $avg + ' minutes after the order time shown here.</li>'
}

$dayLong = $tradeDate.ToString('dd MMMM yyyy', $inv)
$dayShort = $tradeDate.ToString('ddMMMyyyy', $inv)
$weekday = $tradeDate.ToString('dddd', $inv)

$css = @'
  * { margin: 0; padding: 0; box-sizing: border-box; }
  body { font-family: 'EB Garamond', Garamond, serif; background: #fff; color: #212121; font-size: 14px; line-height: 1.5; }
  .wrap { max-width: 1040px; margin: 0 auto; padding: 0 24px 40px; }
  .topbar { background: linear-gradient(90deg, #1a237e, #eb9e4c); padding: 12px 24px; display: flex; align-items: center; justify-content: space-between; margin: 0 -24px; }
  .topbar img { height: 36px; }
  .topbar .doc-title { color: #fff; font-size: 0.9em; font-weight: 600; }
  .header { padding: 18px 0 12px; margin-bottom: 14px; border-bottom: 2px solid #1a237e; }
  .header h1 { font-size: 1.45em; color: #1a237e; margin-bottom: 4px; }
  .header p { font-size: 0.88em; color: #616161; }
  .meta-table { border: none; margin: 8px 0 2px; width: auto; }
  .meta-table td { border: none; padding: 1px 12px 1px 0; font-size: 0.88em; background: none !important; }
  .meta-table td:first-child { font-weight: 700; color: #616161; width: 130px; }
  h2 { font-size: 1.08em; color: #1a237e; margin: 22px 0 8px; padding: 6px 12px; background: #f4f6fc; border-left: 4px solid #1a237e; border-radius: 0 4px 4px 0; }
  .stats { display: flex; flex-wrap: wrap; gap: 10px; margin: 12px 0; }
  .stat { flex: 1; min-width: 130px; border: 1px solid #e0e0e0; border-radius: 8px; padding: 10px 12px; text-align: center; background: #fcfcfd; }
  .stat .n { font-size: 1.6em; font-weight: 700; }
  .stat .s { font-size: 0.72em; color: #616161; }
  .stat .l { font-size: 0.74em; color: #616161; text-transform: uppercase; letter-spacing: 0.04em; margin-top: 2px; }
  .blue { color: #1a237e; } .green { color: #12805c; } .amber { color: #c65200; } .red { color: #c62828; }
  table { width: 100%; border-collapse: collapse; margin: 8px 0 14px; font-size: 0.86em; }
  th { background: #1a237e; color: #fff; font-weight: 700; padding: 7px 8px; text-align: left; }
  td { border: 1px solid #e0e0e0; padding: 6px 8px; vertical-align: top; }
  tr:nth-child(even) td { background: #fafafa; }
  tr.sub td { background: #f4f6fc; color: #424242; }
  .raw { font-size: 0.82em; color: #757575; }
  .pill { display: inline-block; padding: 1px 9px; border-radius: 10px; font-size: 0.8em; font-weight: 700; white-space: nowrap; }
  .p-done { background: #e7f7ef; color: #12805c; }
  .p-prog { background: #fff3e0; color: #c65200; }
  .p-block { background: #fde8e8; color: #c62828; }
  .p-pending { background: #e8eef9; color: #1a237e; }
  ul { margin: 4px 0 10px 20px; }
  li { margin: 3px 0; font-size: 0.88em; }
  .footer { margin-top: 28px; padding: 12px 0; border-top: 2px solid #1a237e; font-size: 0.78em; color: #616161; text-align: center; }
  @media print {
    .topbar, th, .pill, .stat, tr.sub td { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
    h2 { page-break-after: avoid; }
    tr { page-break-inside: avoid; }
  }
'@

$html = @(
  '<!DOCTYPE html>',
  '<html lang="en"><head><meta charset="utf-8" /><meta name="viewport" content="width=device-width, initial-scale=1" />',
  '<link href="https://fonts.googleapis.com/css2?family=EB+Garamond:wght@400;600;700&display=swap" rel="stylesheet">',
  "<title>Daily Trade Report $dayLong | Dias.Works</title>",
  "<style>$css</style></head><body><div class=`"wrap`">",
  '<div class="topbar"><img src="../../../../Assets/dwi/DIAS_Logo_WhiteColored.png" alt="Dias.Works"><span class="doc-title">Signals Integration &mdash; Daily Trade Report</span></div>',
  '<div class="header"><h1>Daily Trade Report</h1><p>Alerts received and orders placed at Interactive Brokers (IBKR)</p>',
  '<table class="meta-table">',
  "<tr><td>Client</td><td>SleekOptions Investment LLC</td></tr>",
  "<tr><td>IBKR account</td><td>$Account (paper trading &mdash; virtual funds)</td></tr>",
  "<tr><td>Trading day</td><td>$weekday, $dayLong</td></tr>",
  '<tr><td>Prepared by</td><td>Dias.Works</td></tr>',
  '<tr><td>Time zone</td><td>US Eastern Time (ET), as shown on the Sleek Options website</td></tr>',
  '</table></div>',
  '<h2>1. Summary</h2>',
  '<div class="stats">',
  "<div class=`"stat`"><div class=`"n blue`">$($alerts.Count)</div><div class=`"l`">Alerts received</div><div class=`"s`">$nSingle single &middot; $nStr straddle</div></div>",
  "<div class=`"stat`"><div class=`"n blue`">$($placed.Count)</div><div class=`"l`">Orders placed at IBKR</div><div class=`"s`">$nEntries entry &middot; $nExits exit</div></div>",
  "<div class=`"stat`"><div class=`"n green`">$nFilled</div><div class=`"l`">Filled</div></div>",
  "<div class=`"stat`"><div class=`"n amber`">$nOpen</div><div class=`"l`">Open at IBKR</div><div class=`"s`">accepted, awaiting fill</div></div>",
  "<div class=`"stat`"><div class=`"n red`">$($notExec.Count + $nRej)</div><div class=`"l`">Not executed</div></div>",
  '</div>',
  '<h2>2. Alerts received and orders placed</h2>',
  '<table><tr><th>#</th><th>Alert posted (ET)</th><th>Symbol</th><th>Contract</th><th>Type</th><th>Alert price</th><th>Order sent (ET)</th><th>Order</th><th>IBKR status</th><th>Fill price</th></tr>',
  $alertRows,
  '</table>',
  '<h2>3. Not traded</h2>',
  '<table><tr><th>Symbol</th><th>Time (ET)</th><th>Result</th><th>Detail</th></tr>',
  $notTradedRows,
  '</table>',
  '<h2>4. Notes</h2><ul>',
  '<li>Alerts are counted once. The website lists each straddle as two rows: a both-legs row and a single-leg row. Orders are placed for the single-leg row only.</li>',
  '<li>IBKR status is as at the time IBKR first responded to each order. <b>Open</b> means the order was accepted (Submitted, PreSubmitted or PendingSubmit) and is not yet confirmed filled. The final status of open orders is confirmed from the IBKR order report.</li>',
  '<li>Fill price is the price reported by IBKR for the order; a dash means no fill was reported at the time.</li>',
  $offNote,
  '</ul>',
  "<div class=`"footer`">www.dias.works | Copyright &copy; 2026 Dias.Works. All rights reserved.<br>Daily Trade Report &middot; $dayLong &middot; Account $Account &middot; Client-facing &middot; Paper trading &mdash; no real-money exposure</div>",
  '</div></body></html>'
) -join "`r`n"

$outFile = Join-Path $root "Daily-Report-$Account-$dayShort.html"
[System.IO.File]::WriteAllText($outFile, $html, (New-Object System.Text.UTF8Encoding($false)))

Write-Output "Report written: $outFile"
Write-Output ("Alerts: {0} (single {1}, straddle {2}); orders placed: {3} (entries {4}, exits {5}); filled {6}; open {7}; not executed {8}; rejected {9}" -f $alerts.Count, $nSingle, $nStr, $placed.Count, $nEntries, $nExits, $nFilled, $nOpen, $notExec.Count, $nRej)
if ($excluded.Count -gt 0) {
  Write-Output ("Excluded (not on website list): " + (($excluded | ForEach-Object { "$($_.Symbol) $($_.Side) $($_.Et.ToString('HH:mm'))ET" }) -join '; '))
}
