# Exclusivo do emulador local e do pacote de diagnostico, sem dados reais.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
$serial = 'emulator-5560'
$appId = 'local.cuidarbem.cuidarbem_platform_probe'
$logs = Join-Path $CuidarBemRoot 'artifacts\local'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
function Invoke-ProbeAdb {
    param([string[]]$Arguments)
    $output = & adb.exe -s $serial @Arguments
    if ($LASTEXITCODE -ne 0) { throw "adb falhou: $($Arguments -join ' ')" }
    return $output
}
Invoke-ProbeAdb @('shell', 'am', 'force-stop', $appId) | Out-Null
Invoke-ProbeAdb @('shell', 'pm', 'grant', $appId, 'android.permission.POST_NOTIFICATIONS') | Out-Null
Invoke-ProbeAdb @('shell', 'appops', 'set', $appId, 'SCHEDULE_EXACT_ALARM', 'allow') | Out-Null
Invoke-ProbeAdb @('shell', 'appops', 'set', $appId, 'USE_FULL_SCREEN_INTENT', 'ignore') | Out-Null
Invoke-ProbeAdb @('shell', 'input', 'keyevent', 'KEYCODE_WAKEUP') | Out-Null
Invoke-ProbeAdb @('shell', 'wm', 'dismiss-keyguard') | Out-Null
Invoke-ProbeAdb @('shell', 'am', 'start', '-n', "$appId/.MainActivity") | Out-Null
$xmlPath = Join-Path $logs 'cuidarbem_locked_probe.xml'
$remoteXml = '/sdcard/cuidarbem_locked_' + [DateTime]::UtcNow.Ticks + '.xml'
$button = $null
for ($attempt = 1; $attempt -le 5; $attempt++) {
    Start-Sleep -Seconds 2
    $dump = Invoke-ProbeAdb @('shell', 'uiautomator', 'dump', $remoteXml)
    if (($dump -join '') -notmatch 'dumped to') { continue }
    Invoke-ProbeAdb @('pull', $remoteXml, $xmlPath) | Out-Null
    [xml]$ui = Get-Content -LiteralPath $xmlPath -Raw -Encoding UTF8
    $button = $ui.SelectSingleNode("//node[@content-desc='Agendar teste em 1 minuto']")
    if ($button -and $button.enabled -eq 'true') { break }
}
if (-not $button -or $button.enabled -ne 'true') { throw 'Botao de agendar nao esta acessivel/habilitado. Inspecione a tela; nao simular aprovacao.' }
$bounds = [regex]::Match($button.bounds, '^\[(\d+),(\d+)\]\[(\d+),(\d+)\]$')
if (-not $bounds.Success) { throw 'Limites do botao invalidos.' }
$tapX = [int](([int]$bounds.Groups[1].Value + [int]$bounds.Groups[3].Value) / 2)
$tapY = [int](([int]$bounds.Groups[2].Value + [int]$bounds.Groups[4].Value) / 2)
$requestedAt = [DateTime]::UtcNow
Invoke-ProbeAdb @('shell', 'input', 'tap', "$tapX", "$tapY") | Out-Null
Start-Sleep -Seconds 1
$preferences = Invoke-ProbeAdb @('shell', 'run-as', $appId, 'cat', 'shared_prefs/scheduled_notifications.xml')
if (($preferences -join '') -notmatch '62001') { throw 'Agendamento nao foi persistido pelo plugin.' }
Invoke-ProbeAdb @('shell', 'input', 'keyevent', 'KEYCODE_HOME') | Out-Null
Start-Sleep -Milliseconds 500
Invoke-ProbeAdb @('shell', 'am', 'kill', $appId) | Out-Null
Start-Sleep -Milliseconds 500
$processBefore = & adb.exe -s $serial shell pidof $appId
if ($processBefore) {
    # am kill pode manter um processo com bindings ativos. O pacote e debug e
    # run-as permite sinalizar somente processos do proprio UID, sem root.
    $ids = ($processBefore -join ' ').Trim()
    if ($ids -notmatch '^\d+(\s+\d+)*$') { throw 'PID do diagnostico invalido.' }
    foreach ($appProcessId in ($ids -split '\s+')) {
        Invoke-ProbeAdb @('shell', 'run-as', $appId, 'kill', '-9', $appProcessId) | Out-Null
    }
    Start-Sleep -Milliseconds 500
    $processBefore = & adb.exe -s $serial shell pidof $appId
}
if ($processBefore) { throw 'Processo ainda ativo. Nao declarar teste com processo encerrado aprovado.' }
Invoke-ProbeAdb @('shell', 'input', 'keyevent', 'KEYCODE_SLEEP') | Out-Null
$power = (Invoke-ProbeAdb @('shell', 'dumpsys', 'power')) -join "`n"
if ($power -notmatch 'mWakefulness=(Asleep|Dozing)') { throw 'Tela desligada nao foi confirmada.' }
Write-Host 'Agendamento persistido, processo encerrado sem force-stop, tela desligada. Aguardando entrega real...'
$deadline = $requestedAt.AddSeconds(90)
try {
    $record = $null
    while ([DateTime]::UtcNow -lt $deadline) {
        $notifications = Invoke-ProbeAdb @('shell', 'dumpsys', 'notification')
        $record = $notifications | Where-Object { $_ -match 'NotificationRecord' -and $_ -match [regex]::Escape($appId) -and $_ -match 'id=62001' } | Select-Object -First 1
        if ($record) { break }
        Start-Sleep -Seconds 2
    }
    if (-not $record) { throw 'Notificacao nao observada no limite de 90 segundos.' }
    $result = [ordered]@{
        platform = 'Android API 36 emulator'
        package = $appId
        scheduledInNativeStorage = $true
        processTerminatedBeforeDelivery = $true
        screenOffBeforeDelivery = $true
        fullScreenAllowed = $false
        notificationObserved = $true
        elapsedSinceTapSeconds = [math]::Round(([DateTime]::UtcNow - $requestedAt).TotalSeconds, 2)
        audibleSound = 'not verified; emulator headless'
    }
    $result | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $logs 'locked-alarm-result.json') -Encoding UTF8
    $result | ConvertTo-Json
} finally {
    & adb.exe -s $serial shell input keyevent KEYCODE_WAKEUP | Out-Null
    & adb.exe -s $serial shell wm dismiss-keyguard | Out-Null
    # Limpeza posterior a observacao. Nao afirmar que alarmes sobrevivem a force-stop.
    & adb.exe -s $serial shell am force-stop $appId | Out-Null
}
