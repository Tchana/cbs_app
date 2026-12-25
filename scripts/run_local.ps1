# Runs the mobile app (debug build) against the local database on this computer.
# Start the database first: ..\cbs_backoffice\scripts\local-db.ps1
#   .\scripts\run_local.ps1                 on the connected phone or emulator
#   .\scripts\run_local.ps1 -Device chrome
# To go back to the online database, just use "flutter run" as usual.
param([string]$Device)

$root = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $root '..\cbs_backoffice\.env.development.local'
if (-not (Test-Path $envFile)) { throw 'Run ..\cbs_backoffice\scripts\local-db.ps1 first.' }
$values = @{}
Get-Content $envFile | Where-Object { $_ -match '^([A-Z_]+)=(.*)$' } | ForEach-Object { $values[$Matches[1]] = $Matches[2] }

# Lets a phone on USB reach the computer as 127.0.0.1, the address the copied data uses.
$adb = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"
$port = ([uri]$values.VITE_LOCAL_SUPABASE_URL).Port
if ((Test-Path $adb) -and $Device -notin @('chrome', 'edge', 'windows')) {
  $serials = & $adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\tdevice$' } | ForEach-Object { ($_ -split '\t')[0] }
  foreach ($serial in $serials) { & $adb -s $serial reverse "tcp:$port" "tcp:$port" | Out-Null }
}

$flutterArgs = @(
  'run',
  "--dart-define=SUPABASE_URL=$($values.VITE_LOCAL_SUPABASE_URL)",
  "--dart-define=SUPABASE_ANON_KEY=$($values.VITE_LOCAL_SUPABASE_ANON_KEY)"
)
if ($Device) { $flutterArgs += @('-d', $Device) }
Set-Location $root
flutter @flutterArgs
