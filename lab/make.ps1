$ErrorActionPreference = "Continue"
New-Item -ItemType Directory -Force C:\lab\out | Out-Null
bin\omg.exe --build tests/foreign/ntfs_test.omg C:\lab\nt.exe
if (-not (Test-Path C:\lab\nt.exe)) { "no program"; exit 1 }
Add-Type @"
public static class Sum { public static string Of(string p) { uint s = 0; foreach (byte v in System.IO.File.ReadAllBytes(p)) s = unchecked(s * 31 + v); return s.ToString(); } }
"@
function Part($text) { $text | Set-Content -Encoding ascii C:\lab\dp.txt; $o = diskpart /s C:\lab\dp.txt; if ($LASTEXITCODE -ne 0) { $o } }
function Make($name, $mb, $unit) {
  Part "create vdisk file=C:\lab\$name.vhd maximum=$mb type=fixed`nselect vdisk file=C:\lab\$name.vhd`nattach vdisk`ncreate partition primary`nformat fs=ntfs label=`"Lab $name`" unit=$unit quick`nassign letter=X"
}
function Detach($name) { Part "select vdisk file=C:\lab\$name.vhd`ndetach vdisk" }
function Attach($name) { Part "select vdisk file=C:\lab\$name.vhd`nattach vdisk`nselect partition 1`nassign letter=X"; Start-Sleep 2 }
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
  fsutil sparse setflag X:\sparse.bin
  $s = [IO.File]::OpenWrite("X:\sparse.bin"); $s.SetLength(5000000); $s.Position = 3000000; $s.Write([byte[]](1,2,3,4), 0, 4); $s.Close()
  $s = [IO.File]::OpenWrite("X:\grown.bin"); $s.SetLength(500000); $s.Close()
  cmd /c mklink /H X:\dir\hard.txt X:\small.txt | Out-Null
  Set-Content X:\small.txt -Stream beside "in a stream"
  fsutil objectid create X:\small.txt | Out-Null
  fsutil usn createjournal m=1048576 a=65536 X:
}
function Tree() {
  $all = @()
  Get-ChildItem -LiteralPath X:\ -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object {
    $p = $_.FullName.Substring(2).Replace("\", "/")
    if ($p -notlike "/System Volume Information*" -and $p -notlike '/$RECYCLE*') {
      if ($_.PSIsContainer) { $all += "$p dir 0 0" } else { $all += "$p file $($_.Length) $([Sum]::Of($_.FullName))" }
    }
  }
  return $all
}
function Same($what) {
  $theirs = Tree | Sort-Object -CaseSensitive
  Detach $name
  $ours = [Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes("C:\lab\tree.txt")).Split("`n") | ForEach-Object { $_.TrimEnd("`r") } | Where-Object { $_ -ne "" -and $_ -notlike "/System Volume Information*" -and $_ -notlike '/$RECYCLE*' } | Sort-Object -CaseSensitive
  $d = Compare-Object -CaseSensitive $ours $theirs
  if ($d) { "DIFFERENT $what"; $d | Select-Object -First 10 | Format-Table -AutoSize -Wrap; $script:bad += 1 } else { "the same $what : $($ours.Count) things" }
}
$bad = 0
foreach ($c in @(@("a", 64, 4096), @("b", 48, 512), @("c", 200, 65536))) {
  $name = $c[0]
  Make $name $c[1] $c[2]
  Fill
  Detach $name
  Copy-Item "C:\lab\$name.vhd" C:\lab\$name-first.vhd
  foreach ($seed in 1..6) {
    if ($seed % 3 -eq 1) { Copy-Item C:\lab\$name-first.vhd "C:\lab\$name.vhd" }
    "=== $name seed $seed"
    C:\lab\nt.exe random "C:\lab\$name.vhd" $seed 500
    if ($LASTEXITCODE -ne 0) { $bad += 1; Copy-Item "C:\lab\$name.vhd" "C:\lab\out\$name-$seed-ours.vhd" }
    cmd /c "C:\lab\nt.exe tree C:\lab\$name.vhd > C:\lab\tree.txt"
    Copy-Item "C:\lab\$name.vhd" C:\lab\last.vhd
    Attach $name
    $o = chkdsk X:
    $code = $LASTEXITCODE
    "chkdsk says $code"
    if ($code -ne 0 -or -not ($o -match "found no problems")) { $bad += 1; $o | Where-Object { $_ -notmatch "Progress|Phase|^$" }; Copy-Item C:\lab\last.vhd "C:\lab\out\$name-$seed-chkdsk.vhd" }
    if ($seed -eq 1) { fsutil usn queryjournal X: ; fsutil dirty query X: ; icacls X:\ /T /C | Select-Object -First 30 }
    # Now Windows changes something, and then it is our turn again.
    Same "after seed $seed"
    Attach $name
    1..40 | ForEach-Object { Set-Content "X:\by windows $_.txt" ("w" * (37 * $_)) }
    1..40 | Where-Object { $_ % 2 -eq 0 } | ForEach-Object { Remove-Item "X:\by windows $_.txt" }
    Detach $name
    C:\lab\nt.exe check "C:\lab\$name.vhd"
  }
}
"bad: $bad"
exit $bad
