# Writes the first card of OMG OS for the RG35XXSP.
#
#   powershell -ExecutionPolicy Bypass -File write-card.ps1 -Check   looks, changes nothing
#   powershell -ExecutionPolicy Bypass -File write-card.ps1          asks Windows for a Yes, then writes
#
# It writes to one disk only: the micro SD card that was looked at on
# 2026-12-25, in I:\, empty. Everything it knows about that card has to be
# right, and is looked at again just before the first write.
param([switch]$Check, [switch]$Elevated)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$image = Join-Path $here 'card.img'
$log = Join-Path $here 'write-card.log'
$started = Join-Path $here 'started.txt'                # which card was cleared, and when
$wantHash = '6b09706ea38f9a250eb7a9a5a15d1243a3b9cf70c6c079b99d1348696366e37d'
$wantSize = [int64]62534975488
$wantName = 'Generic MassStorageClass'
$wantGuid = '{cee81d24-1edd-4008-8598-c03e12073324}'   # its one empty partition
$ourSignature = 0x53474D4F                              # a card written by this script

function Say($t) { $l = "$(Get-Date -Format HH:mm:ss) $t"; Write-Host $l; Add-Content -Path $log -Value $l }
function Stop-Here($t) { Say "STOPPED, nothing written: $t"; exit 2 }

function Get-Id($d) { "$($d.UniqueId)|$($d.SerialNumber)|$($d.Path)" }

# The card that a try of the last day has cleared and not finished.
function Test-Started($d) {
    if (-not (Test-Path -LiteralPath $started)) { return $false }
    $was = @(Get-Content -LiteralPath $started)
    if ($was.Count -ne 2 -or $was[0] -ne (Get-Id $d)) { return $false }
    $age = (Get-Date).ToUniversalTime().Ticks - [int64]$was[1]
    return $age -ge 0 -and $age -lt [TimeSpan]::TicksPerDay
}

function Find-Card {
    $all = @(Get-Disk | Where-Object { $_.BusType -eq 'USB' -and $_.Size -eq $wantSize -and $_.FriendlyName -eq $wantName })
    if ($all.Count -ne 1) { Stop-Here "expected exactly one such card, found $($all.Count)" }
    $d = $all[0]
    if ($d.IsBoot -or $d.IsSystem) { Stop-Here "disk $($d.Number) belongs to Windows" }
    if ($d.IsReadOnly) { Stop-Here "disk $($d.Number) is write-protected" }
    if ($d.PartitionStyle -eq 'RAW') {
        if (-not (Test-Started $d)) { Stop-Here "disk $($d.Number) has no partitions, and no try of the last day has cleared it" }
        Say "disk $($d.Number) was cleared by an earlier try"
        return $d
    }
    # What cannot be read is not empty: any error stops here.
    try { $parts = @(Get-Partition -DiskNumber $d.Number -ErrorAction Stop) }
    catch { Stop-Here "disk $($d.Number) does not say what is on it: $($_.Exception.Message)" }
    if ($d.PartitionStyle -eq 'MBR' -and $d.Signature -eq $ourSignature) {
        Say "disk $($d.Number) already has our card on it"
        if ($parts.Count -ne 1) { Stop-Here "it has $($parts.Count) partitions instead of one" }
        $letter = "$($parts[0].DriveLetter)"
        if ($letter -notmatch '^[A-Z]$') { Stop-Here 'it has no drive letter, so nobody can see if there are games on it' }
        $root = "${letter}:\"
        try {
            $top = @(Get-ChildItem -LiteralPath $root -Force -ErrorAction Stop)
            if ($top.Name -notcontains 'omgos') { Stop-Here "$root does not look like our card" }
            foreach ($dir in $top | Where-Object { $_.Name -in 'Roms', 'save', 'bios' }) {
                $mine = @(Get-ChildItem -LiteralPath $dir.FullName -Recurse -File -Force -ErrorAction Stop)
                if ($mine.Count -ne 0) { Stop-Here "there are games or saves in $($dir.Name) now; copy them away first" }
            }
        } catch { Stop-Here "$root cannot be read: $($_.Exception.Message)" }
    } else {
        $data = @($parts | Where-Object { $_.Type -ne 'Reserved' })
        if ($data.Count -ne 1 -or "$($data[0].Guid)" -ne $wantGuid) { Stop-Here "disk $($d.Number) is not the empty card from before" }
        $letter = $data[0].DriveLetter
        if ("$letter" -ne 'I') { Stop-Here "the card is not I: but '$letter'" }
        try { $files = @(Get-ChildItem -LiteralPath 'I:\' -Force -ErrorAction Stop | Where-Object { $_.Name -ne 'System Volume Information' -and $_.Name -ne '$RECYCLE.BIN' }) }
        catch { Stop-Here "I:\ cannot be read: $($_.Exception.Message)" }
        if ($files.Count -ne 0) { Stop-Here "there are files on the card now: $($files.Name -join ', ')" }
    }
    return $d
}

if (-not $Elevated) { Set-Content -Path $log -Value "write-card $(Get-Date)" }
$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $image).Hash.ToLower()
if ($hash -ne $wantHash) { Stop-Here "card.img is damaged ($hash)" }
$disk = Find-Card
Say "card: disk $($disk.Number), $($disk.FriendlyName), $($disk.Size) bytes; image is whole"
if ($Check) { Say 'CHECKED, nothing written'; exit 0 }

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    Say 'asking Windows for administrator rights'
    try {
        $p = Start-Process powershell.exe -Verb RunAs -PassThru -Wait -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$($MyInvocation.MyCommand.Path)`"", '-Elevated')
    } catch { Stop-Here "no administrator rights: $($_.Exception.Message)" }
    Get-Content -Path $log -Tail 12
    exit $p.ExitCode
}

try {
    Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
public static class RawDisk {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern SafeFileHandle CreateFile(string name, uint access, uint share, IntPtr sec, uint how, uint flags, IntPtr template);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool SetFilePointerEx(SafeFileHandle h, long to, out long now, uint from);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool WriteFile(SafeFileHandle h, byte[] b, uint n, out uint done, IntPtr o);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool ReadFile(SafeFileHandle h, byte[] b, uint n, out uint done, IntPtr o);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool FlushFileBuffers(SafeFileHandle h);
    static Exception Bad(string what, long at) { return new IOException(what + " at " + at + ": Windows error " + Marshal.GetLastWin32Error()); }
    public static SafeFileHandle Open(int number, bool write) {
        SafeFileHandle h = CreateFile("\\\\.\\PhysicalDrive" + number, write ? 0xC0000000u : 0x80000000u, 3, IntPtr.Zero, 3, 0x80000000u, IntPtr.Zero);
        if (h.IsInvalid) throw Bad("open", number);
        return h;
    }
    static void Go(SafeFileHandle h, long at) { long now; if (!SetFilePointerEx(h, at, out now, 0) || now != at) throw Bad("seek", at); }
    public static void Write(SafeFileHandle h, long at, byte[] b, int n) {
        uint done; Go(h, at);
        if (!WriteFile(h, b, (uint)n, out done, IntPtr.Zero) || done != n) throw Bad("write", at);
    }
    public static void Read(SafeFileHandle h, long at, byte[] b, int n) {
        uint done; Go(h, at);
        if (!ReadFile(h, b, (uint)n, out done, IntPtr.Zero) || done != n) throw Bad("read", at);
    }
    public static void Flush(SafeFileHandle h) { FlushFileBuffers(h); }
}
'@
    $MB = 1048576
    $disk = Find-Card                       # again, just before the first write
    $n = [int]$disk.Number
    $id = Get-Id $disk
    Set-Content -LiteralPath $started -Value $id, (Get-Date).ToUniversalTime().Ticks
    Say "clearing disk $n"
    if ($disk.PartitionStyle -ne 'RAW') {
        try { Clear-Disk -Number $n -RemoveData -RemoveOEM -Confirm:$false }
        catch {
            Say "Clear-Disk: $($_.Exception.Message); removing the partitions one by one"
            Get-Partition -DiskNumber $n | ForEach-Object { Remove-Partition -InputObject $_ -Confirm:$false }
        }
    }
    $again = Get-Disk -Number $n
    if ($again.Size -ne $wantSize -or $again.BusType -ne 'USB' -or $again.FriendlyName -ne $wantName -or (Get-Id $again) -ne $id) { throw "disk $n is another one now" }

    $in = [IO.File]::OpenRead($image)
    $len = $in.Length
    if ($len % $MB -ne 0) { throw 'the image is not in whole MiB' }
    $b = New-Object byte[] $MB
    $h = [RawDisk]::Open($n, $true)
    try {
        Say "writing $($len / $MB) MiB"
        for ($at = [int64]$MB; $at -lt $len; $at += $MB) {     # the partition table comes last
            $in.Position = $at
            $got = 0; while ($got -lt $MB) { $got += $in.Read($b, $got, $MB - $got) }
            [RawDisk]::Write($h, $at, $b, $MB)
        }
        $zero = New-Object byte[] $MB
        $end = $wantSize - ($wantSize % $MB)
        [RawDisk]::Write($h, $end - $MB, $zero, $MB)           # the old table's copy at the end
        if ($wantSize -gt $end) { [RawDisk]::Write($h, $end, $zero, [int]($wantSize - $end)) }
        $in.Position = 0
        $got = 0; while ($got -lt $MB) { $got += $in.Read($b, $got, $MB - $got) }
        [RawDisk]::Write($h, 0, $b, $MB)
        [RawDisk]::Flush($h)
    } finally { $h.Close(); $in.Close() }

    Say 'reading it back'
    $sha = [Security.Cryptography.SHA256]::Create()
    $h = [RawDisk]::Open($n, $false)
    try {
        for ($at = [int64]0; $at -lt $len; $at += $MB) {
            [RawDisk]::Read($h, $at, $b, $MB)
            [void]$sha.TransformBlock($b, 0, $MB, $null, 0)
        }
    } finally { $h.Close() }
    [void]$sha.TransformFinalBlock((New-Object byte[] 0), 0, 0)
    $back = ([BitConverter]::ToString($sha.Hash) -replace '-', '').ToLower()
    if ($back -ne $wantHash) { throw "the card reads back differently: $back" }
    Say 'WRITTEN, and the card reads back the same'
    Remove-Item -LiteralPath $started

    Update-Disk -Number $n
    Start-Sleep -Seconds 4
    $p = Get-Partition -DiskNumber $n | Select-Object -First 1
    if ("$($p.DriveLetter)" -notmatch '[A-Z]') { Set-Partition -InputObject $p -NewDriveLetter I; Start-Sleep -Seconds 2; $p = Get-Partition -DiskNumber $n | Select-Object -First 1 }
    $root = "$($p.DriveLetter):\"
    Say "Windows shows it as $root with: $((Get-ChildItem -LiteralPath $root -Force | Where-Object { $_.Name -ne 'System Volume Information' }).Name -join ', ')"
    exit 0
} catch {
    Say "FAILED: $($_.Exception.Message)"
    exit 3
}
