# setup.ps1 - one-command setup, build and run (Windows, MSYS2 MinGW UCRT64 + vcpkg)
#
# Usage (from the project root):
#   powershell -ExecutionPolicy Bypass -File .\setup.ps1
#
# Options:
#   -NoRun     build only, do not launch the program
#   -Clean     delete the build folder first

param(
    [switch]$NoRun,
    [switch]$Clean
)

$ErrorActionPreference = "Stop"

# ---------- Settings (edit if needed) ----------
$ProjectName = "MyProject"                 # must match project()/add_executable() in CMakeLists.txt
$Triplet     = "x64-mingw-dynamic"
$VcpkgRoot   = Join-Path $env:USERPROFILE "vcpkg"
$Msys2Root   = "C:\msys64"
$MingwBin    = Join-Path $Msys2Root "ucrt64\bin"
$ProjectRoot = $PSScriptRoot
$BuildDir    = Join-Path $ProjectRoot "build"
# -----------------------------------------------

function Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Ok($msg)   { Write-Host "    OK: $msg" -ForegroundColor Green }
function Fail($msg) { Write-Host "`nERROR: $msg" -ForegroundColor Red; exit 1 }

function Refresh-Path {
    $machine = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $user    = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$machine;$user"
}

function Has-Command($name) { return [bool](Get-Command $name -ErrorAction SilentlyContinue) }

function Winget-Install($id) {
    if (-not (Has-Command "winget")) {
        Fail "winget is not available. Please install '$id' manually, then run this script again."
    }
    winget install --id $id -e --accept-package-agreements --accept-source-agreements
    Refresh-Path
}

Set-Location $ProjectRoot
Write-Host "Project folder: $ProjectRoot"

# ---------- 1. Git ----------
Step "Checking Git"
if (-not (Has-Command "git")) {
    Write-Host "    Git not found. Installing..."
    Winget-Install "Git.Git"
    $gitCmd = "C:\Program Files\Git\cmd"
    if (Test-Path $gitCmd) { $env:Path += ";$gitCmd" }
}
if (-not (Has-Command "git")) { Fail "Git is still not found. Install it from https://git-scm.com and re-run." }
Ok "Git found"

# ---------- 2. CMake ----------
Step "Checking CMake"
if (-not (Has-Command "cmake")) {
    $cmakeBin = "C:\Program Files\CMake\bin"
    if (-not (Test-Path (Join-Path $cmakeBin "cmake.exe"))) {
        Write-Host "    CMake not found. Installing..."
        Winget-Install "Kitware.CMake"
    }
    if (Test-Path $cmakeBin) { $env:Path += ";$cmakeBin" }
}
if (-not (Has-Command "cmake")) { Fail "CMake is still not found. Install it from https://cmake.org and re-run." }
Ok (cmake --version | Select-Object -First 1)

# ---------- 3. MinGW compiler (MSYS2 UCRT64) ----------
Step "Checking MinGW compiler (MSYS2 UCRT64)"
$gpp  = Join-Path $MingwBin "g++.exe"
$gcc  = Join-Path $MingwBin "gcc.exe"
$make = Join-Path $MingwBin "mingw32-make.exe"

if (-not (Test-Path $gpp)) {
    if (-not (Test-Path (Join-Path $Msys2Root "usr\bin\bash.exe"))) {
        Write-Host "    MSYS2 not found. Installing..."
        Winget-Install "MSYS2.MSYS2"
    }
    $bash = Join-Path $Msys2Root "usr\bin\bash.exe"
    if (-not (Test-Path $bash)) { Fail "MSYS2 was not found at $Msys2Root. Install it from https://www.msys2.org and re-run." }
    Write-Host "    Installing GCC and make via pacman (this can take a few minutes)..."
    & $bash -lc "pacman -S --noconfirm --needed mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-make"
}
if (-not (Test-Path $gpp) -or -not (Test-Path $make)) {
    Fail "g++ or mingw32-make not found in $MingwBin"
}
$env:Path = "$MingwBin;$env:Path"
Ok "g++ and make found in $MingwBin"

# ---------- 4. vcpkg ----------
Step "Checking vcpkg"
if (-not (Test-Path (Join-Path $VcpkgRoot "vcpkg.exe"))) {
    if (-not (Test-Path $VcpkgRoot)) {
        Write-Host "    Cloning vcpkg into $VcpkgRoot ..."
        git clone https://github.com/microsoft/vcpkg.git $VcpkgRoot
        if ($LASTEXITCODE -ne 0) { Fail "Failed to clone vcpkg." }
    }
    Write-Host "    Bootstrapping vcpkg..."
    & (Join-Path $VcpkgRoot "bootstrap-vcpkg.bat") -disableMetrics
    if (-not (Test-Path (Join-Path $VcpkgRoot "vcpkg.exe"))) { Fail "vcpkg bootstrap failed." }
}
$env:VCPKG_ROOT = $VcpkgRoot
$env:VCPKG_DEFAULT_TRIPLET = $Triplet
$env:VCPKG_DEFAULT_HOST_TRIPLET = $Triplet
$env:Path = "$VcpkgRoot;$env:Path"
Ok "vcpkg ready at $VcpkgRoot"

# ---------- 5. .env file ----------
Step "Checking .env"
$envTarget = Join-Path $ProjectRoot "src\.env"
if (-not (Test-Path $envTarget)) {
    $example = @(
        (Join-Path $ProjectRoot "src\.env.example"),
        (Join-Path $ProjectRoot ".env.example"),
        (Join-Path $ProjectRoot "config\.env.example")
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1

    if ($example) {
        Copy-Item $example $envTarget
        Write-Host "    Created src\.env from $(Split-Path $example -Leaf)." -ForegroundColor Yellow
        Write-Host "    Open src\.env and enter your database settings, then run this script again." -ForegroundColor Yellow
    } else {
        Write-Host "    No .env or .env.example found. Skipping." -ForegroundColor Yellow
    }
} else {
    Ok "src\.env exists"
}

# ---------- 6. Configure ----------
Step "Configuring project with CMake"
if ($Clean -and (Test-Path $BuildDir)) {
    Remove-Item -Recurse -Force $BuildDir
}
# A build folder made with a different generator breaks reconfiguring, so reset it if needed
$cache = Join-Path $BuildDir "CMakeCache.txt"
if ((Test-Path $cache) -and -not (Select-String -Path $cache -Pattern "CMAKE_GENERATOR:INTERNAL=MinGW Makefiles" -Quiet)) {
    Write-Host "    Old build folder uses a different generator. Resetting it."
    Remove-Item -Recurse -Force $BuildDir
}

$toolchain = ((Join-Path $VcpkgRoot "scripts\buildsystems\vcpkg.cmake") -replace '\\', '/')
cmake -B "$BuildDir" -S "$ProjectRoot" -G "MinGW Makefiles" `
    "-DCMAKE_MAKE_PROGRAM=$($make -replace '\\','/')" `
    "-DCMAKE_C_COMPILER=$($gcc -replace '\\','/')" `
    "-DCMAKE_CXX_COMPILER=$($gpp -replace '\\','/')" `
    "-DCMAKE_TOOLCHAIN_FILE=$toolchain" `
    "-DVCPKG_TARGET_TRIPLET=$Triplet" `
    "-DVCPKG_HOST_TRIPLET=$Triplet" `
    "-DCMAKE_BUILD_TYPE=Release"
if ($LASTEXITCODE -ne 0) { Fail "CMake configure failed. Read the messages above." }
Ok "Configured"

# ---------- 7. Build ----------
Step "Building"
cmake --build "$BuildDir"
if ($LASTEXITCODE -ne 0) { Fail "Build failed. Read the messages above." }
Ok "Build finished"

# ---------- 8. Run ----------
$exe = Join-Path $BuildDir "$ProjectName.exe"
if (-not (Test-Path $exe)) { Fail "Could not find $exe" }

Write-Host "`nDone! Executable: $exe" -ForegroundColor Green
Write-Host "To run it later:  .\build\$ProjectName.exe"

if (-not $NoRun) {
    Step "Running $ProjectName"
    Push-Location $BuildDir
    & $exe
    Pop-Location
}