# Install omg for the user who runs this, on Windows 10 and 11:
#
#   irm https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.ps1 | iex
#
# It takes the archive for this computer from the newest release, compares it
# with the checksum in SHA256SUMS, unpacks it to %LOCALAPPDATA%\Programs\omg and
# puts its `bin` on the PATH of this user. Nothing else is touched, and nothing
# needs an administrator. Run it again for a newer version.
#
# With options:
#
#   & ([scriptblock]::Create((irm https://.../install.ps1))) -Version 0.3.0
#
#   -Version X.Y.Z   this version and not the newest
#   -From PLACE      a folder, or an address, that holds the files of a release
#   -To FOLDER       where it goes
#   -NoPath          leave the PATH alone
#   -Uninstall       take away what this script has put there
#
# Linux and macOS have install.sh. This works in the PowerShell that Windows
# comes with (5.1) and in newer ones.
param(
    [string]$Version = '',
    [string]$From = '',
    [string]$To = '',
    [switch]$NoPath,
    [switch]$Uninstall
)

# In a block, so that nothing of it stays behind in the shell that runs it, and
# so that half a download does nothing. It never says `exit`: from `iex` that
# would close the window.
& {
    $ErrorActionPreference = 'Stop'
    Set-StrictMode -Version 2
    $web = 'https://github.com/sentrychris/omglang/releases'
    $root = if ($To) { $To } else { Join-Path $env:LOCALAPPDATA 'Programs\omg' }
    $root = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($root)
    $bin = Join-Path $root 'bin'
    $mark = Join-Path $root 'installed-by-script'

    # The PATH of this user as it is written, with names such as %USERPROFILE%
    # in it: .NET's own call would write them back filled in.
    function Get-UserPath {
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment')
        if ($null -eq $key) { return '' }
        try { [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames') } finally { $key.Close() }
    }
    function Set-UserPath([string]$value) {
        $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
        try {
            $kind = 'ExpandString'
            if ($key.GetValueNames() -contains 'Path') { $kind = $key.GetValueKind('Path') }
            $key.SetValue('Path', $value, $kind)
        } finally { $key.Close() }
        # Programs that run hear of it from .NET's call, when a variable changes.
        [Environment]::SetEnvironmentVariable('OMG_INSTALLER', '1', 'User')
        [Environment]::SetEnvironmentVariable('OMG_INSTALLER', $null, 'User')
    }
    function Test-SameFolder([string]$a, [string]$b) {
        $a -ne '' -and [Environment]::ExpandEnvironmentVariables($a).TrimEnd('\') -eq $b.TrimEnd('\')
    }

    # A folder of our own in $root, for what comes and for what goes.
    function New-WorkFolder {
        $path = Join-Path $root ('new-' + [IO.Path]::GetRandomFileName())
        New-Item -ItemType Directory -Path $path | Out-Null
        $path
    }
    # What has just run or been unpacked may still be held by what looks for viruses.
    function Move-Patiently([string]$path, [string]$to) {
        for ($try = 1; ; $try++) {
            try { Move-Item -LiteralPath $path -Destination $to; return }
            catch { if ($try -eq 20) { throw }; Start-Sleep -Milliseconds 250 }
        }
    }
    function Move-Back([string]$from) {
        foreach ($item in @(Get-ChildItem -LiteralPath $from -Force)) { Move-Patiently $item.FullName $root }
    }
    # Away with what an earlier run has put there, and only that: with all of it or, if
    # something holds a part, with nothing. While omg runs, its file cannot be deleted, but
    # it can move, and the program goes on.
    function Move-Installed([string]$to) {
        try {
            foreach ($name in 'bin', 'examples', 'README.md', 'LICENSE', 'CHANGELOG.md') {
                $path = Join-Path $root $name
                if (Test-Path -LiteralPath $path) { Move-Item -LiteralPath $path -Destination $to }
            }
        } catch {
            $why = $_
            Move-Back $to
            throw "Something in $root is in use. Close it (an editor, a terminal, a program), and try again. ($why)"
        }
    }
    # Those of earlier runs too, whose omg has ended by now.
    function Remove-WorkFolders {
        Get-ChildItem -LiteralPath $root -Directory -Filter 'new-*' |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    }

    if ($Uninstall) {
        if (-not (Test-Path -LiteralPath $mark)) { throw "There is nothing in $root that this script has put there." }
        Move-Installed (New-WorkFolder)
        Remove-WorkFolders
        $left = @(Get-ChildItem -LiteralPath $root -Force | Where-Object { $_.Name -ne 'installed-by-script' })
        if ($left.Count -eq 0) { Remove-Item -LiteralPath $root -Recurse -Force }
        elseif (@($left | Where-Object { $_.Name -like 'new-*' }).Count -gt 0) {
            Write-Host "omg is still running somewhere. Once it has ended, -Uninstall takes away what is left in $root."
        } else {
            Remove-Item -LiteralPath $mark
            Write-Host "Left $root, which holds other files."
        }
        $now = @((Get-UserPath) -split ';')
        $rest = @($now | Where-Object { -not (Test-SameFolder $_ $bin) })
        if ($rest.Count -ne $now.Count) { Set-UserPath ($rest -join ';') }
        Write-Host 'omg is gone.'
        return
    }

    $Version = $Version -replace '^v', ''
    if (-not $From) {
        $From = if ($Version) { "$web/download/v$Version" } else { "$web/latest/download" }
    }
    $fromWeb = $From -match '^https?://'
    # Windows PowerShell does not ask for this version of TLS by itself, and its
    # progress bar makes a download many times slower.
    if ($PSVersionTable.PSVersion.Major -lt 6) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }
    $ProgressPreference = 'SilentlyContinue'
    function Get-File([string]$name, [string]$to) {
        if ($fromWeb) { Invoke-WebRequest -UseBasicParsing -Uri ($From.TrimEnd('/') + '/' + $name) -OutFile $to }
        else { Copy-Item -LiteralPath (Join-Path $From $name) -Destination $to }
    }

    if (-not [Environment]::Is64BitOperatingSystem) { throw 'omg needs a 64-bit Windows.' }
    if ((Test-Path -LiteralPath $root) -and -not (Test-Path -LiteralPath $mark) -and @(Get-ChildItem -LiteralPath $root -Force).Count -gt 0) {
        throw "$root is there and holds files that this script has not put there. Say -To another folder."
    }
    New-Item -ItemType Directory -Force -Path $root | Out-Null
    New-Item -ItemType File -Force -Path $mark | Out-Null
    Remove-WorkFolders
    $work = New-WorkFolder
    try {
        # SHA256SUMS names the files, and with them the version.
        $sums = Join-Path $work 'SHA256SUMS'
        Get-File 'SHA256SUMS' $sums
        $files = @{}
        foreach ($line in Get-Content -LiteralPath $sums) {
            if ($line -match '^([0-9a-f]{64}) [ *](omg-[0-9][^/\\]*-(windows-(?:x64|arm64))\.zip)$') { $files[$Matches[3]] = @($Matches[2], $Matches[1]) }
        }
        # Windows on ARM runs programs for x86-64 too, only slower.
        $arm = $env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64' -or
            (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment').PROCESSOR_ARCHITECTURE -eq 'ARM64'
        $kind = if ($arm -and $files.ContainsKey('windows-arm64')) { 'windows-arm64' } else { 'windows-x64' }
        if (-not $files.ContainsKey($kind)) { throw "That release has nothing for this system ($kind)." }
        $name, $wanted = $files[$kind]
        $folder = $name -replace '\.zip$', ''
        if ($Version -and $folder -ne "omg-$Version-$kind") { throw "$From holds $folder, not $Version." }

        Write-Host "Getting $name"
        $zip = Join-Path $work $name
        Get-File $name $zip
        $got = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash.ToLowerInvariant()
        if ($got -ne $wanted) { throw "$name is not what SHA256SUMS says. Nothing was installed.`n  wanted $wanted`n  got    $got" }
        Expand-Archive -LiteralPath $zip -DestinationPath $work
        $new = Join-Path $work $folder
        $says = & (Join-Path $new 'bin\omg.exe') --version
        if ($LASTEXITCODE -ne 0) { throw "The omg.exe of $name does not run here." }

        # The version before moves away, and if the new one cannot take its place, back again.
        $before = Join-Path $work 'before'
        New-Item -ItemType Directory -Path $before | Out-Null
        Move-Installed $before
        $came = @()
        try {
            foreach ($item in @(Get-ChildItem -LiteralPath $new -Force)) {
                Move-Patiently $item.FullName $root
                $came += Join-Path $root $item.Name
            }
        } catch {
            $why = $_
            foreach ($path in $came) { Move-Patiently $path $new }
            Move-Back $before
            throw "The new version cannot take its place in $root. ($why)"
        }
    } finally {
        # What is still running stays there until the next time.
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }

    Write-Host "Installed: $says"
    Write-Host "  $bin\omg.exe"
    $on = @((Get-UserPath) -split ';' | Where-Object { Test-SameFolder $_ $bin }).Count -gt 0
    if ($NoPath) {
        if (-not $on) { Write-Host "$bin is not on your PATH." }
    } elseif (-not $on) {
        # So that -Uninstall finds it as it was: with a ; at the end or without.
        $now = Get-UserPath
        Set-UserPath $(if ($now -eq '') { $bin } elseif ($now.EndsWith(';')) { "$now$bin;" } else { "$now;$bin" })
        Write-Host "Added $bin to your PATH. Terminals that are open now do not know it yet, but this one does."
    }
    if (@($env:Path -split ';' | Where-Object { $_ -and (Test-SameFolder $_ $bin) }).Count -eq 0) { $env:Path = "$env:Path;$bin" }
    Write-Host 'Try it:'
    Write-Host "  omg -e 'emit 2 ** 10'"
    Write-Host "  omg `"$root\examples\hello_world.omg`""
}
