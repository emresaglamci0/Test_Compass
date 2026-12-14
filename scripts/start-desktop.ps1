$ErrorActionPreference = 'Stop'
$projectDir = Split-Path -Parent $PSScriptRoot
$runtimeDir = Join-Path $projectDir '.local'
New-Item -ItemType Directory -Path $runtimeDir -Force | Out-Null
$stateFile = Join-Path $runtimeDir 'desktop.json'
$edgePath = @('C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe', 'C:\Program Files\Microsoft\Edge\Application\msedge.exe') | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (!$edgePath) { throw 'Microsoft Edge is required for the application window.' }
$rscript = Get-ChildItem 'C:\Program Files\R\R-*\bin\Rscript.exe' | Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
if (!$rscript) { throw 'Rscript.exe could not be found.' }
$state = $null
if (Test-Path -LiteralPath $stateFile) {
  $saved = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
  $proc = Get-CimInstance Win32_Process -Filter "ProcessId = $($saved.pid)"
  if ($proc -and $proc.CommandLine -like '*desktop-server.R*') {
    try { if ((Invoke-WebRequest -Uri $saved.url -UseBasicParsing -TimeoutSec 2).StatusCode -eq 200) { $state = $saved } } catch {}
  }
}
if (!$state) {
  $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
  $listener.Start(); $port = $listener.LocalEndpoint.Port; $listener.Stop()
  $server = Start-Process -FilePath $rscript -ArgumentList @('scripts/desktop-server.R', "$port") -WorkingDirectory $projectDir -WindowStyle Hidden -RedirectStandardOutput (Join-Path $runtimeDir 'server.log') -RedirectStandardError (Join-Path $runtimeDir 'server-error.log') -PassThru
  $state = @{ pid = $server.Id; url = "http://127.0.0.1:$port" }
  $state | ConvertTo-Json | Set-Content -LiteralPath $stateFile
  $ready = $false
  for ($attempt = 0; $attempt -lt 40; $attempt++) {
    if ($server.HasExited) { throw (Get-Content (Join-Path $runtimeDir 'server-error.log') -Raw) }
    try { $ready = (Invoke-WebRequest -Uri $state.url -UseBasicParsing -TimeoutSec 1).StatusCode -eq 200 } catch {}
    if ($ready) { break }
    Start-Sleep -Milliseconds 500
  }
  if (!$ready) { throw 'The local Shiny server did not start. See .local/server-error.log.' }
  # R's bin/Rscript.exe can spawn bin/x64/Rscript.exe; track the actual listener.
  $owner = Get-NetTCPConnection -LocalPort $port -State Listen | Select-Object -First 1 -ExpandProperty OwningProcess
  $state.pid = $owner
  $state | ConvertTo-Json | Set-Content -LiteralPath $stateFile
}
# Visible window is explicitly requested; Edge app mode hides tabs/address bar.
Start-Process -FilePath $edgePath -ArgumentList "--app=$($state.url)"
