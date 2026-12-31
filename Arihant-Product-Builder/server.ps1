# AtoZ File Generator - tiny local web server (no install, no admin needed)
# Serves this folder on http://localhost:<port>/ . Close this window to stop.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

# Always use port 8090 - the product memory is tied to this address.
$port = 8090
$listener = $null
try {
  $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $port)
  $listener.Start()
} catch {
  $listener = $null
  # Port taken. If it is this app already running, just open it.
  $mine = $false
  try {
    $r = Invoke-WebRequest -Uri "http://localhost:$port/" -UseBasicParsing -TimeoutSec 3
    if ($r.Content -match 'AtoZ File Generator|Arihant Product Builder') { $mine = $true }
  } catch { }
  if ($mine) {
    Write-Host "The app is already running in another window - opening it." -ForegroundColor Green
    try { Start-Process "http://localhost:$port/" } catch { }
    Start-Sleep -Seconds 2; exit
  }
  Write-Host ""
  Write-Host "  Port $port is used by another program on this computer." -ForegroundColor Yellow
  Write-Host "  Starting on a spare port instead. NOTE: the product memory saved on port $port" -ForegroundColor Yellow
  Write-Host "  will not show there. Close the other program and restart to get it back." -ForegroundColor Yellow
  foreach ($p in 8091..8110) {
    try { $l = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $p); $l.Start(); $listener = $l; $port = $p; break } catch { }
  }
}
if (-not $listener) {
  Write-Host "Could not start the app: no free port between 8090 and 8110." -ForegroundColor Red
  Read-Host "Press Enter to close"; exit
}

$url = "http://localhost:$port/"
Write-Host ""
Write-Host "  AtoZ File Generator is running at $url" -ForegroundColor Green
Write-Host "  Keep this window open while you use the app. Close it to stop."
Write-Host ""
try { Start-Process $url } catch { Write-Host "  Open $url in Chrome or Edge." }

$types = @{ ".html"="text/html; charset=utf-8"; ".js"="text/javascript; charset=utf-8"; ".css"="text/css"; ".json"="application/json"; ".png"="image/png"; ".svg"="image/svg+xml"; ".ico"="image/x-icon"; ".webmanifest"="application/manifest+json"; ".xlsx"="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" }
$ascii = [System.Text.Encoding]::ASCII

while ($true) {
  $client = $listener.AcceptTcpClient()
  try {
    $client.ReceiveTimeout = 2000   # browsers sometimes open empty connections; don't wait on them
    $stream = $client.GetStream()
    $reader = New-Object System.IO.StreamReader($stream, $ascii, $false, 8192, $true)
    $first = $reader.ReadLine()
    if (-not $first) { continue }
    while ($true) { $h = $reader.ReadLine(); if ($h -eq $null -or $h -eq '') { break } }

    $parts = $first.Split(' ')
    $path = if ($parts.Length -ge 2) { $parts[1] } else { '/' }
    $path = $path.Split('?')[0]
    $path = [Uri]::UnescapeDataString($path).TrimStart('/').Replace('/', '\')
    if ([string]::IsNullOrEmpty($path)) { $path = 'index.html' }
    $file = [System.IO.Path]::GetFullPath((Join-Path $root $path))

    if ($file.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath $file -PathType Leaf)) {
      $body = [System.IO.File]::ReadAllBytes($file)
      $ext = [System.IO.Path]::GetExtension($file).ToLower()
      $ctype = if ($types.ContainsKey($ext)) { $types[$ext] } else { 'application/octet-stream' }
      $head = "HTTP/1.1 200 OK`r`nContent-Type: $ctype`r`nContent-Length: $($body.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
    } else {
      $body = $ascii.GetBytes('Not found')
      $head = "HTTP/1.1 404 Not Found`r`nContent-Type: text/plain`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n"
    }
    $hb = $ascii.GetBytes($head)
    $stream.Write($hb, 0, $hb.Length)
    $stream.Write($body, 0, $body.Length)
    $stream.Flush()
  } catch {
    # timed-out or dropped connection - ignore and keep serving
  } finally {
    $client.Close()
  }
}
