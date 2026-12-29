@echo off
setlocal DisableDelayedExpansion
REM ====================================================================
REM InstallZipTools.bat - Installs ZipTools files to Clarion directories
REM ====================================================================
REM Paths may contain brackets, e.g. "Program Files (x86)", so do not put
REM them inside bracketed IF or FOR blocks.

REM Check if ClarionPath parameter was provided
if "%~1"=="" goto :Usage
if not "%~2"=="" goto :Usage

set "ClarionPath=%~1"
set "BinPath=%ClarionPath%\Accessory\bin"
set "LibsrcPath=%ClarionPath%\Accessory\Libsrc\win"
set "TemplatePath=%ClarionPath%\Accessory\Template\win"
REM Files are copied from the folder holding this script, not the current directory
set "SourcePath=%~dp0"
set "Failed="

REM Verify directories exist
set "Missing=%BinPath%"
if not exist "%BinPath%\" goto :MissingDir
set "Missing=%LibsrcPath%"
if not exist "%LibsrcPath%\" goto :MissingDir
set "Missing=%TemplatePath%"
if not exist "%TemplatePath%\" goto :MissingDir

echo Installing ZipTools to "%ClarionPath%"...

REM Check if zlib DLLs already exist and prompt before overwriting
echo Checking for existing zlib DLLs...
call :InstallDll zlib1.dll
call :InstallDll zlibwapi.dll

REM Copy INC and CLW files to Accessory\Libsrc\win (excluding ZipClassTesting files)
echo Copying INC and CLW files to "%LibsrcPath%"...
if not exist "%SourcePath%*.inc" set "Failed=1" & echo ERROR: No INC files found in "%SourcePath%"
if not exist "%SourcePath%*.clw" set "Failed=1" & echo ERROR: No CLW files found in "%SourcePath%"
REM "call" expands its arguments a second time, which breaks paths containing
REM ^ or %%, so the destination is passed to CopyFile in a variable
set "Dest=%LibsrcPath%"
for %%F in ("%SourcePath%*.inc" "%SourcePath%*.clw") do if /I not "%%~nF"=="ZipClassTesting" call :CopyFile "%%~nxF"

REM Copy TPL file to Accessory\Template\win
echo Copying TPL file to "%TemplatePath%"...
set "Dest=%TemplatePath%"
call :CopyFile ZipTools.tpl

if defined Failed goto :InstallFailed

REM Remove old renamed files from previous versions
echo Removing obsolete files from previous versions...
if exist "%LibsrcPath%\CZipClass.inc" del /Q "%LibsrcPath%\CZipClass.inc" > nul
if exist "%LibsrcPath%\CZipClass.clw" del /Q "%LibsrcPath%\CZipClass.clw" > nul
if exist "%LibsrcPath%\FileUtilitiesClass.inc" del /Q "%LibsrcPath%\FileUtilitiesClass.inc" > nul
if exist "%LibsrcPath%\FileUtilitiesClass.clw" del /Q "%LibsrcPath%\FileUtilitiesClass.clw" > nul

echo Installation complete!
exit /b 0

REM --------------------------------------------------------------------
REM InstallDll name - copies a DLL to BinPath, asking before overwriting
:InstallDll
if not exist "%BinPath%\%1" goto :InstallDllCopy
echo WARNING: %1 already exists in "%BinPath%"
set "Overwrite="
set /p "Overwrite=Do you want to overwrite the existing %1? This may affect compatibility with other tools. (Y/N): "
REM Keep "2>nul" first: written after the name, "set" searches for "Overwrite "
2>nul set Overwrite| findstr /I /X /C:"Overwrite=Y" > nul
if errorlevel 1 echo Skipping %1 installation.& exit /b 0
:InstallDllCopy
echo Copying %1 to "%BinPath%"...
set "Dest=%BinPath%"
call :CopyFile %1
exit /b 0

REM --------------------------------------------------------------------
REM CopyFile name - copies one file from SourcePath to Dest, noting failures
:CopyFile
copy /Y "%SourcePath%%~1" "%Dest%\" > nul
if errorlevel 1 set "Failed=1" & echo ERROR: Failed to copy %~1 to "%Dest%"
exit /b 0

:Usage
echo ERROR: One ClarionPath parameter is required. Put quotes around a path with spaces.
echo Usage: InstallZipTools.bat ClarionPath
echo Example: InstallZipTools.bat "C:\Clarion\Clarion11.1"
exit /b 1

:MissingDir
echo ERROR: Directory not found: "%Missing%"
exit /b 1

:InstallFailed
echo ERROR: Installation failed. One or more files were not copied.
exit /b 1
