$ErrorActionPreference = "Continue"
New-Item -ItemType Directory -Force C:\lab\out | Out-Null
fsutil 8dot3name query
cmd /c ver
function Part($text) { $text | Set-Content -Encoding ascii C:\lab\dp.txt; diskpart /s C:\lab\dp.txt }
function Make($name, $mb, $unit) {
  $vhd = "C:\lab\$name.vhd"
  Part @"
create vdisk file=$vhd maximum=$mb type=fixed
select vdisk file=$vhd
attach vdisk
create partition primary
format fs=ntfs label="Lab $name" unit=$unit quick
assign letter=X
"@
}
function Detach($name) { Part "select vdisk file=C:\lab\$name.vhd`ndetach vdisk" }
function Attach($name) { Part "select vdisk file=C:\lab\$name.vhd`nattach vdisk" ; Start-Sleep 3 }
foreach ($c in @(@("a", 64, 4096), @("b", 64, 512), @("c", 200, 65536))) {
  $name = $c[0]
  Make $name $c[1] $c[2]
  Detach $name
  Copy-Item "C:\lab\$name.vhd" "C:\lab\out\$name-empty.vhd"
  Attach $name
  Get-Volume | Format-Table -AutoSize
  Get-Acl X:\ | Format-List
  New-Item -ItemType Directory X:\dir | Out-Null
  Set-Content X:\small.txt "hello"
  Set-Content "X:\a longer name than DOS had.text" "hello"
  [IO.File]::WriteAllBytes("X:\big.bin", [byte[]]::new(300000))
  1..400 | ForEach-Object { Set-Content "X:\dir\file number $_.txt" "$_" }
  1..400 | Where-Object { $_ % 3 -eq 0 } | ForEach-Object { Remove-Item "X:\dir\file number $_.txt" }
  New-Item -ItemType Directory X:\mine | Out-Null
  icacls X:\mine /inheritance:r /grant:r "${env:USERNAME}:(OI)(CI)F"
  Set-Content X:\mine\secret.txt "x"
  New-Item -ItemType Directory X:\mine\sub | Out-Null
  icacls X:\mine\secret.txt
  icacls X:\mine\sub
  icacls X:\small.txt
  Set-Content X:\packed.txt ("abc" * 50000)
  compact /c X:\packed.txt
  New-Item -ItemType Directory X:\packdir | Out-Null
  compact /c X:\packdir
  Set-Content X:\packdir\in.txt ("abc" * 50000)
  $s = [IO.File]::Create("X:\sparse.bin"); $s.Close()
  fsutil sparse setflag X:\sparse.bin
  $s = [IO.File]::OpenWrite("X:\sparse.bin"); $s.SetLength(5000000); $s.Position = 3000000; $s.Write([byte[]](1,2,3,4), 0, 4); $s.Close()
  $s = [IO.File]::OpenWrite("X:\grown.bin"); $s.SetLength(500000); $s.Close()
  cmd /c mklink X:\link.txt small.txt
  cmd /c mklink /J X:\junction X:\dir
  cmd /c mklink /H X:\dir\hard.txt X:\small.txt
  Set-Content X:\small.txt -Stream beside "in a stream"
  fsutil objectid create X:\small.txt
  fsutil usn createjournal m=1048576 a=65536 X:
  fsutil usn queryjournal X:
  Set-Content X:\after.txt "after the journal"
  fsutil fsinfo ntfsinfo X:
  chkdsk X:
  "exit $LASTEXITCODE"
  Detach $name
  Copy-Item "C:\lab\$name.vhd" "C:\lab\out\$name-full.vhd"
}
Get-ChildItem C:\lab\out
exit 0
