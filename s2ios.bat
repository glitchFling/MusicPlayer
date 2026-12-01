@echo off
setlocal EnableExtensions DisableDelayedExpansion

set "repo=glitchFling/MusicPlayer"
set "share=C:\Users\glitc\iCloudDrive\Shared By PC"
set "root=%share%\MusicPlayer"
set "requested=%~1"
set "tag="
set "prerelease="
set "draft="

where gh >nul 2>&1
if errorlevel 1 (
    echo GitHub CLI ^(gh^) is required. 1>&2
    exit /b 1
)

if /i "%requested%"=="stable" goto latestStable
if defined requested goto readRelease
for /f "delims=" %%T in ('gh release list --repo "%repo%" --exclude-drafts --limit 1 --json tagName --jq ".[0].tagName"') do set "requested=%%T"
if not defined requested goto releaseError

:readRelease
for /f "tokens=1,2,3" %%A in ('gh release view --repo "%repo%" --json "tagName,isPrerelease,isDraft" --jq "[.tagName, .isPrerelease, .isDraft] | @tsv" -- "%requested%"') do (
    set "tag=%%A"
    set "prerelease=%%B"
    set "draft=%%C"
)
goto routeRelease

:latestStable
for /f "tokens=1,2,3" %%A in ('gh release view --repo "%repo%" --json "tagName,isPrerelease,isDraft" --jq "[.tagName, .isPrerelease, .isDraft] | @tsv"') do (
    set "tag=%%A"
    set "prerelease=%%B"
    set "draft=%%C"
)

:routeRelease
if not defined tag goto releaseError
if /i not "%draft%"=="false" goto releaseError
set "folder=nightly"
if /i "%prerelease%"=="true" goto download
if /i not "%prerelease%"=="false" goto releaseError
set tag | findstr /r /x "tag=[a-zA-Z0-9][a-zA-Z0-9._-]*" >nul
if errorlevel 1 goto releaseError
set "folder=%tag%"

:download
if not exist "%share%\." (
    echo The shared iCloud folder is unavailable at "%share%". 1>&2
    exit /b 1
)
set "destination=%root%\%folder%"
if not exist "%destination%\." mkdir "%destination%"
if not exist "%destination%\." exit /b 1
set "incoming=%destination%\MusicPlayer.%RANDOM%.%RANDOM%.tmp"

gh release download --repo "%repo%" --pattern "MusicPlayer.ipa" --output "%incoming%" -- "%tag%"
if errorlevel 1 goto downloadError
if not exist "%incoming%" goto downloadError
move /y "%incoming%" "%destination%\MusicPlayer.ipa" >nul
if errorlevel 1 goto downloadError
echo Saved %tag% to "%destination%\MusicPlayer.ipa"
exit /b 0

:downloadError
if exist "%incoming%" del /q "%incoming%"
echo Could not save MusicPlayer.ipa for %tag%. 1>&2
exit /b 1

:releaseError
echo Could not resolve a published MusicPlayer release. 1>&2
echo Usage: s2ios.bat [stable ^| release-tag] 1>&2
exit /b 1
