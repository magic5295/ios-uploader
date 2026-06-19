@echo off
chcp 65001 >nul
setlocal EnableExtensions DisableDelayedExpansion
title iOS IPA Upload Tool

set "IOS_UPLOADER_CMD="
set "UPLOAD_EXIT_CODE=1"

echo ========================================
echo      iOS IPA Upload Tool
echo ========================================
echo.

where ios-uploader >nul 2>nul
if errorlevel 1 (
    echo [ERROR] ios-uploader was not found.
    echo [FIX] Run: npm install -g ios-uploader
    echo.
    pause
    exit /b 1
)

where powershell >nul 2>nul
if errorlevel 1 (
    echo [ERROR] PowerShell was not found.
    echo [FIX] This script needs PowerShell to hide the app-specific password.
    echo.
    pause
    exit /b 1
)

for /f "delims=" %%I in ('where ios-uploader.cmd 2^>nul') do (
    if not defined IOS_UPLOADER_CMD set "IOS_UPLOADER_CMD=%%I"
)
if not defined IOS_UPLOADER_CMD set "IOS_UPLOADER_CMD=ios-uploader"

call "%IOS_UPLOADER_CMD%" --version >nul 2>nul
if errorlevel 1 (
    echo [ERROR] ios-uploader was found, but it cannot run.
    echo [HINT] Check Node.js, npm global bin path, and PATH.
    echo.
    pause
    exit /b 1
)

:input_apple_id
echo.
set /p "APPLE_ID=Apple ID email: "
if not defined APPLE_ID (
    echo [ERROR] Apple ID cannot be empty.
    goto input_apple_id
)

:input_password
echo.
set "APP_SPECIFIC_PASSWORD="
for /f "usebackq eol= delims=" %%I in (`powershell -NoProfile -Command "$secure = Read-Host 'App-specific password' -AsSecureString; $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure); try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }"`) do set "APP_SPECIFIC_PASSWORD=%%I"
if not defined APP_SPECIFIC_PASSWORD (
    echo [ERROR] App-specific password cannot be empty.
    goto input_password
)

:input_ipa_path
echo.
echo Enter the full path of the IPA file.
echo Tip: You can drag the .ipa file into this window, then press Enter.
set /p "IPA_FILE_PATH=IPA file path: "
if not defined IPA_FILE_PATH (
    echo [ERROR] IPA file path cannot be empty.
    goto input_ipa_path
)

set "IPA_FILE_PATH=%IPA_FILE_PATH:"=%"

if not exist "%IPA_FILE_PATH%" (
    echo [ERROR] File not found: "%IPA_FILE_PATH%"
    goto input_ipa_path
)

if /i not "%IPA_FILE_PATH:~-4%"==".ipa" (
    echo [ERROR] The selected file is not an .ipa file: "%IPA_FILE_PATH%"
    goto input_ipa_path
)

echo.
echo ========================================
echo Confirm upload information:
echo   Apple ID : "%APPLE_ID%"
echo   Password : entered, not printed here
echo   IPA file : "%IPA_FILE_PATH%"
echo   Tool     : "%IOS_UPLOADER_CMD%"
echo ========================================
echo.
choice /C YN /M "Start upload"
if errorlevel 2 (
    echo Upload canceled.
    echo.
    pause
    exit /b 0
)

echo.
echo Uploading. This can take a while for large IPA files.
echo ----------------------------------------
call "%IOS_UPLOADER_CMD%" -u "%APPLE_ID%" -p "%APP_SPECIFIC_PASSWORD%" -f "%IPA_FILE_PATH%"
set "UPLOAD_EXIT_CODE=%ERRORLEVEL%"
echo ----------------------------------------

echo.
if "%UPLOAD_EXIT_CODE%"=="0" (
    echo ========================================
    echo          Upload command succeeded
    echo ========================================
) else (
    echo ========================================
    echo          Upload failed
    echo ========================================
    echo [EXIT CODE] %UPLOAD_EXIT_CODE%
    echo [HINT] Check Apple ID, app-specific password, IPA signing, network, and App Store Connect permission.
)

echo.
pause
exit /b %UPLOAD_EXIT_CODE%
