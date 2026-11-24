[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'toolchain.json') -Raw | ConvertFrom-Json
if (-not (Test-Path -LiteralPath (Join-Path $env:ANDROID_HOME 'emulator\emulator.exe'))) {
    throw 'Instale os componentes Android com -IncludeEmulator antes de iniciar.'
}
& emulator.exe -accel-check
if ($LASTEXITCODE -ne 0) { throw 'Aceleracao indisponivel. Nao alterar virtualizacao/Windows automaticamente.' }
$name = 'cuidarbem_api36'
$avdPath = Join-Path $env:ANDROID_AVD_HOME "$name.avd"
New-Item -ItemType Directory -Force -Path $env:ANDROID_AVD_HOME | Out-Null
if (-not (Test-Path -LiteralPath (Join-Path $avdPath 'config.ini'))) {
    'no' | & avdmanager.bat create avd --name $name --package $config.android.systemImage --device 'pixel_7' --path $avdPath
    if ($LASTEXITCODE -ne 0) { throw 'Criacao do AVD falhou.' }
}
$devices = & adb.exe devices
if ($LASTEXITCODE -ne 0) { throw 'Falha ao consultar adb.' }
if ($devices -match '^emulator-5560\s+(device|offline)') { Write-Host 'Emulador local ja iniciado ou inicializando: emulator-5560'; exit 0 }
$logs = Join-Path $CuidarBemRoot 'artifacts\local'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
$process = Start-Process -FilePath (Join-Path $env:ANDROID_HOME 'emulator\emulator.exe') -ArgumentList @('-avd', $name, '-port', '5560', '-no-window', '-no-audio', '-no-snapshot', '-no-boot-anim', '-gpu', 'swiftshader', '-memory', '1536', '-cores', '2') -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $logs 'emulator-stdout.txt') -RedirectStandardError (Join-Path $logs 'emulator-stderr.txt')
Write-Host "Emulador headless iniciado (PID $($process.Id)). Sem audio do host; audibilidade exige prova manual separada."
Write-Host 'Verifique: adb -s emulator-5560 shell getprop sys.boot_completed'
