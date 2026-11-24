$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
$packages = @('flutter_local_notifications', 'timezone', 'flutter_tts', 'audioplayers', 'flutter_bloc', 'firebase_core', 'firebase_auth', 'cloud_firestore', 'firebase_messaging', 'cloud_functions', 'firebase_app_check', 'qr_flutter', 'mobile_scanner', 'flutter_timezone')
$versions = foreach ($package in $packages) {
    $metadata = Invoke-RestMethod -Uri "https://pub.dev/api/packages/$package"
    [PSCustomObject]@{
        package = $package
        version = $metadata.latest.version
        environment = $metadata.latest.pubspec.environment
    }
}
$versions | ConvertTo-Json -Depth 6
