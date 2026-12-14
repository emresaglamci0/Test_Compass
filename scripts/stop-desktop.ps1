$projectDir = Split-Path -Parent $PSScriptRoot
$stateFile = Join-Path $projectDir '.local/desktop.json'
if (Test-Path -LiteralPath $stateFile) {
  $state = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
  $proc = Get-CimInstance Win32_Process -Filter "ProcessId = $($state.pid)"
  if ($proc -and $proc.CommandLine -like '*scripts/desktop-server.R*') {
    Stop-Process -Id $state.pid
    Write-Output 'TestCompass local server stopped.'
  }
}
