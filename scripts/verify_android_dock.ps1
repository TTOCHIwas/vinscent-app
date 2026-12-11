[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ApkPath,
    [string]$Serial,
    [string]$SdkPath = 'D:/Android/Sdk',
    [string]$Target = 'integration_test/floating_dock_visibility_test.dart',
    [string]$Driver = 'test_driver/floating_dock_visibility.dart',
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$resolvedApk = (Resolve-Path -LiteralPath $ApkPath).Path
$adb = Join-Path $SdkPath 'platform-tools/adb.exe'
$aapt = Get-ChildItem -LiteralPath (Join-Path $SdkPath 'build-tools') -Directory |
    Sort-Object Name -Descending |
    ForEach-Object { Join-Path $_.FullName 'aapt.exe' } |
    Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
    Select-Object -First 1
if (-not $aapt) { throw 'Android aapt 도구를 찾을 수 없습니다.' }
$badging = & $aapt dump badging $resolvedApk
if ($LASTEXITCODE -ne 0 -or
    -not ($badging -match "^package: name='com\.vinscent\.vinscent\.motiontest' ")) {
    throw '실기기 검증 전용 motiontest APK만 실행할 수 있습니다. 일반 앱 APK는 거부합니다.'
}
if ($CheckOnly) {
    Write-Host '검증 전용 APK 패키지 확인 완료'
    return
}
if ([string]::IsNullOrWhiteSpace($Serial)) { throw '검증할 기기의 -Serial 값을 지정해 주세요.' }

function Get-ProtectedPackageIdentity {
    $packageInfo = & $adb -s $Serial shell dumpsys package com.vinscent.vinscent
    if ($LASTEXITCODE -ne 0) { throw '기존 앱 상태 확인에 실패했습니다.' }
    return (@($packageInfo | Select-String '^\s*(userId=|firstInstallTime=|versionCode=)') |
        ForEach-Object { $_.Line.Trim() }) -join "`n"
}

$protectedIdentity = Get-ProtectedPackageIdentity
Push-Location (Join-Path $repoRoot 'apps/mobile')
try {
    # drive resolves its cleanup package before building. A verified prebuilt APK
    # prevents a stale production APK from becoming the uninstall target.
    & ./flutterw.cmd drive --profile --no-pub `
        --use-application-binary=$resolvedApk `
        --driver=$Driver --target=$Target -d $Serial
    if ($LASTEXITCODE -ne 0) { throw '실기기 검증에 실패했습니다.' }
} finally {
    Pop-Location
    if ((Get-ProtectedPackageIdentity) -cne $protectedIdentity) {
        throw '기존 앱의 설치 식별 정보가 달라졌습니다. 기기 상태를 확인해야 합니다.'
    }
}
Write-Host '기존 앱 설치 식별 정보 유지 확인'
