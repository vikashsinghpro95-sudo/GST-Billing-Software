@echo off
setlocal enabledelayedexpansion

cd /d "%~dp0"

echo.
echo ============================================================
echo   GSTBILLER-APP - Windows EXE Builder
echo ============================================================
echo.

:: 1. Check Node.js and npm
where node >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Node.js is not installed or not in PATH.
    echo         Download Node.js LTS from https://nodejs.org/ and install it, then run build.bat again.
    pause
    exit /b 1
)

where npm >nul 2>&1
if errorlevel 1 (
    echo [ERROR] npm is not available in PATH.
    pause
    exit /b 1
)

for /f "tokens=*" %%v in ('node -v') do set NODE_VER=%%v
echo [OK] Node.js %NODE_VER%

:: 2. Install npm dependencies if needed
if not exist "node_modules\" (
    echo.
    echo [1/4] Installing npm dependencies...
    call npm ci --no-audit --no-fund
    if errorlevel 1 (
        echo [WARN] npm ci failed, trying npm install...
        call npm install --no-audit --no-fund
        if errorlevel 1 (
            echo [ERROR] Failed to install npm dependencies.
            pause
            exit /b 1
        )
    )
) else (
    echo [1/4] node_modules found, skipping npm install.
)

:: 3. Check Inno Setup 6 (ISCC.exe)
set "ISCC_FOUND="
if defined ISCC if exist "%ISCC%" set "ISCC_FOUND=%ISCC%"
if not defined ISCC_FOUND if exist "%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" set "ISCC_FOUND=%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe"
if not defined ISCC_FOUND if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" set "ISCC_FOUND=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
if not defined ISCC_FOUND if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" set "ISCC_FOUND=%ProgramFiles%\Inno Setup 6\ISCC.exe"

if not defined ISCC_FOUND (
    echo.
    echo [2/4] Inno Setup 6 not found. Attempting automatic install...
    where winget >nul 2>&1
    if not errorlevel 1 (
        winget install --id JRSoftware.InnoSetup -e --accept-package-agreements --accept-source-agreements
    ) else (
        where choco >nul 2>&1
        if not errorlevel 1 (
            choco install innosetup -y --no-progress
        )
    )
    if exist "%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" set "ISCC_FOUND=%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe"
    if not defined ISCC_FOUND if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" set "ISCC_FOUND=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
    if not defined ISCC_FOUND if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" set "ISCC_FOUND=%ProgramFiles%\Inno Setup 6\ISCC.exe"
)

if not defined ISCC_FOUND (
    echo [ERROR] Inno Setup 6 ^(ISCC.exe^) is required but could not be installed automatically.
    echo         Please install it from https://jrsoftware.org/isdl.php and run build.bat again.
    pause
    exit /b 1
)
echo [2/4] Inno Setup 6 found: "%ISCC_FOUND%"

:: 4. Download WebView2 SDK & Evergreen Bootstrapper if not cached
echo.
echo [3/4] Checking WebView2 SDK and Bootstrapper cache...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference = 'Stop'; ^
   $sdkCore = '.installer-cache\webview2-sdk\pkg\lib\net462\Microsoft.Web.WebView2.Core.dll'; ^
   if (-not (Test-Path $sdkCore)) { ^
     Write-Host '  -> Downloading WebView2 SDK 1.0.4258.31...'; ^
     New-Item -ItemType Directory -Force -Path '.installer-cache\webview2-sdk\pkg' | Out-Null; ^
     $nupkg = '.installer-cache\webview2-sdk\Microsoft.Web.WebView2.1.0.4258.31.nupkg.zip'; ^
     Invoke-WebRequest -Uri 'https://www.nuget.org/api/v2/package/Microsoft.Web.WebView2/1.0.4258.31' -OutFile $nupkg; ^
     Expand-Archive -Path $nupkg -DestinationPath '.installer-cache\webview2-sdk\pkg' -Force; ^
     Remove-Item $nupkg -Force; ^
   } else { Write-Host '  -> WebView2 SDK already cached.'; } ^
   $boot = '.installer-cache\webview2-bootstrapper\MicrosoftEdgeWebview2Setup.exe'; ^
   if (-not (Test-Path $boot)) { ^
     Write-Host '  -> Downloading WebView2 Evergreen Bootstrapper...'; ^
     New-Item -ItemType Directory -Force -Path '.installer-cache\webview2-bootstrapper' | Out-Null; ^
     Invoke-WebRequest -Uri 'https://go.microsoft.com/fwlink/p/?LinkId=2124703' -OutFile $boot; ^
   } else { Write-Host '  -> WebView2 Bootstrapper already cached.'; }"
if errorlevel 1 (
    echo [ERROR] Failed to download WebView2 dependencies. Check your internet connection.
    pause
    exit /b 1
)

:: 5. Build the Windows Setup EXE
echo.
echo [4/4] Building GSTBILLER-APP-Windows-Setup.exe...
call npm run release:exe
if errorlevel 1 (
    echo.
    echo [ERROR] Build failed. See messages above.
    pause
    exit /b 1
)

echo.
echo ============================================================
echo   BUILD SUCCEEDED!
echo   Output: %~dp0release-build\GSTBILLER-APP-Windows-Setup.exe
echo ============================================================
echo.
pause

