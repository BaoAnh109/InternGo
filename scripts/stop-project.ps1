<#
.SYNOPSIS
    Dừng toàn bộ hệ thống InternGo (Backend API, Firebase Emulators, App, Android Emulator).
#>

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = 'Continue'
$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $repoRoot) { $repoRoot = (Get-Location).Path }

Write-Host ""
Write-Host "================================================================" -ForegroundColor Red
Write-Host "             INTERNGO - TAT DUNG TOAN BO HE THONG               " -ForegroundColor Red
Write-Host "================================================================" -ForegroundColor Red
Write-Host ""

function Stop-PortProcess([int]$port, [string]$name) {
    Write-Host "[*] Kiem tra $name (Port $port)..." -NoNewline
    $stoppedAny = $false
    try {
        $conns = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue
        if ($conns) {
            $pids = $conns | Select-Object -ExpandProperty OwningProcess -Unique
            foreach ($p in $pids) {
                if ($p -and $p -gt 0 -and $p -ne $PID) {
                    $proc = Get-Process -Id $p -ErrorAction SilentlyContinue
                    $procName = if ($proc) { $proc.Name } else { "PID $p" }
                    Write-Host ""
                    Write-Host "    -> Dang tat $procName (PID: $p)..." -ForegroundColor Yellow
                    & taskkill.exe /F /T /PID $p 2>$null | Out-Null
                    $stoppedAny = $true
                }
            }
        }
    } catch {}

    # Netstat fallback in case Get-NetTCPConnection missed any connection
    try {
        $netstatLines = netstat -ano 2>$null | Select-String ":$port\s"
        foreach ($line in $netstatLines) {
            if ($line -match '\s+(\d+)$') {
                $nsPid = [int]$matches[1]
                if ($nsPid -gt 0 -and $nsPid -ne $PID) {
                    & taskkill.exe /F /T /PID $nsPid 2>$null | Out-Null
                    $stoppedAny = $true
                }
            }
        }
    } catch {}

    if ($stoppedAny) {
        Write-Host "    [OK] Da dung thanh cong!" -ForegroundColor Green
    } else {
        Write-Host " [OK] Khong hoat dong (Da tat tu truoc)." -ForegroundColor Gray
    }
}

# 1. Dung Backend API (Port 4000)
Stop-PortProcess 4000 "Backend API"

# 2. Dung Firebase Emulators (Auth: 9099, Storage: 9199, Hub: 4400, UI: 4001)
Stop-PortProcess 9099 "Firebase Auth Emulator"
Stop-PortProcess 9199 "Firebase Storage Emulator"
Stop-PortProcess 4400 "Firebase Emulator Hub"

# 3. Dong cac cua so PowerShell cua he thong InternGo
Write-Host "[*] Kiem tra cac cua so dich vu InternGo..." -NoNewline
$currentPid = $PID
$closedWindows = 0
try {
    Get-Process -Name "powershell", "pwsh" -ErrorAction SilentlyContinue | Where-Object {
        $_.Id -ne $currentPid -and (
            $_.MainWindowTitle -like "*InternGo*" -or
            $_.MainWindowTitle -like "*Firebase Emulators*" -or
            $_.MainWindowTitle -like "*Backend API*"
        )
    } | ForEach-Object {
        Write-Host ""
        Write-Host "    -> Dang dong cua so: '$($_.MainWindowTitle)'..." -ForegroundColor Yellow
        Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
        $closedWindows++
    }
} catch {}

if ($closedWindows -gt 0) {
    Write-Host "    [OK] Da dong $closedWindows cua so dich vu." -ForegroundColor Green
} else {
    Write-Host " [OK] Khong co cua so rieng can dong." -ForegroundColor Gray
}

# 4. Kiem tra adb & dung App InternGo tren thiet bi
$adb = "adb"
if (Get-Command adb -ErrorAction SilentlyContinue) {
    $adb = "adb"
} elseif (Test-Path "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe") {
    $adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
} elseif (Test-Path "$repoRoot\.tmp\android-sdk\platform-tools\adb.exe") {
    $adb = "$repoRoot\.tmp\android-sdk\platform-tools\adb.exe"
}

Write-Host "[*] Dung ung dung InternGo tren Android..." -NoNewline
$appStopped = $false
try {
    $null = & $adb shell am force-stop vn.interngo.interngo_mobile 2>&1
    if ($LASTEXITCODE -eq 0) { $appStopped = $true }
} catch {}
if ($appStopped) {
    Write-Host " [OK] Da dung ung dung." -ForegroundColor Green
} else {
    Write-Host " [OK] Khong co thiet bi nao dang chay app." -ForegroundColor Gray
}

# 5. Kiem tra Docker Compose (neu co dung database container)
if (Get-Command docker -ErrorAction SilentlyContinue) {
    if (Test-Path "$repoRoot\database\docker-compose.yml") {
        Write-Host "[*] Kiem tra Docker Database..." -NoNewline
        $dockerRunning = docker compose -f "$repoRoot\database\docker-compose.yml" ps -q 2>$null
        if ($dockerRunning) {
            Write-Host " [DANG CHAY]" -ForegroundColor Yellow
            Write-Host "    -> Dang dung Docker database containers..." -ForegroundColor Yellow
            docker compose -f "$repoRoot\database\docker-compose.yml" stop 2>$null | Out-Null
            Write-Host "    [OK] Da dung Docker database." -ForegroundColor Green
        } else {
            Write-Host " [OK] Khong chay." -ForegroundColor Gray
        }
    }
}

# 6. Kiem tra va hoi tat May ao Android (giai phong 3-6GB RAM)
$emuList = @()
try {
    $emuList = @(& $adb devices 2>$null | Where-Object { $_ -match "^emulator-\d+\s+device" })
} catch {}

if ($emuList.Count -gt 0) {
    Write-Host ""
    Write-Host "Phat hien May ao Android dang hoat dong ($($emuList.Count) thiet bi)." -ForegroundColor Cyan
    Write-Host "Ban co muon tat luon May ao Android de giai phong RAM (khoang 3-6GB) khong?" -ForegroundColor White
    Write-Host "-> Mac dinh se TAT MAY AO sau 5 giay. Nhan phim 'N' de GIU LAI: " -NoNewline -ForegroundColor Yellow

    $killEmu = $true
    $countdown = 5.0
    while ($countdown -gt 0) {
        $keyAvailable = $false
        try {
            $keyAvailable = [System.Console]::KeyAvailable
        } catch {
            $keyAvailable = $false
        }

        if ($keyAvailable) {
            try {
                $key = [System.Console]::ReadKey($true).KeyChar
                if ($key -eq 'n' -or $key -eq 'N') {
                    $killEmu = $false
                    Write-Host "`n[BO QUA] Giu lai May ao Android dang chay." -ForegroundColor Cyan
                    break
                } elseif ($key -eq 'y' -or $key -eq 'Y' -or [int]$key -eq 13) {
                    $killEmu = $true
                    Write-Host "`n[XAC NHAN] Tien hanh tat May ao Android..." -ForegroundColor Yellow
                    break
                }
            } catch {}
        }
        Start-Sleep -Milliseconds 500
        $countdown -= 0.5
    }

    if ($killEmu) {
        if ($countdown -le 0) {
            Write-Host "`n[HET GIO] Tu dong tat May ao Android..." -ForegroundColor Yellow
        }
        foreach ($emu in $emuList) {
            $emuId = ($emu -split "\t")[0].Trim()
            Write-Host "    -> Dang tat $emuId..." -ForegroundColor Yellow
            try {
                & $adb -s $emuId emu kill 2>$null | Out-Null
            } catch {}
        }
        Start-Sleep -Seconds 1
        Write-Host "    [OK] Da tat may ao thanh cong!" -ForegroundColor Green
        
        # Tat ADB server sau khi may ao da dong
        try {
            & $adb kill-server 2>$null | Out-Null
        } catch {}
    }
}

# 7. Dung Gradle & Kotlin Daemons chay ngam (giai phong RAM Java)
if (Test-Path "$repoRoot\mobile\android\gradlew.bat") {
    Write-Host "[*] Dung tien trinh ngam Gradle daemon..." -NoNewline
    try {
        & "$repoRoot\mobile\android\gradlew.bat" -p "$repoRoot\mobile\android" --stop 2>$null | Out-Null
        Write-Host " [OK] Da dung." -ForegroundColor Green
    } catch {
        Write-Host " [OK] Bo qua." -ForegroundColor Gray
    }
}

Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "              TAT CA DICH VU DA DUOC TAT THANH CONG!            " -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  * Backend API (Port 4000)     : DA DUNG                       " -ForegroundColor White
Write-Host "  * Firebase Emulators (9099)   : DA DUNG                       " -ForegroundColor White
Write-Host "  * InternGo App                : DA DUNG                       " -ForegroundColor White
Write-Host "  * RAM & Ports                 : DA DUOC GIAI PHONG            " -ForegroundColor White
Write-Host "================================================================" -ForegroundColor Green
Write-Host ""
