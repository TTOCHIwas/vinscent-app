[CmdletBinding()]
param(
    [string]$Serial,
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
$workspaceRoot = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $workspaceRoot 'artifacts/android/latest-preview.json'
if (-not (Test-Path -LiteralPath $manifestPath)) {
    throw '설치할 빌드 정보가 없습니다. 먼저 설치용 APK를 준비해 주세요.'
}
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
if ($manifest.package -ne 'com.vinscent.vinscent' -or
    $manifest.apk -isnot [string] -or
    $manifest.sha256 -notmatch '^[a-fA-F0-9]{64}$' -or
    [string]$manifest.versionCode -notmatch '^[1-9][0-9]{0,9}$' -or
    [long]$manifest.versionCode -gt [int]::MaxValue -or
    $manifest.versionName -notmatch '^\d+\.\d+\.\d+(?:[-+][A-Za-z0-9.-]+)?$' -or
    -not @($manifest.supportedAbis).Count -or
    @($manifest.supportedAbis | Where-Object { $_ -notin @('armeabi-v7a', 'arm64-v8a', 'x86_64') }).Count) {
    throw '설치용 빌드 정보의 필드 또는 형식이 올바르지 않습니다.'
}
$apkPath = [IO.Path]::GetFullPath((Join-Path $workspaceRoot $manifest.apk))
$artifactRoot = [IO.Path]::GetFullPath((Join-Path $workspaceRoot 'artifacts/android')) + [IO.Path]::DirectorySeparatorChar
if (-not $apkPath.StartsWith($artifactRoot, [StringComparison]::OrdinalIgnoreCase) -or
    -not (Test-Path -LiteralPath $apkPath -PathType Leaf)) {
    throw '설치할 APK 경로가 올바르지 않습니다.'
}
if ((Get-FileHash -LiteralPath $apkPath -Algorithm SHA256).Hash -ne $manifest.sha256) {
    throw 'APK 검증값이 다릅니다. 설치를 중단했습니다.'
}

$adbCandidates = @(
    $(if ($env:ANDROID_SDK_ROOT) { Join-Path $env:ANDROID_SDK_ROOT 'platform-tools/adb.exe' }),
    $(if ($env:ANDROID_HOME) { Join-Path $env:ANDROID_HOME 'platform-tools/adb.exe' }),
    'D:/Android/Sdk/platform-tools/adb.exe',
    $(if ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'Android/Sdk/platform-tools/adb.exe' }),
    $(if (Get-Command adb -ErrorAction SilentlyContinue) { (Get-Command adb).Source })
)
$adbPath = $adbCandidates | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -First 1
if (-not $adbPath) { throw 'ADB를 찾을 수 없습니다. Android SDK platform-tools 경로를 확인해 주세요.' }

function Invoke-PreviewAdb {
    param([string[]]$Arguments)
    $result = & $adbPath @Arguments
    if ($LASTEXITCODE -ne 0) { throw 'ADB 작업에 실패했습니다. 기기 연결·디버깅 승인과 오류 내용을 확인해 주세요.' }
    return $result
}

$deviceLines = Invoke-PreviewAdb -Arguments @('devices')
$devices = @($deviceLines | ForEach-Object {
    if ($_ -match '^(\S+)\s+(device|unauthorized|offline)\s*$') {
        [pscustomobject]@{ Serial = $Matches[1]; Status = $Matches[2] }
    }
})
if ($Serial) {
    $selectedDevice = $devices | Where-Object { $_.Serial -eq $Serial -and $_.Status -eq 'device' }
    if (-not $selectedDevice) { throw '지정한 기기가 연결되지 않았거나 USB 디버깅 승인이 필요합니다.' }
} else {
    $authorizedDevices = @($devices | Where-Object { $_.Status -eq 'device' })
    if ($authorizedDevices.Count -ne 1) {
        throw 'USB 디버깅을 승인한 기기 한 대를 연결해 주세요. 여러 기기는 -Serial 옵션으로 선택할 수 있습니다.'
    }
    $selectedDevice = $authorizedDevices[0]
}
$targetSerial = $selectedDevice.Serial
$abis = (Invoke-PreviewAdb -Arguments @('-s', $targetSerial, 'shell', 'getprop', 'ro.product.cpu.abilist')) -join ''
if (-not (@($manifest.supportedAbis) | Where-Object { ($abis -split ',') -contains $_ })) {
    throw '이 기기의 CPU 형식은 준비된 APK에서 지원하지 않습니다.'
}
Write-Host "검증 완료: $targetSerial / $($manifest.versionName) ($($manifest.versionCode))"
if ($CheckOnly) { return }

Invoke-PreviewAdb -Arguments @('-s', $targetSerial, 'install', '-r', '-t', $apkPath) | Out-Host
$installedInfo = (Invoke-PreviewAdb -Arguments @('-s', $targetSerial, 'shell', 'dumpsys', 'package', $manifest.package)) -join "`n"
if ($installedInfo -notmatch ('versionCode=' + [regex]::Escape([string]$manifest.versionCode) + '\b')) {
    throw '설치 후 앱 버전 확인에 실패했습니다.'
}
$launchResult = Invoke-PreviewAdb -Arguments @('-s', $targetSerial, 'shell', 'am', 'start', '-W', '-n', "$($manifest.package)/.MainActivity")
$launchText = $launchResult -join "`n"
$launchResult | Out-Host
if ($launchText -notmatch '(?m)^Status:\s*ok\s*$' -or $launchText -match '(?im)^\s*(Error|Exception|SecurityException)\b') {
    throw '설치는 완료됐지만 앱 실행 확인에 실패했습니다. 기기에서 앱을 직접 실행해 주세요.'
}
Write-Host '기존 데이터를 유지한 업데이트 설치를 완료했습니다.'
