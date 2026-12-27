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

function Remove-LaunchVm {
    param([string]$VBoxExe, [string]$Uuid, $PreviousDisks)
    $state = Get-VmState -VBoxExe $VBoxExe -Name $Uuid
    if ($state -ne "missing") {
        if ($state -eq "running" -or $state -eq "paused" -or $state -eq "starting") {
            Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("controlvm", $Uuid, "poweroff") -IgnoreError | Out-Null
            for ($i = 0; $i -lt 30; $i++) {
                Start-Sleep -Milliseconds 250
                $st = Get-VmState -VBoxExe $VBoxExe -Name $Uuid
                if ($st -eq "poweroff" -or $st -eq "aborted" -or $st -eq "missing") {
                    break
                }
            }
        }
        # Only delete a VM if we know its disk is detached. Machine-readable
        # paths have escaped backslashes. Check the slot and UUID directly.
        $detached = $null -eq $PreviousDisks
        $newDisk = $null
        if (!$detached) {
            $info = Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("showvminfo", $Uuid, "--machinereadable") -IgnoreError
            if ($info.Code -eq 0 -and $info.Output -match '(?m)^"IDE-ImageUUID-0-0"="([0-9a-f-]{36})"\r?$') {
                $diskId = $Matches[1]
                if ($PreviousDisks.Output -notmatch [regex]::Escape($diskId)) {
                    $newDisk = $diskId
                }
            }
            for ($attempt = 0; $attempt -lt 5; $attempt++) {
                Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @(
                    "storageattach", $Uuid, "--storagectl", "IDE", "--port", "0",
                    "--device", "0", "--type", "hdd", "--medium", "none"
                ) -IgnoreError | Out-Null
                $info = Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("showvminfo", $Uuid, "--machinereadable") -IgnoreError
                if ($info.Code -eq 0 -and $info.Output -match '(?m)^"IDE-0-0"="none"\r?$' -and
                    $info.Output -notmatch '-ImageUUID-') {
                    $detached = $true
                    break
                }
                Start-Sleep -Milliseconds 250
            }
        }
        if ($detached) {
            Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("unregistervm", $Uuid, "--delete") | Out-Null
            if ($newDisk) {
                Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("closemedium", "disk", $newDisk) -IgnoreError | Out-Null
            }
        } else {
            Write-Warning "Cannot confirm that the disk was detached. Keeping the files for VM '$Uuid'."
            Invoke-VBox -VBoxExe $VBoxExe -VBoxArgs @("unregistervm", $Uuid) | Out-Null
        }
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
    if (Test-Path -LiteralPath $PathStr -PathType Leaf) {
        return (Resolve-Path -LiteralPath $PathStr).Path
    }
    if (-not [System.IO.Path]::IsPathRooted($PathStr)) {
        $repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
        foreach ($base in @($repoRoot, $PSScriptRoot)) {
            $cand = Join-Path $base $PathStr
            if (Test-Path -LiteralPath $cand -PathType Leaf) {
                return (Resolve-Path -LiteralPath $cand).Path
            }
        }
    }
    throw "VHD image not found: $PathStr (cwd: $((Get-Location).Path)). Build it first with: bin\omg.exe tools\os\build_os.omg omgos"
}

$vbox = Find-VBoxManage
$absVhd = Resolve-VhdPath $VhdPath
$vmId = [guid]::NewGuid().ToString()
# An interactive VM is kept after the launcher exits. Its name alone
# never gives a later invocation permission to stop or replace it.
if ($Headless -and !$PSBoundParameters.ContainsKey("VmName")) {
    $VmName = "OMG-OS-Test-$vmId"
}
if ((Get-VmState -VBoxExe $vbox -Name $VmName) -ne "missing") {
    throw "VirtualBox already has a VM named '$VmName'. Start it in VirtualBox Manager or choose a different -VmName."
}
$absSerial = Resolve-OutPath $SerialLog
$absShot = Resolve-OutPath $Screenshot
if ($absShot -and $absSerial -eq $absShot) {
    throw "Use different paths for the serial log and screenshot."
}
foreach ($path in @($absSerial, $absShot)) {
    if ($path -and (Test-Path -LiteralPath $path)) {
        throw "Output already exists. Choose an unused path instead of '$path'."
    }
}

# Only a successful create gives us a VM to clean up. Use its UUID even
# if the name changes or another VM gets the same name in the meantime.
Invoke-VBox -VBoxExe $vbox -VBoxArgs @("createvm", "--name", $VmName, "--uuid", $vmId, "--ostype", "Other_64", "--register") | Out-Null
$keepVm = $false
$previousDisks = $null

try {
    $audioDriver = if ($Headless) { "null" } else { "default" }

    Invoke-VBox -VBoxExe $vbox -VBoxArgs @(
        "modifyvm", $vmId,
        "--memory", "512",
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
            "modifyvm", $vmId,
            "--uart1", "0x3F8", "4",
            "--uartmode1", "file", $absSerial
        ) | Out-Null
    }

    Invoke-VBox -VBoxExe $vbox -VBoxArgs @("storagectl", $vmId, "--name", "IDE", "--add", "ide", "--controller", "PIIX4") | Out-Null
    # A failed command may already have attached the disk. Remember which
    # disks were registered before it so cleanup leaves those alone.
    $previousDisks = Invoke-VBox -VBoxExe $vbox -VBoxArgs @("list", "hdds")
    Invoke-VBox -VBoxExe $vbox -VBoxArgs @(
        "storageattach", $vmId,
        "--storagectl", "IDE",
        "--port", "0", "--device", "0",
        "--type", "hdd",
        "--medium", $absVhd
    ) | Out-Null

    if (-not $Headless) {
        Write-Host "Starting VirtualBox GUI for '$VmName' ($absVhd)..."
        Invoke-VBox -VBoxExe $vbox -VBoxArgs @("startvm", $vmId, "--type", "gui") | Out-Null
        $keepVm = $true
        exit 0
    }

    Write-Host "Starting VirtualBox headless VM '$VmName' ($absVhd) for up to ${WaitSec}s..."
    Invoke-VBox -VBoxExe $vbox -VBoxArgs @("startvm", $vmId, "--type", "headless") | Out-Null

    $deadline = (Get-Date).AddSeconds($WaitSec)
    while ((Get-Date) -lt $deadline) {
        $st = Get-VmState -VBoxExe $vbox -Name $vmId
        if ($st -eq "poweroff" -or $st -eq "aborted") {
            Write-Host "VM '$VmName' exited cleanly (state=$st)."
            break
        }
        Start-Sleep -Milliseconds 300
    }

    $stateNow = Get-VmState -VBoxExe $vbox -Name $vmId
    if ($absShot -and $stateNow -eq "running") {
        Invoke-VBox -VBoxExe $vbox -VBoxArgs @("controlvm", $vmId, "screenshotpng", $absShot) | Out-Null
        Write-Host "Captured framebuffer screenshot: $absShot"
    } elseif ($absShot) {
        Write-Warning "Skipping screenshot because VM '$VmName' is in state '$stateNow'."
    }
} finally {
    if (!$keepVm) {
        Remove-LaunchVm -VBoxExe $vbox -Uuid $vmId -PreviousDisks $previousDisks
    }
}
