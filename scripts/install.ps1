# Install OMG on Windows, or bring it up to date. In PowerShell:
#
#   irm https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.ps1 | iex
#
# It takes the files of the newest release, compares them with the checksums of the
# release, puts them into %LOCALAPPDATA%\omg, and adds that folder's bin to your Path. It
# needs no rights but yours. To remove OMG again, delete the folder and take it out of
# your Path (Settings, "environment variables").
#
# Set before, these change what it does:
#   $env:OMG_VERSION = "0.4.0"   that version and not the newest
#   $env:OMG_DIR = "D:\omg"      another folder
#   $env:OMG_KEEP_PATH = "1"     your Path stays as it is, but in this window
#   $env:OMG_RELEASES = URL      where the releases are, instead of on GitHub
#
# On Linux and macOS: scripts/install.sh.

# All of it is in a block, so that a script that arrives only in part does nothing, and
# so that nothing it sets stays behind in the shell of whoever runs it.
& {
    $ErrorActionPreference = "Stop"
    # The bar that shows how far a download is makes it many times slower in PowerShell 5.
    $ProgressPreference = "SilentlyContinue"
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    if (-not [Environment]::Is64BitOperatingSystem) { throw "OMG needs a 64-bit Windows." }

    $releases = if ($env:OMG_RELEASES) { $env:OMG_RELEASES } else { "https://github.com/sentrychris/omglang/releases" }
    $dir = if ($env:OMG_DIR) { $env:OMG_DIR } else { Join-Path $env:LOCALAPPDATA "omg" }
    $from = if ($env:OMG_VERSION) { "$releases/download/v" + $env:OMG_VERSION.TrimStart("v") } else { "$releases/latest/download" }

    if ((Test-Path $dir) -and -not (Test-Path (Join-Path $dir "bin\omg.exe"))) {
        throw "$dir is there and is no OMG. Name another folder in `$env:OMG_DIR."
    }

    $work = Join-Path ([IO.Path]::GetTempPath()) ("omg-install-" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory $work | Out-Null
    try {
        $sums = Join-Path $work "SHA256SUMS"
        Invoke-WebRequest -UseBasicParsing "$from/SHA256SUMS" -OutFile $sums
        $line = Get-Content $sums | Where-Object { $_ -match '^([0-9a-f]{64}) [ *](omg-([0-9]\S*)-windows-x64\.zip)$' } | Select-Object -First 1
        if (-not $line) { throw "This release has no files for Windows." }
        $null = $line -match '^([0-9a-f]{64}) [ *](omg-([0-9]\S*)-windows-x64\.zip)$'
        $wanted, $file, $version = $Matches[1], $Matches[2], $Matches[3]

        Write-Host "OMG $version for windows-x64"
        $zip = Join-Path $work $file
        Invoke-WebRequest -UseBasicParsing "$from/$file" -OutFile $zip
        if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $wanted) {
            throw "$file is not what the release says it is. Nothing was installed."
        }

        Expand-Archive $zip (Join-Path $work "files")
        $new = Join-Path $work ("files\omg-$version-windows-x64")
        & (Join-Path $new "bin\omg.exe") --version | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "The omg of this release does not run here. Nothing was installed." }

        if (Test-Path $dir) {
            try { Remove-Item -Recurse -Force $dir }
            catch { throw "Cannot replace $dir. Is a program from it still running, perhaps in an editor? Close it and try again. ($_)" }
        }
        New-Item -ItemType Directory -Force (Split-Path $dir) | Out-Null
        # Copied and not moved: the folder for temporary files can be on another disk.
        Copy-Item -Recurse $new $dir
    } finally {
        Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
    }

    $bin = Join-Path $dir "bin"
    if (-not $env:OMG_KEEP_PATH) {
        # From the registry, because names such as %USERPROFILE% in it have to stay names.
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Environment", $true)
        try {
            $path = [string]$key.GetValue("Path", "", [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            $parts = @($path -split ";" | Where-Object { $_ })
            if ($parts -notcontains $bin) {
                $key.SetValue("Path", ((@($bin) + $parts) -join ";"), [Microsoft.Win32.RegistryValueKind]::ExpandString)
                # Setting any variable this way, even to nothing, tells programs that are running.
                [Environment]::SetEnvironmentVariable("OMG_INSTALLED", $null, "User")
            }
        } finally { $key.Close() }
    }
    if (($env:Path -split ";") -notcontains $bin) { $env:Path = "$bin;$env:Path" }

    Write-Host "It is in $dir. Type omg here, or in any terminal that you open from now on."
    Write-Host "What now? https://github.com/sentrychris/omglang/blob/main/docs/guide/README.md"
}
