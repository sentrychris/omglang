<#
.SYNOPSIS
    Boot an OMG-OS Fixed VHD image in Oracle VirtualBox (GUI or automated Headless test).

.EXAMPLE
    .\tools\os\run-vbox.ps1 -VhdPath omgos.vhd
    .\tools\os\run-vbox.ps1 -VhdPath omgos.vhd -Headless -SerialLog boot.log -Screenshot screen.png -WaitSec 8
#>
param(
    [string]$VhdPath = "omgos.vhd",
    [switch]$Headless,
    [string]$SerialLog = "",
    [string]$Screenshot = "",
    [int]$WaitSec = 8,
    [string]$VmName = "OMG-OS-Live"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Find-VBoxManage {
    $cmd = Get-Command "VBoxManage.exe" -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }
    $candidates = @(
        "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe",
        "C:\Program Files (x86)\Oracle\VirtualBox\VBoxManage.exe"
    )
    if ($env:VBOX_MSI_INSTALL_PATH) {
        $candidates = @((Join-Path $env:VBOX_MSI_INSTALL_PATH "VBoxManage.exe")) + $candidates
    }
    foreach ($p in $candidates) {
        if (Test-Path $p) {
            return $p
        }
    }
    throw "VBoxManage.exe not found. Install Oracle VirtualBox or add it to PATH."
}

function Invoke-VBox {
    param(
        [string]$VBoxExe,
        [string[]]$VBoxArgs,
        [switch]$IgnoreError
    )
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $out = & $VBoxExe @VBoxArgs 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
    if (-not $IgnoreError -and $code -ne 0) {
        $text = ($out | Out-String).Trim()
        throw "VBoxManage failed (exit $code): $VBoxExe $($VBoxArgs -join ' ')`n$text"
    }
    return @{ Code = $code; Output = ($out | Out-String).Trim() }
}

function Get-VmState {
    param([string]$VBoxExe, [string]$Name)
    $res = Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("showvminfo", $Name, "--machinereadable") -IgnoreError
    if ($res.Code -ne 0) {
        return "missing"
    }
    foreach ($line in ($res.Output -split "`r?`n")) {
        if ($line -match '^VMState="([^"]+)"') {
            return $Matches[1]
        }
    }
    return "unknown"
}

function Remove-VmAndCloseMedium {
    param([string]$VBoxExe, [string]$Name, [string]$AbsVhd)
    $state = Get-VmState -VBoxExe $VBoxExe -Name $Name
    if ($state -ne "missing") {
        if ($state -eq "running" -or $state -eq "paused" -or $state -eq "starting") {
            Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("controlvm", $Name, "poweroff") -IgnoreError | Out-Null
            for ($i = 0; $i -lt 30; $i++) {
                Start-Sleep -Milliseconds 250
                $st = Get-VmState -VBoxExe $VBoxExe -Name $Name
                if ($st -eq "poweroff" -or $st -eq "aborted" -or $st -eq "missing") {
                    break
                }
            }
        }
        # Detach disk BEFORE unregistervm --delete so the external .vhd file is NEVER deleted!
        $detached = $false
        $normVhd = if ($AbsVhd) { $AbsVhd.Replace('\', '/').ToLowerInvariant() } else { "" }
        for ($attempt = 0; $attempt -lt 5; $attempt++) {
            $res = Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @(
                "storageattach", $Name,
                "--storagectl", "IDE",
                "--port", "0", "--device", "0",
                "--type", "hdd",
                "--medium", "none"
            ) -IgnoreError
            $info = Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("showvminfo", $Name, "--machinereadable") -IgnoreError
            $detachOk = ($res.Code -eq 0) -or ($res.Output -match 'No storage device attached')
            if ($detachOk -and $info.Code -eq 0) {
                $stillRefsVhd = $false
                if ($normVhd) {
                    $normOut = $info.Output.Replace('\', '/').ToLowerInvariant()
                    if ($normOut.Contains($normVhd)) {
                        $stillRefsVhd = $true
                    }
                }
                if ($info.Output -match '(?m)^"IDE-0-0"="[^"]+\.vhd"$') {
                    $stillRefsVhd = $true
                }
                if (-not $stillRefsVhd) {
                    $detached = $true
                    break
                }
            }
            Start-Sleep -Milliseconds 250
        }
        if ($detached) {
            Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("unregistervm", $Name, "--delete") -IgnoreError | Out-Null
        } else {
            Write-Warning "Failed to confirm VHD detach from VM '$Name'; unregistering WITHOUT --delete to protect '$AbsVhd'."
            Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("unregistervm", $Name) -IgnoreError | Out-Null
        }
    }
    if ($AbsVhd) {
        Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("closemedium", "disk", $AbsVhd) -IgnoreError | Out-Null
    }
}

function Resolve-OutPath {
    param([string]$PathStr)
    if ([string]::IsNullOrWhiteSpace($PathStr)) {
        return ""
    }
    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($PathStr)
    $dir = Split-Path -Parent $full
    if ($dir -and -not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    return $full
}

function Resolve-VhdPath {
    param([string]$PathStr)
    if (Test-Path $PathStr) {
        return (Resolve-Path $PathStr).Path
    }
    if (-not [System.IO.Path]::IsPathRooted($PathStr)) {
        $repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
        foreach ($base in @($repoRoot, $PSScriptRoot)) {
            $cand = Join-Path $base $PathStr
            if (Test-Path $cand) {
                return (Resolve-Path $cand).Path
            }
        }
    }
    throw "VHD image not found: $PathStr (cwd: $((Get-Location).Path)). Build it first with: bin\omg.exe tools\os\build_os.omg omgos"
}

$vbox = Find-VBoxManage
$absVhd = Resolve-VhdPath $VhdPath
$absSerial = Resolve-OutPath $SerialLog
$absShot = Resolve-OutPath $Screenshot

if ($absSerial -and (Test-Path $absSerial)) {
    Remove-Item -Path $absSerial -Force
}
if ($absShot -and (Test-Path $absShot)) {
    Remove-Item -Path $absShot -Force
}

# Clean any stale VM/medium registration first.
Remove-VmAndCloseMedium -VBoxExe $vbox -Name $VmName -AbsVhd $absVhd

# Create fresh 64-bit OMG-OS VM.
Invoke-VBox -VBoxExe $vbox -VBoxArgs @("createvm", "--name", $VmName, "--ostype", "Other_64", "--register") | Out-Null
$vmCreated = $true

try {
    $audioDriver = if ($Headless) { "null" } else { "default" }

    Invoke-VBox -VBoxExe $vbox -VBoxArgs @(
        "modifyvm", $VmName,
        "--memory", "128",
        "--vram", "16",
        "--graphicscontroller", "vboxvga",
        "--ioapic", "on",
        "--acpi", "on",
        "--rtcuseutc", "on",
        "--mouse", "ps2",
        "--keyboard", "ps2",
        "--audio-enabled", "on",
        "--audio-driver", $audioDriver,
        "--audio-controller", "sb16",
        "--audio-out", "on",
        "--boot1", "disk",
        "--boot2", "none",
        "--boot3", "none",
        "--boot4", "none"
    ) | Out-Null

    if ($absSerial) {
        Invoke-VBox -VBoxExe $vbox -VBoxArgs @(
            "modifyvm", $VmName,
            "--uart1", "0x3F8", "4",
            "--uartmode1", "file", $absSerial
        ) | Out-Null
    }

    Invoke-VBox -VBoxExe $vbox -VBoxArgs @("storagectl", $VmName, "--name", "IDE", "--add", "ide", "--controller", "PIIX4") | Out-Null
    Invoke-VBox -VBoxExe $vbox -VBoxArgs @(
        "storageattach", $VmName,
        "--storagectl", "IDE",
        "--port", "0", "--device", "0",
        "--type", "hdd",
        "--medium", $absVhd
    ) | Out-Null

    if (-not $Headless) {
        Write-Host "Starting VirtualBox GUI for '$VmName' ($absVhd)..."
        Invoke-VBox -VBoxExe $vbox -VBoxArgs @("startvm", $VmName, "--type", "gui") | Out-Null
        $vmCreated = $false   # Keep interactive VM alive!
        exit 0
    }

    Write-Host "Starting VirtualBox headless VM '$VmName' ($absVhd) for up to ${WaitSec}s..."
    Invoke-VBox -VBoxExe $vbox -VBoxArgs @("startvm", $VmName, "--type", "headless") | Out-Null

    $deadline = (Get-Date).AddSeconds($WaitSec)
    while ((Get-Date) -lt $deadline) {
        $st = Get-VmState -VBoxExe $vbox -Name $VmName
        if ($st -eq "poweroff" -or $st -eq "aborted") {
            Write-Host "VM '$VmName' exited cleanly (state=$st)."
            break
        }
        Start-Sleep -Milliseconds 300
    }

    $stateNow = Get-VmState -VBoxExe $vbox -Name $VmName
    if ($absShot -and $stateNow -eq "running") {
        Invoke-VBox -VBoxExe $vbox -VBoxArgs @("controlvm", $VmName, "screenshotpng", $absShot) | Out-Null
        Write-Host "Captured framebuffer screenshot: $absShot"
    } elseif ($absShot) {
        Write-Warning "Skipping screenshot because VM '$VmName' is in state '$stateNow'."
    }
} finally {
    if ($Headless -and $vmCreated) {
        Remove-VmAndCloseMedium -VBoxExe $vbox -Name $VmName -AbsVhd $absVhd
    }
}
