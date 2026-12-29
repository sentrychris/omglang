# tests/foreign/windows.ps1: whether Windows finds nothing wrong with an NTFS that we have changed.
#
#   pwsh tests/foreign/windows.ps1 PROGRAM DIR SEEDS ROUNDS [KEEP] [-Locked]
#   pwsh tests/foreign/windows.ps1 PROGRAM DIR -Packed
#
# PROGRAM is tests/foreign/ntfs_test.omg, DIR an empty directory. Windows makes disks as files and puts
# something of everything on them. Then PROGRAM changes them at random, Windows' own chkdsk looks at
# each, every file has to be the same for Windows, Windows changes something itself, and PROGRAM
# looks for what is wrong. Needs an administrator. Uses the letter X. Prints a line for each, and what
# went wrong. With KEEP, disks that were wrong are copied to that directory. With -Locked Windows encrypts
# them first (BitLocker, in four ways). GitHub's Windows Server 2025 and Windows 11 can do that.
#
# With -Packed nothing is changed. Windows packs files in the way of its own programs, about 1.5 GB of those
# and one file of more than 4 GiB, and PROGRAM has to read the same. DIR/packed.img is a small disk with
# such files, of which tests/foreign/disks has a copy, and DIR/packed.txt what Windows says is on it.

param($program, $dir, [int]$seeds, [int]$rounds, $keep = "", [switch]$Locked, [switch]$Packed)

$ErrorActionPreference = "Continue"
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type @"
public static class Sum { public static string Of(string p) {
  uint s = 0; long all = 0; int n; byte[] b = new byte[1 << 20];
  using (var f = System.IO.File.OpenRead(p)) while ((n = f.Read(b, 0, b.Length)) > 0) { all += n; for (int i = 0; i < n; i++) s = unchecked(s * 31 + b[i]); }
  return all + " " + s; } }
"@
$script:wrong = 0
function Wrong($what, $more) {
  "WRONG: $what"
  $more | Select-Object -Last 40
  $script:wrong += 1
  if ($keep -ne "" -and (Test-Path "$dir\before.vhd")) { Copy-Item "$dir\before.vhd" "$keep\$($what -replace '[^a-z0-9]+', '-').vhd" }
}
function Part($text) {
  $text | Set-Content -Encoding ascii "$dir\part.txt"
  $said = diskpart /s "$dir\part.txt"
  if ($LASTEXITCODE -ne 0) { Wrong "diskpart" $said }
}
function Make($disk, $mb, $unit) {
  Part "create vdisk file=$disk maximum=$mb type=fixed`nselect vdisk file=$disk`nattach vdisk`ncreate partition primary`nformat fs=ntfs label=Test unit=$unit quick`nassign letter=X"
  Overlay
}
# What packs files as Windows' own programs, and shows them, is a filter above NTFS. On Windows Server it
# looks at no disk but the first until somebody says so. Without it such files are zeros.
function Overlay() { if (-not (fltmc instances -v X: | Select-String "Wof")) { fltmc attach Wof X: | Out-Null } }
# Now and then diskpart says "already detached" of a disk that still has its letter: its service has
# just started and does not know of it yet. So the file says when it is over: nobody else has it open.
function Detach($disk) {
  "select vdisk file=$disk`ndetach vdisk" | Set-Content -Encoding ascii "$dir\part.txt"
  $said = diskpart /s "$dir\part.txt"
  foreach ($i in 1..60) {
    try { [IO.File]::Open($disk, "Open", "ReadWrite", "None").Close(); return } catch { }
    if ($i % 5 -eq 0) { Dismount-DiskImage -ImagePath $disk -ErrorAction SilentlyContinue | Out-Null }
    Start-Sleep -Milliseconds 500
  }
  Wrong "detaching" $said
}
function Attach($disk) {
  Part "select vdisk file=$disk`nattach vdisk`nselect partition 1`nassign letter=X"
  Open
  foreach ($i in 1..50) { if (Test-Path X:\) { break }; Start-Sleep -Milliseconds 200 }
  Overlay
}

# Windows encrypts it, all or only what is in use, and is asked for its password whenever it comes back.
$secret = "Correct horse 7"
$typed = ConvertTo-SecureString $secret -AsPlainText -Force
function Lock($method, $all) {
  if ($all) { Enable-BitLocker X: -EncryptionMethod $method -PasswordProtector -Password $typed -WarningAction SilentlyContinue | Out-Null }
  else { Enable-BitLocker X: -EncryptionMethod $method -UsedSpaceOnly -PasswordProtector -Password $typed -WarningAction SilentlyContinue | Out-Null }
  foreach ($i in 1..600) { if ((Get-BitLockerVolume X:).VolumeStatus -eq "FullyEncrypted") { return }; Start-Sleep -Milliseconds 500 }
  Wrong "encrypting" (manage-bde -status X:)
}
function Open() {
  if (-not $Locked) { return }
  foreach ($i in 1..50) {
    $v = Get-BitLockerVolume X: -ErrorAction SilentlyContinue
    if ($v -and $v.LockStatus -eq "Unlocked") { return }
    Unlock-BitLocker X: -Password $typed -ErrorAction SilentlyContinue | Out-Null
    Start-Sleep -Milliseconds 200
  }
  Wrong "unlocking" (manage-bde -status X:)
}
# How PROGRAM is told that.
$key = if ($Locked) { "#$secret" } else { "" }

# The ways in which Windows packs its own programs ("Compact OS").
$ways = "xpress4k", "xpress8k", "xpress16k", "lzx"

# Something of everything that NTFS has.
function Fill() {
  New-Item -ItemType Directory X:\dir | Out-Null
  Set-Content X:\small.txt "hello"
  [IO.File]::WriteAllBytes("X:\big.bin", [byte[]]::new(300000))
  1..300 | ForEach-Object { Set-Content "X:\dir\file number $_.txt" "$_" }
  1..300 | Where-Object { $_ % 3 -eq 0 } | ForEach-Object { Remove-Item "X:\dir\file number $_.txt" }
  New-Item -ItemType Directory X:\mine | Out-Null
  icacls X:\mine /inheritance:r /grant:r "${env:USERNAME}:(OI)(CI)F" | Out-Null
  Set-Content X:\mine\secret.txt "x"
  Set-Content X:\packed.txt ("abc" * 50000)
  compact /c X:\packed.txt | Out-Null
  $s = [IO.File]::Create("X:\sparse.bin"); $s.Close()
  fsutil sparse setflag X:\sparse.bin | Out-Null
  $s = [IO.File]::OpenWrite("X:\sparse.bin"); $s.SetLength(5000000); $s.Position = 3000000; $s.Write([byte[]](1,2,3,4), 0, 4); $s.Close()
  $s = [IO.File]::OpenWrite("X:\grown.bin"); $s.SetLength(500000); $s.Close()
  New-Item -ItemType Directory X:\programs | Out-Null
  foreach ($how in $ways) {
    Copy-Item "$env:windir\System32\notepad.exe" "X:\programs\$how.exe"
    foreach ($n in 1, 20, 300, 9000) { Set-Content "X:\programs\$how $n.txt" (1..(2000 + $n) | ForEach-Object { "$_ $($_ * 7919 % 10007)" }) }
    compact /c /exe:$how "X:\programs\$how*" | Out-Null
  }
  cmd /c mklink /H X:\dir\hard.txt X:\small.txt | Out-Null
  Set-Content X:\small.txt -Stream beside "in a stream"
  fsutil objectid create X:\small.txt | Out-Null
  fsutil usn createjournal m=1048576 a=65536 X: | Out-Null
}

# What Windows keeps for itself is none of our business. The size that it lists for a second name of a
# file can be an old one, so this reads them.
$own = '^/(System Volume Information|\$RECYCLE\.BIN)( |/)'
function Tree() {
  Get-ChildItem -LiteralPath X:\ -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object {
    $p = $_.FullName.Substring(2).Replace("\", "/")
    if ("$p " -notmatch $own) { if ($_.PSIsContainer) { "$p dir 0 0" } else { "$p file $([Sum]::Of($_.FullName))" } }
  }
}
function Ours($disk) {
  cmd /c "$program tree ""$disk$key"" > $dir\tree.txt"
  [Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes("$dir\tree.txt")).Split("`n") | ForEach-Object { $_.TrimEnd("`r") } | Where-Object { $_ -ne "" -and $_ -notmatch $own }
}

# Windows uses what we have made: names in our directories, the longer ones of our files, and the rest.
function Change($seed) {
  $random = [Random]::new($seed)
  $dirs = @("X:\") + @(Get-ChildItem -LiteralPath X:\ -Recurse -Directory -ErrorAction SilentlyContinue | Where-Object { $_.FullName.Length -lt 150 } | ForEach-Object { $_.FullName })
  1..150 | ForEach-Object { [IO.File]::WriteAllBytes((Join-Path $dirs[$random.Next($dirs.Count)] "by windows $_.txt"), [byte[]]::new($random.Next(3000))) }
  $files = @(Get-ChildItem -LiteralPath X:\ -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName.Length -lt 200 })
  foreach ($f in $files) {
    switch ($random.Next(8)) {
      0 { Remove-Item -LiteralPath $f.FullName -Force }
      1 { [IO.File]::Move($f.FullName, (Join-Path $dirs[$random.Next($dirs.Count)] "moved $($random.Next(1000000))")) }
      2 { [IO.File]::AppendAllText($f.FullName, "w" * $random.Next(9000)) }
    }
  }
}

function AllWays($disk) {
  $said = & $program ways "$disk$key"
  if (($said -split ", ").Count -ne 4) { Wrong "Windows has not packed files in all four ways" $said }
}
function Same($name, $disk) {
  $theirs = Tree | Sort-Object -CaseSensitive
  Detach $disk
  $different = Compare-Object -CaseSensitive $theirs (Ours $disk | Sort-Object -CaseSensitive)
  if ($different) { Wrong "$name files" ($different | ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" }) }
  AllWays $disk
  "$name`: $($theirs.Count) things. Packed: $(& $program ways $disk)"
  $theirs | Set-Content -Encoding utf8NoBOM "$dir\$name.txt"
}
if ($Packed) {
  # Bytes that are the same at every try, and of many kinds: a program (ours), text, numbers, few letters, what
  # cannot get smaller, some of each in one piece, and calls to everywhere.
  $random = [Random]::new(7)
  $code = [IO.File]::ReadAllBytes("$PSScriptRoot\..\..\bin\omg.exe")[4096..600000]
  $text = [IO.File]::ReadAllBytes("$PSScriptRoot\..\..\docs\agents\language.md")
  function Some($kind, $n) {
    $b = [byte[]]::new($n)
    switch ($kind) {
      0 { [Array]::Copy($code, $random.Next($code.Count - $n), $b, 0, $n) }
      1 { [Array]::Copy($text, $random.Next($text.Count - $n), $b, 0, $n) }
      2 { $random.NextBytes($b) }
      3 { foreach ($i in 0..($n - 1)) { $b[$i] = 97 + $random.Next(2) } }
      4 { foreach ($i in 0..($n - 1)) { $b[$i] = if ($i % 6 -eq 0) { 0xE8 } elseif ($i % 6 -eq 4) { @(0, 0xFF)[$random.Next(2)] } else { $random.Next(256) } } }
      5 { foreach ($i in 0..($n - 1)) { $b[$i] = ($i * $i) % 251 } }
    }
    , $b
  }
  Make "$dir\packed.vhd" 24 4096
  foreach ($how in $ways) {
    New-Item -ItemType Directory "X:\$how" | Out-Null
    foreach ($n in 0..7) {
      $file = [IO.File]::Create("X:\$how\$n")
      # The first ones end where a piece does.
      $left = if ($n -le 1) { 32768 * ($n + 1) } else { $random.Next(5000, 30000) }
      while ($left -gt 0) {
        $kind = @(0, 1, 3, 4, 5, $random.Next(6), $random.Next(6), $random.Next(6))[$n]
        $take = [Math]::Min($left, $random.Next(200, ($kind -eq 2 ? 1500 : 9000)))
        $file.Write((Some $kind $take), 0, $take)
        $left -= $take
      }
      $file.Close()
    }
    [IO.File]::WriteAllBytes("X:\$how\zeros", [byte[]]::new(100000))
    compact /c /exe:$how "X:\$how\*" | Out-Null
  }
  Same "packed" "$dir\packed.vhd"
  # Only the partition, as other disks in tests/foreign/disks.
  $b = [IO.File]::ReadAllBytes("$dir\packed.vhd")
  $from = [BitConverter]::ToUInt32($b, 454) * 512
  $image = [IO.File]::Create("$dir\packed.img")
  $image.Write($b, $from, [BitConverter]::ToUInt32($b, 458) * 512)
  $image.Close()

  Make "$dir\many.vhd" 9000 4096
  $files = @(Get-ChildItem "$env:windir\System32" -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 60MB })
  $i = 0
  foreach ($how in $ways) { New-Item -ItemType Directory "X:\$how" | Out-Null }
  foreach ($f in $files) { Copy-Item -LiteralPath $f.FullName "X:\$($ways[$i++ % 4])\" -ErrorAction SilentlyContinue }
  foreach ($how in $ways) { compact /c /q /exe:$how "X:\$how\*" | Out-Null }
  $large = [IO.File]::Create("X:\large")
  $some = Some 0 500000
  foreach ($k in 0..9000) { $some[$k % 500000] = $k % 256; $large.Write($some, 0, 500000) }
  $large.Close()
  compact /c /exe:xpress16k X:\large | Out-Null
  $said = compact X:\large | Out-String
  if ($said -notmatch "\b1 are compressed") { Wrong "the large file is not packed" $said }
  Same "many" "$dir\many.vhd"
  "wrong: $script:wrong"
  exit $script:wrong
}

$kinds = if ($Locked) {
  @(@("XTS", 70, 4096, "XtsAes128", $false), @("XTS-256", 100, 512, "XtsAes256", $true), @("CBC", 200, 65536, "Aes128", $false), @("CBC-256", 70, 4096, "Aes256", $true))
} else { @(@("4K", 64, 4096), @("512", 48, 512), @("64K", 200, 65536)) }
foreach ($kind in $kinds) {
  $disk = "$dir\$($kind[0]).vhd"
  Remove-Item "$dir\before.vhd" -ErrorAction SilentlyContinue
  Make $disk $kind[1] $kind[2]
  Fill
  if ($Locked) { Lock $kind[3] $kind[4] }
  Detach $disk
  AllWays $disk
  Copy-Item $disk "$dir\first.vhd"
  foreach ($seed in 1..$seeds) {
    if ($seed % 4 -eq 1) { Copy-Item "$dir\first.vhd" $disk }
    $name = "$($kind[0]) seed $seed"
    Copy-Item $disk "$dir\before.vhd"
    $said = & $program random "$disk$key" $seed $rounds
    if ($LASTEXITCODE -ne 0) { Wrong "$name changes" $said }
    Copy-Item $disk "$dir\before.vhd"
    $ours = Ours $disk | Sort-Object -CaseSensitive
    Attach $disk
    # /f looks at a disk that nobody uses. Otherwise what Windows does meanwhile can look like damage.
    $check = chkdsk X: /f /x
    if ($LASTEXITCODE -ne 0) {
      Wrong "$name chkdsk $LASTEXITCODE" ($check | Where-Object { $_ -notmatch "Progress|Phase| processed\.|^ *$" })
      Detach $disk
      & $program chkdsk "$disk$key" | Where-Object { $_ -notmatch "Phase| processed\.|^ *$" }
      Attach $disk
    }
    foreach ($i in 1..50) { if (Test-Path X:\) { break }; Start-Sleep -Milliseconds 200 }
    Overlay
    $different = Compare-Object -CaseSensitive $ours (Tree | Sort-Object -CaseSensitive)
    if ($different) { Wrong "$name files" ($different | ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" }) }
    Change $seed
    $theirs = Tree | Sort-Object -CaseSensitive
    Detach $disk
    Copy-Item $disk "$dir\before.vhd"
    $check = & $program check "$disk$key"
    if ("$check" -ne "all is well") { Wrong "$name after Windows" $check }
    $different = Compare-Object -CaseSensitive $theirs (Ours $disk | Sort-Object -CaseSensitive)
    if ($different) { Wrong "$name files of Windows" ($different | ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" }) }
    "$name`: $($ours.Count) things, and $($theirs.Count) after Windows"
  }
}
"wrong: $script:wrong"
exit $script:wrong
