[CmdletBinding()]
param(
    [string]$DeviceId,
    [string]$ApiBaseUrl = 'http://10.0.2.2:4000/api'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$mobileRoot = Join-Path $repoRoot 'mobile'
$tempRoot = Join-Path $repoRoot '.tmp'
$localAndroidSdk = Join-Path $tempRoot 'android-sdk'
$localAndroidUserHome = Join-Path $tempRoot 'android-user'

New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
$env:TEMP = $tempRoot
$env:TMP = $tempRoot

# Use a workspace-local SDK when prepared. This also avoids Windows toolchain
# issues with SDK paths that contain spaces in the current user's profile.
if (Test-Path (Join-Path $localAndroidSdk 'platform-tools\adb.exe')) {
    $env:ANDROID_HOME = $localAndroidSdk
    $env:ANDROID_SDK_ROOT = $localAndroidSdk
    if (Test-Path (Join-Path $localAndroidUserHome 'avd')) {
        $env:ANDROID_USER_HOME = $localAndroidUserHome
        $env:ANDROID_AVD_HOME = Join-Path $localAndroidUserHome 'avd'
    }
    $env:PATH = (Join-Path $localAndroidSdk 'platform-tools') + ';' + $env:PATH
}

$flutterCommand = Get-Command flutter -ErrorAction Stop
$flutterArgs = @(
    'run',
    '--dart-define=APP_ENV=development',
    '--dart-define=USE_FIREBASE_AUTH_EMULATOR=true',
    '--dart-define=FIREBASE_PROJECT_ID=demo-interngo',
    '--dart-define=FIREBASE_AUTH_EMULATOR_HOST=10.0.2.2',
    '--dart-define=FIREBASE_AUTH_EMULATOR_PORT=9099',
    "--dart-define=API_BASE_URL=$ApiBaseUrl"
)
if ($DeviceId) {
    $flutterArgs += @('-d', $DeviceId)
}

Push-Location $mobileRoot
try {
    & $flutterCommand.Source @flutterArgs
    $exitCode = $LASTEXITCODE
}
finally {
    Pop-Location
}

exit $exitCode
