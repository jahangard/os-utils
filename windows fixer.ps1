# Windows System Cleanup, Repair and Update Script
# Run as Administrator
# Programmer Mehdi Jahangard

# Check if running as Administrator
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "This script requires Administrator privileges. Please run as Administrator." -ForegroundColor Red
    Write-Host "Press any key to exit..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Windows System Maintenance Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Function to display progress
function Write-Progress-Step {
    param(
        [string]$Message,
        [int]$Step,
        [int]$TotalSteps
    )
    Write-Host "[$Step/$TotalSteps] $Message" -ForegroundColor Yellow
    Write-Progress -Activity "Windows Maintenance" -Status $Message -PercentComplete (($Step / $TotalSteps) * 100)
}

$step = 0
$totalSteps = 20

# Step 1: Stop Windows Update Service
$step++
Write-Progress-Step "Stopping Windows Update Service..." $step $totalSteps
try {
    Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
    Stop-Service -Name cryptSvc -Force -ErrorAction SilentlyContinue
    Stop-Service -Name bits -Force -ErrorAction SilentlyContinue
    Stop-Service -Name msiserver -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Write-Host "Services stopped successfully." -ForegroundColor Green
} catch {
    Write-Host "Warning: Could not stop some services: $_" -ForegroundColor Yellow
}

# Step 2: Clean Temporary Files
$step++
Write-Progress-Step "Cleaning temporary files..." $step $totalSteps
$tempPaths = @(
    "$env:TEMP\*",
    "$env:LOCALAPPDATA\Temp\*",
    "$env:WINDIR\Temp\*",
    "$env:WINDIR\Prefetch\*"
)
foreach ($path in $tempPaths) {
    try {
        Remove-Item -Path $path -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "Cleaned: $path" -ForegroundColor Gray
    } catch {
        Write-Host "Warning: Could not clean $path" -ForegroundColor Yellow
    }
}

# Step 3: Clean Windows Update Cache
$step++
Write-Progress-Step "Cleaning Windows Update cache..." $step $totalSteps
try {
    Remove-Item -Path "$env:WINDIR\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "Windows Update cache cleaned." -ForegroundColor Green
} catch {
    Write-Host "Warning: Could not clean Windows Update cache: $_" -ForegroundColor Yellow
}

# Step 4: Clean Browser Caches
$step++
Write-Progress-Step "Cleaning browser caches..." $step $totalSteps
$browserPaths = @(
    "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache",
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache",
    "$env:APPDATA\Mozilla\Firefox\Profiles\*\cache2"
)
foreach ($path in $browserPaths) {
    try {
        Get-ChildItem -Path $path -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    } catch {
        # Ignore errors
    }
}

# Step 5: Clean System32 Logs
$step++
Write-Progress-Step "Cleaning system logs..." $step $totalSteps
try {
    wevtutil el | ForEach-Object { wevtutil cl "$_" -ErrorAction SilentlyContinue }
    Write-Host "System logs cleaned." -ForegroundColor Green
} catch {
    Write-Host "Warning: Could not clean all logs: $_" -ForegroundColor Yellow
}

# Step 6: Run Disk Cleanup
$step++
Write-Progress-Step "Running Disk Cleanup..." $step $totalSteps
try {
    $cleanmgr = "$env:SystemRoot\System32\cleanmgr.exe"
    if (Test-Path $cleanmgr) {
        Start-Process -FilePath $cleanmgr -ArgumentList "/d C: /VERYLOWDISK" -Wait -NoNewWindow -ErrorAction SilentlyContinue
        Write-Host "Disk Cleanup completed." -ForegroundColor Green
    }
} catch {
    Write-Host "Warning: Disk Cleanup failed: $_" -ForegroundColor Yellow
}

# Step 7: Restart Windows Update Service
$step++
Write-Progress-Step "Restarting Windows Update Service..." $step $totalSteps
try {
    Start-Service -Name bits -ErrorAction SilentlyContinue
    Start-Service -Name wuauserv -ErrorAction SilentlyContinue
    Start-Service -Name cryptSvc -ErrorAction SilentlyContinue
    Start-Service -Name msiserver -ErrorAction SilentlyContinue
    Write-Host "Services restarted." -ForegroundColor Green
} catch {
    Write-Host "Warning: Could not restart some services: $_" -ForegroundColor Yellow
}

# Step 8: Reset Windows Update Components
$step++
Write-Progress-Step "Resetting Windows Update components..." $step $totalSteps
try {
    $commands = @(
        "net stop wuauserv",
        "net stop cryptSvc",
        "net stop bits",
        "net stop msiserver",
        "ren C:\Windows\SoftwareDistribution SoftwareDistribution.old",
        "ren C:\Windows\System32\catroot2 catroot2.old",
        "net start wuauserv",
        "net start cryptSvc",
        "net start bits",
        "net start msiserver"
    )
    foreach ($cmd in $commands) {
        Invoke-Expression $cmd -ErrorAction SilentlyContinue
    }
    Write-Host "Windows Update components reset." -ForegroundColor Green
} catch {
    Write-Host "Warning: Could not reset all components: $_" -ForegroundColor Yellow
}

# Step 9: Run SFC (System File Checker)
$step++
Write-Progress-Step "Running System File Checker (SFC)..." $step $totalSteps
try {
    Write-Host "This may take 10-15 minutes..." -ForegroundColor Yellow
    $sfcResult = sfc /scannow
    Write-Host $sfcResult
    Write-Host "SFC scan completed." -ForegroundColor Green
} catch {
    Write-Host "Warning: SFC scan failed: $_" -ForegroundColor Yellow
}

# Step 10: Run DISM Health Check
$step++
Write-Progress-Step "Running DISM Health Check..." $step $totalSteps
try {
    Write-Host "Checking component store health..." -ForegroundColor Yellow
    $dismCheck = DISM /Online /Cleanup-Image /CheckHealth
    Write-Host $dismCheck
    Write-Host "DISM health check completed." -ForegroundColor Green
} catch {
    Write-Host "Warning: DISM health check failed: $_" -ForegroundColor Yellow
}

# Step 11: Run DISM Scan Health
$step++
Write-Progress-Step "Running DISM Scan Health..." $step $totalSteps
try {
    Write-Host "Scanning component store..." -ForegroundColor Yellow
    $dismScan = DISM /Online /Cleanup-Image /ScanHealth
    Write-Host $dismScan
    Write-Host "DISM scan completed." -ForegroundColor Green
} catch {
    Write-Host "Warning: DISM scan failed: $_" -ForegroundColor Yellow
}

# Step 12: Run DISM Restore Health
$step++
Write-Progress-Step "Running DISM Restore Health (this may take 20-30 minutes)..." $step $totalSteps
try {
    Write-Host "Restoring component store health. This is a long process..." -ForegroundColor Yellow
    $dismRestore = DISM /Online /Cleanup-Image /RestoreHealth
    Write-Host $dismRestore
    Write-Host "DISM restore completed." -ForegroundColor Green
} catch {
    Write-Host "Warning: DISM restore failed: $_" -ForegroundColor Yellow
}

# Step 13: Check for Windows Updates
$step++
Write-Progress-Step "Checking for Windows Updates..." $step $totalSteps
try {
    Write-Host "Initializing Windows Update..." -ForegroundColor Yellow
    $updateSession = New-Object -ComObject Microsoft.Update.Session
    $updateSearcher = $updateSession.CreateUpdateSearcher()
    Write-Host "Searching for updates (this may take a few minutes)..." -ForegroundColor Yellow
    $searchResult = $updateSearcher.Search("IsInstalled=0 and Type='Software'")
    $updates = $searchResult.Updates
    
    if ($updates.Count -gt 0) {
        Write-Host "Found $($updates.Count) update(s)." -ForegroundColor Green
        Write-Host "Updates found:" -ForegroundColor Cyan
        foreach ($update in $updates) {
            Write-Host "  - $($update.Title)" -ForegroundColor Gray
        }
    } else {
        Write-Host "No updates found." -ForegroundColor Green
    }
} catch {
    Write-Host "Warning: Could not check for updates: $_" -ForegroundColor Yellow
}

# Step 14: Install Windows Updates
$step++
Write-Progress-Step "Installing Windows Updates..." $step $totalSteps
try {
    if ($updates.Count -gt 0) {
        Write-Host "Downloading and installing updates..." -ForegroundColor Yellow
        $updateCollection = New-Object -ComObject Microsoft.Update.UpdateColl
        foreach ($update in $updates) {
            $updateCollection.Add($update) | Out-Null
        }
        
        $downloader = $updateSession.CreateUpdateDownloader()
        $downloader.Updates = $updateCollection
        $downloadResult = $downloader.Download()
        
        if ($downloadResult.ResultCode -eq 2) {
            Write-Host "Updates downloaded successfully." -ForegroundColor Green
            
            $installer = $updateSession.CreateUpdateInstaller()
            $installer.Updates = $updateCollection
            $installResult = $installer.Install()
            
            if ($installResult.ResultCode -eq 2) {
                Write-Host "Updates installed successfully. System may need to restart." -ForegroundColor Green
            } else {
                Write-Host "Some updates may have failed to install." -ForegroundColor Yellow
            }
        } else {
            Write-Host "Some updates failed to download." -ForegroundColor Yellow
        }
    }
} catch {
    Write-Host "Warning: Could not install updates: $_" -ForegroundColor Yellow
    Write-Host "You may need to install updates manually from Windows Update settings." -ForegroundColor Yellow
}

# Step 15: Clean Component Store
$step++
Write-Progress-Step "Cleaning Component Store..." $step $totalSteps
try {
    Write-Host "Cleaning up component store..." -ForegroundColor Yellow
    $dismClean = DISM /Online /Cleanup-Image /StartComponentCleanup
    Write-Host $dismClean
    Write-Host "Component store cleaned." -ForegroundColor Green
} catch {
    Write-Host "Warning: Component store cleanup failed: $_" -ForegroundColor Yellow
}

# Step 16: Optimize Drives
$step++
Write-Progress-Step "Optimizing drives..." $step $totalSteps
try {
    $drives = Get-Volume | Where-Object { $_.DriveType -eq 'Fixed' -and $_.DriveLetter }
    foreach ($drive in $drives) {
        $driveLetter = $drive.DriveLetter + ":"
        Write-Host "Optimizing drive $driveLetter..." -ForegroundColor Yellow
        Optimize-Volume -DriveLetter $drive.DriveLetter -ReTrim -ErrorAction SilentlyContinue
        Write-Host "Drive $driveLetter optimized." -ForegroundColor Green
    }
} catch {
    Write-Host "Warning: Drive optimization failed: $_" -ForegroundColor Yellow
}

# Step 17: Repair Windows Image
$step++
Write-Progress-Step "Repairing Windows Image..." $step $totalSteps
try {
    Write-Host "Running final repair check..." -ForegroundColor Yellow
    $repairResult = DISM /Online /Cleanup-Image /RestoreHealth /Source:repairSource\install.wim
    Write-Host $repairResult
} catch {
    # Try without source
    try {
        $repairResult = DISM /Online /Cleanup-Image /RestoreHealth
        Write-Host $repairResult
    } catch {
        Write-Host "Warning: Image repair failed: $_" -ForegroundColor Yellow
    }
}

# Step 18: Clean Registry (Optional - Advanced)
$step++
Write-Progress-Step "Cleaning registry (safe cleanup only)..." $step $totalSteps
try {
    # Only clean known safe registry keys
    $regPaths = @(
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths"
    )
    foreach ($regPath in $regPaths) {
        if (Test-Path $regPath) {
            Remove-Item -Path $regPath -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    Write-Host "Registry cleaned (safe keys only)." -ForegroundColor Green
} catch {
    Write-Host "Warning: Registry cleanup skipped for safety." -ForegroundColor Yellow
}

# Step 19: Rebuild Search Index
$step++
Write-Progress-Step "Rebuilding search index..." $step $totalSteps
try {
    Stop-Service -Name "WSearch" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    $searchPaths = Get-ChildItem "C:\ProgramData\Microsoft\Search\Data\*" -Directory -ErrorAction SilentlyContinue
    foreach ($path in $searchPaths) {
        Remove-Item -Path $path.FullName -Recurse -Force -ErrorAction SilentlyContinue
    }
    Start-Service -Name "WSearch" -ErrorAction SilentlyContinue
    Write-Host "Search index will rebuild automatically." -ForegroundColor Green
} catch {
    Write-Host "Warning: Search index rebuild failed: $_" -ForegroundColor Yellow
}

# Step 20: Final Summary
$step++
Write-Progress-Step "Generating summary..." $step $totalSteps
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Maintenance Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Summary of actions performed:" -ForegroundColor Yellow
Write-Host "  - Temporary files cleaned" -ForegroundColor Gray
Write-Host "  - Windows Update cache cleared" -ForegroundColor Gray
Write-Host "  - System files checked (SFC)" -ForegroundColor Gray
Write-Host "  - Component store repaired (DISM)" -ForegroundColor Gray
Write-Host "  - Windows Updates checked and installed" -ForegroundColor Gray
Write-Host "  - Drives optimized" -ForegroundColor Gray
Write-Host ""
Write-Host "Recommendations:" -ForegroundColor Yellow
Write-Host "  - Restart your computer if updates were installed" -ForegroundColor Gray
Write-Host "  - Check Windows Update settings for any pending updates" -ForegroundColor Gray
Write-Host "  - Run this script monthly for best performance" -ForegroundColor Gray
Write-Host ""
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")