<#
.SYNOPSIS
    Converts a daily IBKR integration-layer alert log (.txt) into a CSV.

.DESCRIPTION
    Each log entry in the source .txt has three parts:
        <timestamp>Z |Status: <http> | url: <url>
        Payload: { ...json... }
        Response: { ...json... }
    separated by a dashed line.

    This script emits TWO rows per entry:
        - ReqType = Payload  -> the IBKR request fields
        - ReqType = Response -> the IBKR response fields
    Both rows carry the same AlertDate (the entry timestamp), HttpStatus and url.

    Column set is the union of all payload + response fields seen across the file,
    so SUCCESS / FAILED / NOT_EXECUTED responses all map cleanly.

.PARAMETER InputFile
    Path to the source .txt log. If omitted, the newest "DevSrvr-alerts-*.txt"
    in the script's folder is used.

.PARAMETER OutputFile
    Path to the output .csv. Defaults to the input file name with a .csv extension.

.EXAMPLE
    .\Convert-AlertLog-ToCsv.ps1
    .\Convert-AlertLog-ToCsv.ps1 -InputFile "DevSrvr-alerts-24Oct2026-Combined.txt"
    .\Convert-AlertLog-ToCsv.ps1 -InputFile ".\logs\day.txt" -OutputFile ".\out\day.csv"
#>

[CmdletBinding()]
param(
    [string]$InputFile,
    [string]$OutputFile
)

$ErrorActionPreference = 'Stop'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

# --- Resolve input file ---
if (-not $InputFile) {
    $latest = Get-ChildItem -Path $scriptDir -Filter 'DevSrvr-alerts-*.txt' |
              Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $latest) { throw "No input specified and no 'DevSrvr-alerts-*.txt' found in $scriptDir" }
    $InputFile = $latest.FullName
    Write-Host "No -InputFile given; using newest: $($latest.Name)"
}
if (-not (Test-Path $InputFile)) { throw "Input file not found: $InputFile" }
$InputFile = (Resolve-Path $InputFile).Path

# --- Resolve output file (same name, .csv) ---
if (-not $OutputFile) {
    $OutputFile = [System.IO.Path]::ChangeExtension($InputFile, '.csv')
}

# --- Fixed column order (union of all known fields) ---
$columns = @(
    'ReqType','AlertDate','HttpStatus','url',
    'leg','symbol','right','side','strike','expiry','quantity','alertId',
    'status','accountId','conid','orderId','orderStatus','fillPrice','realizedPnl','rejectReason',
    'reason','attemptedContract'
)

# CSV-escape a single value per RFC 4180: quote only when the value contains a
# comma, double-quote, or newline (and double any embedded quotes). This yields
# consistent, tool-agnostic output that round-trips cleanly through Excel,
# pandas, PowerShell Import-Csv, etc.
function Format-CsvValue([object]$v) {
    if ($null -eq $v) { return '' }
    $s = [string]$v
    if ($s -match '[",\r\n]') { return '"' + ($s -replace '"','""') + '"' }
    return $s
}

# Build a CSV line from a hashtable using the fixed column order
function Build-Row([hashtable]$map) {
    ($columns | ForEach-Object { Format-CsvValue $map[$_] }) -join ','
}

# Flatten a parsed JSON object to a hashtable of string values
function ConvertTo-Map($obj) {
    $m = @{}
    foreach ($p in $obj.PSObject.Properties) {
        $m[$p.Name] = $p.Value
    }
    return $m
}

$lines = Get-Content -Path $InputFile
$out = New-Object System.Collections.Generic.List[string]
$out.Add(($columns -join ','))   # header

$alertDate = $null; $httpStatus = $null; $url = $null
$lastPayload = $null     # retain the paired payload to backfill symbol/side on the response row
$entryCount = 0

foreach ($raw in $lines) {
    $line = $raw.Trim()
    if ([string]::IsNullOrWhiteSpace($line)) { continue }
    if ($line -match '^-{3,}$') { continue }   # dashed separator

    # Header line: "2026-10-23 13:50:12Z |Status: 200 | url: https://..."
    if ($line -match '^(?<ts>\d{4}-\d{2}-\d{2}\s+\d{2}:\d{2}:\d{2}Z)\s*\|\s*Status:\s*(?<st>\d+)\s*\|\s*url:\s*(?<url>\S+)') {
        $alertDate  = $matches['ts']
        $httpStatus = $matches['st']
        $url        = $matches['url']
        continue
    }

    # Payload line
    if ($line -match '^Payload:\s*(?<json>\{.*\})\s*$') {
        $obj = $matches['json'] | ConvertFrom-Json
        $m = ConvertTo-Map $obj
        $m['ReqType']    = 'Payload'
        $m['AlertDate']  = $alertDate
        $m['HttpStatus'] = $httpStatus
        $m['url']        = $url
        $lastPayload = $m
        $out.Add((Build-Row $m))
        continue
    }

    # Response line
    if ($line -match '^Response:\s*(?<json>\{.*\})\s*$') {
        $obj = $matches['json'] | ConvertFrom-Json
        $m = ConvertTo-Map $obj
        $m['ReqType']    = 'Response'
        $m['AlertDate']  = $alertDate
        $m['HttpStatus'] = $httpStatus
        $m['url']        = $url
        # Backfill symbol/side from the paired payload for readability (only if the response lacks them)
        if ($lastPayload) {
            if (-not $m.ContainsKey('symbol') -or [string]::IsNullOrEmpty([string]$m['symbol'])) { $m['symbol'] = $lastPayload['symbol'] }
            if (-not $m.ContainsKey('side')   -or [string]::IsNullOrEmpty([string]$m['side']))   { $m['side']   = $lastPayload['side'] }
        }
        $out.Add((Build-Row $m))
        $entryCount++
        $lastPayload = $null
        continue
    }
}

# Write UTF-8 without BOM
$sw = New-Object System.IO.StreamWriter($OutputFile, $false, (New-Object System.Text.UTF8Encoding($false)))
foreach ($l in $out) { $sw.WriteLine($l) }
$sw.Close()

Write-Host "Done."
Write-Host "  Input : $InputFile"
Write-Host "  Output: $OutputFile"
Write-Host "  Entries parsed: $entryCount  (rows written: $($out.Count - 1))"
