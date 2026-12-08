<#
.SYNOPSIS
    Cross-compile OMG-OS SP for Anbernic RG35XXSP (ARM64 Linux + SDL2) via Docker
    and optionally deploy it to an RG35XXSP Stock / Mod Stock OS SD card.

.PARAMETER OutDir
    Output directory for the compiled binary, assets, launcher scripts, and demo ROMs.
    Defaults to tools/rg35xxsp/dist.

.PARAMETER InstallDrive
    Optional SD card drive letter (e.g. "I:" or "I"). Only writes to the SD card
    when explicitly specified, and refuses to write unless <Drive>\Roms\APPS exists.

.PARAMETER SkipTest
    Skip running the ARM64 --smoke-test suite inside Docker (assets are still generated).

.PARAMETER RebuildImage
    Force rebuilding both cached Docker images (omgos-rg35xxsp-builder:20.04 and omgos-rg35xxsp-cross:20.04).

.EXAMPLE
    .\tools\rg35xxsp\build_and_install.ps1
    .\tools\rg35xxsp\build_and_install.ps1 -InstallDrive I:
#>
[CmdletBinding()]
param(
    [string]$OutDir = "",
    [string]$InstallDrive = "",
    [switch]$SkipTest,
    [switch]$RebuildImage
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ScriptDir    = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot     = [System.IO.Path]::GetFullPath((Join-Path $ScriptDir "..\.."))
$OmgBin       = Join-Path $RepoRoot "bin\omg.exe"
$OmgSrc       = Join-Path $ScriptDir "omgos_sp.omg"
$OmggbSrc     = Join-Path $RepoRoot "tools\gb\omggb.omg"
$HalHeader    = Join-Path $ScriptDir "omg_sdl_hal.h"
$LauncherSh   = Join-Path $ScriptDir "OMG-OS.sh"
$BootLogoSh   = Join-Path $ScriptDir "OMG-OS_Boot_Logo.sh"
$BuilderImage = "omgos-rg35xxsp-builder:20.04"
$CrossImage   = "omgos-rg35xxsp-cross:20.04"

if ([string]::IsNullOrWhiteSpace($OutDir)) {
    $OutDir = Join-Path $ScriptDir "dist"
}
$OutDirAbs = [System.IO.Path]::GetFullPath($OutDir)

function Write-Step([string]$Msg) {
    Write-Host ""
    Write-Host "==> $Msg" -ForegroundColor Cyan
}

function Write-UnixFile([string]$Path, [string]$Text) {
    $normalized = $Text.Replace("`r`n", "`n").Replace("`r", "`n")
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllBytes($Path, $utf8NoBom.GetBytes($normalized))
}

function Copy-FileUnixLF([string]$Src, [string]$Dst) {
    $raw = [System.IO.File]::ReadAllText($Src, [System.Text.Encoding]::UTF8)
    Write-UnixFile -Path $Dst -Text $raw
}

function Assert-Exists([string]$Path, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Required $Label not found: $Path"
    }
}

function Invoke-Checked([string]$Exe, [string[]]$ArgList, [string]$Desc) {
    & $Exe @ArgList
    if ($LASTEXITCODE -ne 0) {
        throw "$Desc failed with exit code $LASTEXITCODE"
    }
}

# === Pre-flight checks =======================================================

Assert-Exists $OmgBin     "OMG compiler (bin\omg.exe)"
Assert-Exists $OmgSrc     "OMG-OS SP source (tools\rg35xxsp\omgos_sp.omg)"
Assert-Exists $HalHeader  "SDL2 HAL header (tools\rg35xxsp\omg_sdl_hal.h)"
Assert-Exists $LauncherSh "App launcher script (tools\rg35xxsp\OMG-OS.sh)"
Assert-Exists $BootLogoSh "Boot logo script (tools\rg35xxsp\OMG-OS_Boot_Logo.sh)"

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw "Docker is required to cross-compile for ARM64 Linux (ubuntu:20.04)."
}

New-Item -ItemType Directory -Force -Path $OutDirAbs | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $OutDirAbs "assets") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $OutDirAbs "roms") | Out-Null

$BuildDir = Join-Path ([System.IO.Path]::GetTempPath()) ("omgos-rg35xxsp-build-" + [System.Guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null

try {
    # === Step 1: Static check & emit C source ================================
    Write-Step "Step 1: Static-checking and emitting C source from omgos_sp.omg"
    Invoke-Checked $OmgBin @("--check", $OmgSrc) "omg --check omgos_sp.omg"

    $EmittedC = Join-Path $BuildDir "omgos_sp.c"
    Invoke-Checked $OmgBin @("--emit-c", $OmgSrc, $EmittedC) "omg --emit-c omgos_sp.omg"
    $cSizeKB = [math]::Round((Get-Item $EmittedC).Length / 1KB, 1)
    Write-Host "    Emitted $EmittedC ($cSizeKB KB)"

    # === Step 2: Build or reuse cached ARM64 runtime + host-native cross-compiler images
    Write-Step "Step 2: Ensuring cached Docker images ($BuilderImage & $CrossImage)"
    $hasImage = $false
    if (-not $RebuildImage) {
        $prevEAP = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        & docker image inspect $BuilderImage *> $null
        if ($LASTEXITCODE -eq 0) { $hasImage = $true }
        $ErrorActionPreference = $prevEAP
    }

    if (-not $hasImage) {
        Write-Host "    Building $BuilderImage (ARM64 sysroot + runtime verifier, one-time setup)..."
        $DockerfilePath = Join-Path $BuildDir "Dockerfile.builder"
        $dockerfile = @'
FROM ubuntu:20.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        gcc libc6-dev libsdl2-dev binutils ca-certificates && \
    rm -rf /var/lib/apt/lists/*
WORKDIR /work
'@
        Write-UnixFile -Path $DockerfilePath -Text $dockerfile
        Invoke-Checked "docker" @(
            "build", "--platform", "linux/arm64",
            "-t", $BuilderImage,
            "-f", $DockerfilePath,
            $BuildDir
        ) "docker build $BuilderImage"
    } else {
        Write-Host "    Using cached image $BuilderImage"
    }

    $hasCross = $false
    if (-not $RebuildImage) {
        $prevEAP = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        & docker image inspect $CrossImage *> $null
        if ($LASTEXITCODE -eq 0) { $hasCross = $true }
        $ErrorActionPreference = $prevEAP
    }

    if (-not $hasCross) {
        Write-Host "    Building $CrossImage (fast host-native -> aarch64 cross-compiler using ARM64 sysroot)..."
        $CrossDockerfile = Join-Path $BuildDir "Dockerfile.cross"
        $crossDf = @'
FROM --platform=linux/arm64 omgos-rg35xxsp-builder:20.04 AS arm64sysroot
FROM --platform=$BUILDPLATFORM ubuntu:20.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu ca-certificates && \
    rm -rf /var/lib/apt/lists/*
COPY --from=arm64sysroot /usr/include /arm64-sysroot/usr/include
COPY --from=arm64sysroot /usr/lib/aarch64-linux-gnu /arm64-sysroot/usr/lib/aarch64-linux-gnu
COPY --from=arm64sysroot /lib/aarch64-linux-gnu /arm64-sysroot/lib/aarch64-linux-gnu
WORKDIR /work
'@
        Write-UnixFile -Path $CrossDockerfile -Text $crossDf
        Invoke-Checked "docker" @(
            "build",
            "-t", $CrossImage,
            "-f", $CrossDockerfile,
            $BuildDir
        ) "docker build $CrossImage"
    } else {
        Write-Host "    Using cached image $CrossImage"
    }

    # === Steps 3-4: Cross-compile ARM64 binary natively & verify ELF/GLIBC ===
    Write-Step "Step 3-4: Cross-compiling ARM64 binary (-O3 -mcpu=cortex-a53 -fomit-frame-pointer) and verifying ABI"

    $CrossScript = Join-Path $BuildDir "cross_compile.sh"
    $crossBody = @'
#!/bin/bash
set -euo pipefail

echo "    [3/5] Cross-compiling /out/omgos-arm64 with aarch64-linux-gnu-gcc -O3 -mcpu=cortex-a53 -fomit-frame-pointer + OMG_SDL2_HAL..."
aarch64-linux-gnu-gcc \
    --sysroot=/arm64-sysroot \
    -O3 -mcpu=cortex-a53 -fomit-frame-pointer -pipe \
    -Wall -Wno-unused-function -Wno-unused-variable -Wno-unused-but-set-variable \
    -Wno-misleading-indentation -Wno-maybe-uninitialized -Wno-discarded-qualifiers \
    '-DOMG_SDL2_HAL="omg_sdl_hal.h"' \
    -I/work/tools/rg35xxsp \
    -isystem /arm64-sysroot/usr/include/SDL2 \
    -isystem /arm64-sysroot/usr/include/aarch64-linux-gnu \
    -isystem /arm64-sysroot/usr/include \
    -B/arm64-sysroot/usr/lib/aarch64-linux-gnu \
    -L/arm64-sysroot/usr/lib/aarch64-linux-gnu \
    -L/arm64-sysroot/lib/aarch64-linux-gnu \
    -Wl,-rpath-link,/arm64-sysroot/usr/lib/aarch64-linux-gnu \
    -Wl,-rpath-link,/arm64-sysroot/lib/aarch64-linux-gnu \
    /build/omgos_sp.c \
    /arm64-sysroot/usr/lib/aarch64-linux-gnu/libSDL2-2.0.so.0 \
    /arm64-sysroot/lib/aarch64-linux-gnu/libm.so.6 \
    /arm64-sysroot/lib/aarch64-linux-gnu/libpthread.so.0 \
    /arm64-sysroot/usr/lib/aarch64-linux-gnu/libutil.so.1 \
    -o /out/omgos-arm64
chmod +x /out/omgos-arm64
ls -lh /out/omgos-arm64

echo "    [4/5] Verifying AArch64 ELF, SDL2 linkage, and GLIBC <= 2.31..."
ELF_HDR="$(aarch64-linux-gnu-readelf -h /out/omgos-arm64)"
echo "$ELF_HDR" | grep -E "Class:|Machine:"
echo "$ELF_HDR" | grep -q "AArch64" || { echo "ERROR: binary is not AArch64!" >&2; exit 1; }

ELF_DYN="$(aarch64-linux-gnu-readelf -d /out/omgos-arm64)"
echo "$ELF_DYN" | grep "NEEDED"
echo "$ELF_DYN" | grep -q "libSDL2-2.0.so.0" || { echo "ERROR: binary does not link libSDL2-2.0.so.0!" >&2; exit 1; }

MAX_GLIBC="$(aarch64-linux-gnu-readelf -V /out/omgos-arm64 | grep -oE 'GLIBC_[0-9]+\.[0-9]+(\.[0-9]+)?' | sort -uV | tail -n 1 || true)"
echo "    Max GLIBC symbol version: ${MAX_GLIBC:-none}"
if [ -n "$MAX_GLIBC" ]; then
    VER_NUM="${MAX_GLIBC#GLIBC_}"
    MAJOR="$(echo "$VER_NUM" | cut -d. -f1)"
    MINOR="$(echo "$VER_NUM" | cut -d. -f2)"
    if [ "$MAJOR" -gt 2 ] || { [ "$MAJOR" -eq 2 ] && [ "$MINOR" -gt 31 ]; }; then
        echo "ERROR: GLIBC requirement $MAX_GLIBC exceeds RG35XXSP limit GLIBC_2.31!" >&2
        exit 1
    fi
fi
'@
    Write-UnixFile -Path $CrossScript -Text $crossBody

    Invoke-Checked "docker" @(
        "run", "--rm",
        "-v", "${RepoRoot}:/work:ro",
        "-v", "${BuildDir}:/build",
        "-v", "${OutDirAbs}:/out",
        $CrossImage,
        "bash", "/build/cross_compile.sh"
    ) "ARM64 cross-compile inside Docker"

    # === Step 5: Live ARM64 execution (--gen-assets & --smoke-test) ==========
    Write-Step "Step 5: Running live ARM64 --gen-assets and --smoke-test inside $BuilderImage"

    $runSmokeVal = if ($SkipTest) { "0" } else { "1" }
    $VerifyScript = Join-Path $BuildDir "verify_arm64.sh"
    $verifyBody = @'
#!/bin/bash
set -euo pipefail

echo "    [5/5] Running ARM64 --gen-assets (SDL dummy driver)..."
mkdir -p /out/assets
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy /out/omgos-arm64 --gen-assets /out/assets

if [ "${RUN_SMOKE:-1}" = "1" ]; then
    echo "    [5/5] Running ARM64 --smoke-test (SDL dummy driver)..."
    mkdir -p /out/smoke
    SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy /out/omgos-arm64 --smoke-test /out/smoke
else
    echo "    [5/5] Skipping --smoke-test (-SkipTest specified)"
fi
'@
    Write-UnixFile -Path $VerifyScript -Text $verifyBody

    Invoke-Checked "docker" @(
        "run", "--rm",
        "--platform", "linux/arm64",
        "-e", "RUN_SMOKE=$runSmokeVal",
        "-v", "${BuildDir}:/build",
        "-v", "${OutDirAbs}:/out",
        $BuilderImage,
        "bash", "/build/verify_arm64.sh"
    ) "Live ARM64 verification inside Docker"

    # === Step 6: Export demo ROMs & stage LF launcher scripts ================
    Write-Step "Step 6: Preparing bundled demo ROMs and Unix-LF launcher scripts"

    $RomsOutDir = Join-Path $OutDirAbs "roms"
    $AssetsDir  = Join-Path $OutDirAbs "assets"
    $StarBoyDst = Join-Path $RomsOutDir "STAR BOY.gbc"
    $HyperDst   = Join-Path $RomsOutDir "HYPER STAR ADVANCE.gba"

    $StarBoyAsset = Join-Path $AssetsDir "STAR BOY.gbc"
    if (Test-Path -LiteralPath $StarBoyAsset) {
        Copy-Item -LiteralPath $StarBoyAsset -Destination $StarBoyDst -Force
    } elseif (-not (Test-Path -LiteralPath $StarBoyDst)) {
        Assert-Exists $OmggbSrc "omggb.omg"
        Invoke-Checked $OmgBin @($OmggbSrc, "--dump-demo", $StarBoyDst) "export STAR BOY.gbc"
    }

    $HyperAsset = Join-Path $AssetsDir "HYPER STAR ADVANCE.gba"
    if (Test-Path -LiteralPath $HyperAsset) {
        Copy-Item -LiteralPath $HyperAsset -Destination $HyperDst -Force
    } elseif (-not (Test-Path -LiteralPath $HyperDst)) {
        Assert-Exists $OmggbSrc "omggb.omg"
        Invoke-Checked $OmgBin @($OmggbSrc, "--dump-demo-gba", $HyperDst) "export HYPER STAR ADVANCE.gba"
    }

    Copy-FileUnixLF -Src $LauncherSh -Dst (Join-Path $OutDirAbs "OMG-OS.sh")
    Copy-FileUnixLF -Src $BootLogoSh -Dst (Join-Path $OutDirAbs "OMG-OS_Boot_Logo.sh")

    Write-Host "    Dist staged at: $OutDirAbs"

    # === Step 7: Optional SD card deployment =================================
    if (-not [string]::IsNullOrWhiteSpace($InstallDrive)) {
        Write-Step "Step 7: Deploying OMG-OS SP to RG35XXSP SD card ($InstallDrive)"

        $cleanDrive = $InstallDrive.Trim().TrimEnd('\', '/')
        if ($cleanDrive.Length -eq 1) { $cleanDrive = "${cleanDrive}:" }
        if ($cleanDrive -notmatch '^[A-Za-z]:$') {
            throw "Invalid -InstallDrive '$InstallDrive': expected a single drive letter such as 'I:' or 'I'."
        }
        $cleanDrive = $cleanDrive.ToUpperInvariant()
        $DriveRoot = "${cleanDrive}\"

        $sysDrive = if ($env:SystemDrive) { $env:SystemDrive.Trim().TrimEnd('\', '/').ToUpperInvariant() } else { "C:" }
        if ($cleanDrive -ieq "C:" -or $cleanDrive -ieq $sysDrive) {
            throw "Refusing to deploy to system drive $DriveRoot! Pass your RG35XXSP SD card drive letter (e.g. -InstallDrive I:)."
        }

        $driveInfo = [System.IO.DriveInfo]::new($cleanDrive)
        if (-not $driveInfo.IsReady) {
            throw "Refusing to deploy to '$DriveRoot': drive is not ready or not mounted."
        }

        $SdAppsDir = Join-Path $DriveRoot "Roms\APPS"
        if (-not (Test-Path -LiteralPath $SdAppsDir -PathType Container)) {
            throw "Refusing to write to '$DriveRoot': expected RG35XXSP folder '$SdAppsDir' does not exist."
        }

        $SdImgsDir      = Join-Path $SdAppsDir "Imgs"
        $SdOmgOsDir     = Join-Path $SdAppsDir "omgos"
        $SdOmgAssetsDir = Join-Path $SdOmgOsDir "assets"
        $SdBootLogoDir  = Join-Path $DriveRoot "anbernic\bootlogo"
        $SdGbcDir       = Join-Path $DriveRoot "Roms\GBC"
        $SdGbaDir       = Join-Path $DriveRoot "Roms\GBA"

        New-Item -ItemType Directory -Force -Path $SdImgsDir, $SdOmgOsDir, $SdOmgAssetsDir, $SdBootLogoDir, $SdGbcDir, $SdGbaDir | Out-Null

        # 1. Launcher scripts (strict Unix LF)
        Copy-FileUnixLF -Src $LauncherSh -Dst (Join-Path $SdAppsDir "OMG-OS.sh")
        Copy-FileUnixLF -Src $BootLogoSh -Dst (Join-Path $SdAppsDir "OMG-OS_Boot_Logo.sh")
        Write-Host "    Installed APPS scripts: OMG-OS.sh, OMG-OS_Boot_Logo.sh (Unix LF)"

        # 2. App Center icons
        foreach ($iconName in @("OMG-OS.png", "OMG-OS_Boot_Logo.png")) {
            $srcIcon = Join-Path $AssetsDir $iconName
            if (Test-Path -LiteralPath $srcIcon) {
                Copy-Item -LiteralPath $srcIcon -Destination (Join-Path $SdImgsDir $iconName) -Force
                Write-Host "    Installed App Center icon: Roms\APPS\Imgs\$iconName"
            } else {
                Write-Warning "Asset icon not found (skipping): $srcIcon"
            }
        }

        # 3. Binary & boot logo assets
        Copy-Item -LiteralPath (Join-Path $OutDirAbs "omgos-arm64") -Destination (Join-Path $SdOmgOsDir "omgos-arm64") -Force
        Write-Host "    Installed binary: Roms\APPS\omgos\omgos-arm64"

        foreach ($assetName in @("bootlogo.bmp", "bootlogo.png", "bootlogo_installed.png", "bootlogo_restored.png")) {
            $srcAsset = Join-Path $AssetsDir $assetName
            if (Test-Path -LiteralPath $srcAsset) {
                Copy-Item -LiteralPath $srcAsset -Destination (Join-Path $SdOmgAssetsDir $assetName) -Force
                Write-Host "    Installed asset: Roms\APPS\omgos\assets\$assetName"
            }
        }

        $bootBmp = Join-Path $AssetsDir "bootlogo.bmp"
        if (Test-Path -LiteralPath $bootBmp) {
            Copy-Item -LiteralPath $bootBmp -Destination (Join-Path $SdBootLogoDir "omg-os.bmp") -Force
            Write-Host "    Installed gallery boot logo: anbernic\bootlogo\omg-os.bmp"
        }

        # 4. Bundled homebrew demo ROMs (never overwrite existing user files)
        $sdStarBoy = Join-Path $SdGbcDir "STAR BOY.gbc"
        if (-not (Test-Path -LiteralPath $sdStarBoy)) {
            Copy-Item -LiteralPath $StarBoyDst -Destination $sdStarBoy
            Write-Host "    Installed demo ROM: Roms\GBC\STAR BOY.gbc"
        } else {
            Write-Host "    Preserved existing file: Roms\GBC\STAR BOY.gbc"
        }

        $sdHyper = Join-Path $SdGbaDir "HYPER STAR ADVANCE.gba"
        if (-not (Test-Path -LiteralPath $sdHyper)) {
            Copy-Item -LiteralPath $HyperDst -Destination $sdHyper
            Write-Host "    Installed demo ROM: Roms\GBA\HYPER STAR ADVANCE.gba"
        } else {
            Write-Host "    Preserved existing file: Roms\GBA\HYPER STAR ADVANCE.gba"
        }

        Write-Host ""
        Write-Host "Deployment complete! Safely eject $DriveRoot before removing the SD card." -ForegroundColor Green
    } else {
        Write-Host ""
        Write-Host "Build & ARM64 verification complete! Pass -InstallDrive I: to deploy to your SD card." -ForegroundColor Green
    }
}
finally {
    if (Test-Path -LiteralPath $BuildDir) {
        Remove-Item -LiteralPath $BuildDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
