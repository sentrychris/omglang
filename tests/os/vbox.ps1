# Exercise the launcher even on Windows machines without VirtualBox.
# Replace discovery in memory. Never fall back to a real VBoxManage.
$ErrorActionPreference = 'Stop'
$source = Get-Content -LiteralPath "$PSScriptRoot/../../tools/os/run-vbox.ps1" -Raw
$find = '$vbox = Find-VBoxManage'
if (!$source.Contains($find)) { throw 'Cannot substitute the VirtualBox command' }
$launch = [scriptblock]::Create($source.Replace($find, '$vbox = "Invoke-FakeVBox"'))

function Invoke-FakeVBox {
    $global:LASTEXITCODE = 0
    $op = $args[0]
    if ($op -eq 'showvminfo') {
        if (!$vm.state) { $global:LASTEXITCODE = 1; return }
        if ($vm.id -and $args[1] -ne $vm.id.ToString()) { $vm.wrong = $op }
        'VMState="{0}"' -f $vm.state
        if ($vm.attached) {
            '"IDE-0-0"="C:\\a folder\\disk.vhd"'
            '"IDE-ImageUUID-0-0"="{0}"' -f $diskId
        } else { '"IDE-0-0"="none"' }
        'audio="null"'
        return
    }
    if ($op -eq 'list' -and $args[1] -eq 'hdds') {
        if ($case -eq 'registered') { "UUID:           $diskId" }
        return
    }
    $vm.actions += $op
    if ($op -eq 'createvm') {
        $vm.id = $args[[array]::IndexOf($args, '--uuid') + 1] -as [guid]
        # Another process got the name between showvminfo and createvm.
        if ($case -eq 'race') {
            $vm.state = 'running'
            $global:LASTEXITCODE = 1
        }
        else { $vm.state = 'poweroff' }
    } elseif ($op -eq 'closemedium') {
        if ($case -ne 'boot' -or $args[2] -ne $diskId) { $vm.wrong = $op }
    } elseif (!$vm.id -or $args[1] -ne $vm.id.ToString()) {
        $vm.wrong = $op
    } elseif ($op -eq 'modifyvm' -and $case -eq 'setup') {
        $global:LASTEXITCODE = 1
    } elseif ($op -eq 'startvm') {
        if (!$vm.attached) { $vm.wrong = 'startvm without a disk' }
        $vm.state = 'running'
    } elseif ($op -eq 'controlvm' -and $args[2] -eq 'poweroff') {
        $vm.state = 'poweroff'
    } elseif ($op -eq 'storageattach') {
        $vm.attached = $case -eq 'stuck' -or $args[-1] -ne 'none'
    } elseif ($op -eq 'unregistervm') {
        if ($vm.state -eq 'running' -or ($vm.attached -eq ($args -contains '--delete'))) {
            $vm.wrong = 'unregistervm with the wrong power state or delete flag'
        }
    }
}

$diskId = [guid]::NewGuid().ToString()
$disk, $log, $png = 1..3 | ForEach-Object { [IO.Path]::GetTempFileName() }
try {
    foreach ($case in 'running', 'poweroff', 'disk-log', 'disk-shot', 'exists', 'race', 'setup', 'boot', 'registered', 'stuck') {
        $boot = $case -in 'boot', 'registered', 'stuck'
        $vm = @{ actions = @(); state = ''; attached = $false; id = $null }
        if ($case -in 'running', 'poweroff') { $vm.state = $case }
        $options = @{ VhdPath = $disk; VmName = 'OMG test'; Headless = $true; WaitSec = 0
                      SerialLog = "$log.new"; Screenshot = "$png.new" }
        if ($case -eq 'exists') { $options.SerialLog = $log; $options.Screenshot = $png }
        if ($case -eq 'disk-log') { $options.SerialLog = $disk }
        if ($case -eq 'disk-shot') { $options.Screenshot = $disk }
        $failure = $null
        try { & $launch @options } catch { $failure = $_ }
        if ($vm.wrong) { throw "$case targeted the wrong VM or disk with $($vm.wrong)" }
        if ($boot -ne ($null -eq $failure)) { throw "Unexpected result for $case ($failure)" }
        if (!(Test-Path -LiteralPath $disk)) { throw "$case lost the disk" }
        if ($case -eq 'setup' -or $boot) {
            if (!$vm.id -or $vm.actions -notcontains 'unregistervm' -or
                $vm.actions -notcontains 'modifyvm' -or
                ($boot -ne ($vm.actions -contains 'startvm')) -or
                (($case -eq 'boot') -ne ($vm.actions -contains 'closemedium'))) {
                throw "Unexpected VM lifetime for $case ($($vm.actions))"
            }
        } else {
            $expected = if ($case -eq 'race') { 'createvm' } else { '' }
            if (($vm.actions -join ' ') -ne $expected -or
                !(Test-Path -LiteralPath $log) -or !(Test-Path -LiteralPath $png)) {
                throw "$case changed a VM or its files ($($vm.actions))"
            }
        }
    }
} finally {
    Remove-Item -LiteralPath $disk, $log, $png -ErrorAction SilentlyContinue
}
