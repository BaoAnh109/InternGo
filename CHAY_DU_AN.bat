<# :
@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0"
title InternGo - 1-Click Launcher
powershell /noprofile /executionpolicy bypass /command "iex ((gc -LiteralPath '%~f0') -join [char]10)"
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo [InternGo] Da dung hoac phat sinh loi. Nhan phim bat ky de thoat...
    pause >nul
)
exit /b %ERRORLEVEL%
#>

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = "InternGo - Khoi dong he thong tu dong"
$repoRoot = $PSScriptRoot
if (-not $repoRoot) { $repoRoot = (Get-Location).Path }

Write-Host ""
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "         INTERNGO - TU DONG KHOI DONG TOAN BO HE THONG          " -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""

function Test-PortOpen([string]$ip, [int]$port, [int]$timeoutMs = 1000) {
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $iar = $client.BeginConnect($ip, $port, $null, $null)
        $wait = $iar.AsyncWaitHandle.WaitOne($timeoutMs, $false)
        if (-not $wait) { $client.Close(); return $false }
        $client.EndConnect($iar)
        $client.Close()
        return $true
    } catch {
        return $false
    }
}

# 1. Kiem tra file .env & thu vien
Write-Host "[1/5] Kiem tra cau hinh moi truong (.env)..." -NoNewline
if (-not (Test-Path "$repoRoot\.env")) {
    Write-Host " [CHUA CO]" -ForegroundColor Yellow
    Write-Host "      -> Dang tu dong tao file .env tu .env.example..." -ForegroundColor Yellow
    & "$repoRoot\scripts\setup-local-env.ps1"
}
Write-Host " [OK] San sang." -ForegroundColor Green

if (-not (Test-Path "$repoRoot\backend\node_modules")) {
    Write-Host "      -> Dang cai dat dependencies cho Backend (npm install)..." -ForegroundColor Yellow
    npm --prefix "$repoRoot\backend" install
}

if (-not (Test-Path "$repoRoot\mobile\.dart_tool")) {
    Write-Host "      -> Dang tai flutter packages (flutter pub get)..." -ForegroundColor Yellow
    Push-Location "$repoRoot\mobile"
    try { flutter pub get } finally { Pop-Location }
}

# 2. Kiem tra co so du lieu PostgreSQL (Port 5432)
Write-Host "[2/5] Kiem tra PostgreSQL (Port 5432)..." -NoNewline
$pgRunning = Test-PortOpen "127.0.0.1" 5432
if (-not $pgRunning) {
    $pgService = Get-Service -Name "postgresql-x64-17" -ErrorAction SilentlyContinue
    if ($pgService) {
        Write-Host " [DANG BAT SERVICE]" -ForegroundColor Yellow
        Start-Service -Name $pgService.Name -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
        $pgRunning = Test-PortOpen "127.0.0.1" 5432
    }
}
if (-not $pgRunning) {
    if (Get-Command docker -ErrorAction SilentlyContinue) {
        Write-Host " [DANG BAT DOCKER]" -ForegroundColor Yellow
        docker compose -f "$repoRoot\database\docker-compose.yml" up -d 2>$null
        Start-Sleep -Seconds 3
        $pgRunning = Test-PortOpen "127.0.0.1" 5432
    }
}
if ($pgRunning) {
    Write-Host " [OK] Dang hoat dong." -ForegroundColor Green
} else {
    Write-Host " [CANH BAO]" -ForegroundColor Red
    Write-Host "      Khong the ket noi PostgreSQL tai 127.0.0.1:5432!" -ForegroundColor Red
    Write-Host "      Vui long dam bao Service PostgreSQL hoac Docker Desktop dang chay." -ForegroundColor Yellow
}

# 3. Kiem tra & khoi dong Firebase Emulators (Port 9099, 9199)
Write-Host "[3/5] Kiem tra Firebase Emulators (Auth: 9099, Storage: 9199)..." -NoNewline
$fbRunning = Test-PortOpen "127.0.0.1" 9099
if ($fbRunning) {
    Write-Host " [OK] Da chay tu truoc." -ForegroundColor Green
} else {
    Write-Host ""
    Write-Host "      Dang mo cua so Firebase Emulators..." -ForegroundColor Cyan
    $fbCmd = "`$Host.UI.RawUI.WindowTitle = '[InternGo] Firebase Emulators (Port 9099, 9199)'; cd '$repoRoot'; .\scripts\start-firebase-emulators.ps1"
    Start-Process powershell.exe -ArgumentList @("-NoExit", "-ExecutionPolicy", "Bypass", "-Command", $fbCmd)
    
    Write-Host "      Dang doi Firebase Emulators san sang..." -NoNewline -ForegroundColor Gray
    $fbReady = $false
    $fbAttempts = 0
    while (-not $fbReady -and $fbAttempts -lt 30) {
        Start-Sleep -Seconds 1
        $fbReady = Test-PortOpen "127.0.0.1" 9099
        $fbAttempts++
    }
    if ($fbReady) {
        Write-Host " [OK] San sang!" -ForegroundColor Green
    } else {
        Write-Host " [!] Da het thoi gian cho Firebase Emulator, tiep tuc..." -ForegroundColor Yellow
    }
}

# 4. Kiem tra & khoi dong Backend API (Port 4000)
Write-Host "[4/5] Kiem tra Backend API (Port 4000)..." -NoNewline
$apiRunning = $false
try {
    $res = Invoke-RestMethod -Uri "http://127.0.0.1:4000/api/health" -TimeoutSec 2 -ErrorAction Stop
    if ($res.status -eq "ok" -or $res) { $apiRunning = $true }
} catch {}

if ($apiRunning) {
    Write-Host " [OK] Da chay tu truoc." -ForegroundColor Green
} else {
    Write-Host ""
    Write-Host "      Dang mo cua so Backend API (npm run dev)..." -ForegroundColor Cyan
    $apiCmd = "`$Host.UI.RawUI.WindowTitle = '[InternGo] Backend API (Port 4000)'; cd '$repoRoot\backend'; npm run dev"
    Start-Process powershell.exe -ArgumentList @("-NoExit", "-ExecutionPolicy", "Bypass", "-Command", $apiCmd)
    
    Write-Host "      Dang doi Backend API san sang..." -NoNewline -ForegroundColor Gray
    $apiReady = $false
    $apiAttempts = 0
    while (-not $apiReady -and $apiAttempts -lt 35) {
        Start-Sleep -Seconds 1
        try {
            $res = Invoke-RestMethod -Uri "http://127.0.0.1:4000/api/health" -TimeoutSec 2 -ErrorAction Stop
            if ($res.status -eq "ok" -or $res) { $apiReady = $true }
        } catch {}
        $apiAttempts++
    }
    if ($apiReady) {
        Write-Host " [OK] San sang!" -ForegroundColor Green
    } else {
        Write-Host " [!] Chua nhan duoc phan hoi tu API, tiep tuc..." -ForegroundColor Yellow
    }
}

# Dong bo du lieu mau (db:seed) vao ca Database & Firebase Emulator
Write-Host "      Dang kiem tra va dong bo du lieu mau (npm run db:seed)..." -NoNewline -ForegroundColor Gray
try {
    $null = npm --prefix "$repoRoot\backend" run db:seed 2>&1
    Write-Host " [OK] Du lieu da dong bo!" -ForegroundColor Green
} catch {
    Write-Host " [!] Bo qua seed..." -ForegroundColor Yellow
}

# 5. Kiem tra & khoi dong Android Emulator / Thiet bi
Write-Host "[5/5] Kiem tra Android Emulator / Thiet bi..." -NoNewline
$adb = "adb"
if (Get-Command adb -ErrorAction SilentlyContinue) {
    $adb = "adb"
} elseif (Test-Path "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe") {
    $adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
    $env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
    $env:PATH = "$env:LOCALAPPDATA\Android\Sdk\platform-tools;" + $env:PATH
} elseif (Test-Path "$repoRoot\.tmp\android-sdk\platform-tools\adb.exe") {
    $adb = "$repoRoot\.tmp\android-sdk\platform-tools\adb.exe"
    $env:ANDROID_HOME = "$repoRoot\.tmp\android-sdk"
    $env:PATH = "$repoRoot\.tmp\android-sdk\platform-tools;" + $env:PATH
}

$devices = @(& $adb devices 2>$null | Where-Object { $_ -match "\tdevice$" })
if ($devices.Count -eq 0) {
    Write-Host " [CHUA CO THIET BI]" -ForegroundColor Yellow
    Write-Host "      Dang tim kiem Android Emulator san co..." -ForegroundColor Gray
    $emuOutput = flutter emulators 2>&1
    $targetEmulator = $null
    foreach ($line in $emuOutput) {
        if ($line -match '^\s*([a-zA-Z0-9_\-]+)\s+.*android') {
            $cand = $matches[1].Trim()
            if ($cand -ne 'Id') {
                $targetEmulator = $cand
                break
            }
        }
    }
    if (-not $targetEmulator -and (Test-Path "$env:USERPROFILE\.android\avd\interngo_api34.avd")) {
        $targetEmulator = "interngo_api34"
    }

    if ($targetEmulator) {
        Write-Host "      Dang khoi dong may ao Android ($targetEmulator)..." -ForegroundColor Cyan
        Start-Process flutter -ArgumentList "emulators", "--launch", $targetEmulator
        Write-Host "      Dang doi Android boot xong (sys.boot_completed)..." -NoNewline -ForegroundColor Gray
        & $adb wait-for-device 2>$null
        $bootDone = $false
        $retries = 0
        while (-not $bootDone -and $retries -lt 45) {
            Start-Sleep -Seconds 2
            $bootVal = (& $adb shell getprop sys.boot_completed 2>$null)
            if ($bootVal -and $bootVal.Trim() -eq "1") {
                $bootDone = $true
            }
            $retries++
        }
        if ($bootDone) {
            Write-Host " [OK] May ao da san sang!" -ForegroundColor Green
        } else {
            Write-Host " [!] Het thoi gian cho boot, van tiep tuc chay app..." -ForegroundColor Yellow
        }
    } else {
        Write-Host "      [!] Khong tim thay Android Emulator. Vui long mo san may ao trong Android Studio hoac cam dien thoai vao!" -ForegroundColor Yellow
    }
} else {
    Write-Host " [OK] Da ket noi $($devices.Count) thiet bi." -ForegroundColor Green
}

# Khoi chay ung dung Flutter
Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  TAT CA DICH VU DA KET NOI! DANG KHOI CHAY UNG DUNG FLUTTER... " -ForegroundColor Green
Write-Host "  * Nhan 'r' tren ban phim de Hot Reload (cap nhat giao dien nhanh)" -ForegroundColor Yellow
Write-Host "  * Nhan 'R' tren ban phim de Hot Restart                         " -ForegroundColor Yellow
Write-Host "  * Nhan 'q' de thoat ung dung                                    " -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Green
Write-Host ""

& "$repoRoot\scripts\run-android.ps1"
