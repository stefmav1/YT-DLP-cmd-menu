@echo off
setlocal EnableExtensions
chcp 65001 >nul
mode con cols=78 lines=40 >nul 2>&1
title YT-DLP Downloader

:: ---- Settings -------------------------------------------------
set "OUTDIR=%USERPROFILE%\Downloads\yt-dlp"
set "SUBLANGS=en.*"
:: 0 = clean progress screen (default), 1 = raw yt-dlp log output
set "SHOWLOG=0"
:: ---------------------------------------------------------------

set "SELF=%~f0"
set "QFILE=%TEMP%\ytdlp_queue.txt"

:: ESC character for ANSI colors (Windows 10+)
for /f %%a in ('echo prompt $E ^| cmd') do set "ESC=%%a"

:: Theme: red + pure white only
set "RED=%ESC%[38;2;255;0;0m"
set "WHT=%ESC%[1;38;2;255;255;255m"
set "BADGE=%ESC%[48;2;255;0;0m%ESC%[1;38;2;255;255;255m"
set "RST=%ESC%[0m"
set "LINE=%RED%━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%RST%"

where yt-dlp >nul 2>&1
if errorlevel 1 goto noYtdlp

:: ---------------------------------------------------------------
::  Main menu
:: ---------------------------------------------------------------
:menu
cls
title YT-DLP Downloader - Main Menu
set "LOGTXT=%RED%OFF%RST%"
if "%SHOWLOG%"=="1" set "LOGTXT=%BADGE% ON %RST%"
echo.
call :banner
echo.
echo   %LINE%
echo.
call :item 1 "Download Video            " "best quality, MP4"
echo.
call :item 2 "Video + Subtitles         " "best quality, MP4, embedded subs"
echo.
call :item 3 "Download as MP3           " "best quality"
echo.
call :item 4 "MP3 + Cover Art + Tags    " "best quality, thumbnail, metadata"
echo.
call :item 5 "Multiple MP3s             " "paste many links, type ok"
echo.
call :item 6 "Multiple MP3s + Art + Tags" "same, with cover art and tags"
echo.
call :item 7 "Raw yt-dlp Log            " "full log output: %LOGTXT%"
echo.
echo   %LINE%
echo   %RED% Saving to:%RST% %WHT%%OUTDIR%%RST%
echo   %LINE%
echo.
choice /c 1234567 /n /m "  Select an option [1-7]: "
set "K=%errorlevel%"
if "%K%"=="1" goto video
if "%K%"=="2" goto video_subs
if "%K%"=="3" goto mp3
if "%K%"=="4" goto mp3_tags
if "%K%"=="5" goto multi_mp3
if "%K%"=="6" goto multi_mp3_tags
if "%K%"=="7" goto togglelog
goto menu

:: ---------------------------------------------------------------
::  Single download modes
:: ---------------------------------------------------------------
:video
set "MODE=Video - Best quality MP4"
set ARGS=-f "bv*+ba/b" --merge-output-format mp4
call :getUrl
if errorlevel 1 goto menu
goto run

:video_subs
set "MODE=Video + Subtitles - Best quality MP4"
set ARGS=-f "bv*+ba/b" --merge-output-format mp4 --embed-subs --sub-langs "%SUBLANGS%"
call :getUrl
if errorlevel 1 goto menu
goto run

:mp3
set "MODE=Audio - Best quality MP3"
set ARGS=-f "ba/b" -x --audio-format mp3 --audio-quality 0
call :getUrl
if errorlevel 1 goto menu
goto run

:mp3_tags
set "MODE=Audio + Cover art + Tags - Best quality MP3"
set ARGS=-f "ba/b" -x --audio-format mp3 --audio-quality 0 --embed-thumbnail --convert-thumbnails jpg --embed-metadata
call :getUrl
if errorlevel 1 goto menu
goto run

:: ---------------------------------------------------------------
::  Multiple MP3 modes (queue)
:: ---------------------------------------------------------------
:multi_mp3
set "MODE=Multiple MP3s - Best quality"
set ARGS=-f "ba/b" -x --audio-format mp3 --audio-quality 0
goto collect

:multi_mp3_tags
set "MODE=Multiple MP3s + Cover art + Tags - Best quality"
set ARGS=-f "ba/b" -x --audio-format mp3 --audio-quality 0 --embed-thumbnail --convert-thumbnails jpg --embed-metadata
goto collect

:collect
cls
title YT-DLP Downloader - Queue
if exist "%QFILE%" del "%QFILE%" >nul 2>&1
set "COUNT=0"
echo.
call :banner
echo.
echo   %LINE%
echo   %BADGE%  QUEUE  %RST%  %WHT%%MODE%%RST%
echo   %LINE%
echo.
echo   %WHT%Paste each link on its own line and press Enter.%RST%
echo   %WHT%Type%RST% %RED%ok%RST% %WHT%when you are done to start downloading.%RST%
echo   %WHT%Type%RST% %RED%back%RST% %WHT%to cancel.%RST%
echo.
:collectLoop
set "L="
set /a "NEXT=COUNT+1"
set /p "L=  %RED%Link %NEXT%%WHT% > "
if not defined L goto collectLoop
set "L=%L:"=%"
if not defined L goto collectLoop
if /i "%L: =%"=="ok" goto collectDone
if /i "%L: =%"=="back" goto menu
call :addLink
set /a "COUNT+=1"
goto collectLoop

:collectDone
<nul set /p "=%RST%"
if "%COUNT%"=="0" goto menu
set "OKN=0"
set "FAILN=0"
set "IDX=0"
cls
title YT-DLP Downloader - Downloading Queue
echo.
call :banner
echo.
echo   %BADGE%  QUEUE  %RST%  %WHT%%MODE%%RST%
echo   %RED%Destination%RST%  %WHT%%OUTDIR%%RST%
echo   %RED%Items%RST%        %WHT%%COUNT%%RST%
echo.
echo   %LINE%
for /f "usebackq delims=" %%U in ("%QFILE%") do (
    set "URL=%%U"
    call :queueItem
)
echo.
echo   %LINE%
echo.
if not "%FAILN%"=="0" goto queueFail
title YT-DLP Downloader - Done
echo   %ESC%[48;2;255;255;255m%ESC%[1;38;2;255;0;0m  DONE  %RST%  %WHT%All %OKN% of %COUNT% downloaded%RST%
goto queueEnd
:queueFail
title YT-DLP Downloader - Done with errors
echo   %BADGE%  FAILED  %RST%  %WHT%%OKN% succeeded, %FAILN% failed%RST%
:queueEnd
echo   %RED%Saved in%RST%  %WHT%%OUTDIR%%RST%
echo.
echo   %WHT%Press any key to return to the menu...%RST%
pause >nul
del "%QFILE%" >nul 2>&1
goto menu

:togglelog
if "%SHOWLOG%"=="1" goto logoff
set "SHOWLOG=1"
goto menu
:logoff
set "SHOWLOG=0"
goto menu

:: ---------------------------------------------------------------
::  Run a single download screen
:: ---------------------------------------------------------------
:run
cls
title YT-DLP Downloader - Downloading
echo.
call :banner
echo.
echo   %BADGE%  DOWNLOAD  %RST%  %WHT%%MODE%%RST%
echo   %RED%Destination%RST%  %WHT%%OUTDIR%%RST%
echo.
echo   %LINE%
echo.
call :download

:done
echo.
echo   %LINE%
echo.
if not "%RC%"=="0" goto failed
title YT-DLP Downloader - Done
echo   %ESC%[48;2;255;255;255m%ESC%[1;38;2;255;0;0m  DONE  %RST%  %WHT%Finished successfully%RST%
echo   %RED%Saved in%RST%  %WHT%%OUTDIR%%RST%
goto doneEnd
:failed
title YT-DLP Downloader - Error
echo   %BADGE%  FAILED  %RST%  %WHT%Something went wrong%RST%
echo   %WHT%Check the messages above, or enable the raw log from the menu.%RST%
:doneEnd
echo.
echo   %WHT%Press any key to return to the menu...%RST%
pause >nul
goto menu

:: ---------------------------------------------------------------
::  Missing yt-dlp
:: ---------------------------------------------------------------
:noYtdlp
cls
title YT-DLP Downloader - Error
echo.
echo   %BADGE%  ERROR  %RST%
echo.
echo   %WHT%yt-dlp was not found.%RST%
echo   %WHT%Put yt-dlp.exe in the same folder as this script, or add it to PATH.%RST%
echo.
pause
exit /b 1

:: ===============================================================
::  Subroutines
:: ===============================================================

:: Runs yt-dlp for %URL% with %ARGS%. Sets RC (0 = success).
:download
if "%SHOWLOG%"=="1" goto downloadRaw
:: Clean mode: yt-dlp runs quietly and a small PowerShell renderer (bottom of
:: this file) draws the title, duration, progress bar, speed, ETA and size.
set "PYTHONIOENCODING=utf-8"
<nul set /p "=%ESC%[?25l"
yt-dlp %ARGS% --quiet --no-warnings --progress --newline --no-simulate -P "%OUTDIR%" -o "%%(title)s [%%(id)s].%%(ext)s" ^
 --progress-template "download:DL|%%(progress.status)s|%%(progress.downloaded_bytes)s|%%(progress.total_bytes)s|%%(progress.total_bytes_estimate)s|%%(progress.speed)s|%%(progress.eta)s|%%(progress.filename)s" ^
 --progress-template "postprocess:PP|%%(progress.status)s|%%(progress.postprocessor)s" ^
 --print "before_dl:TITLE|%%(duration_string)s|%%(title)s" --print "after_move:FILE|%%(filepath)s" ^
 "%URL%" 2>&1 | powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText($env:SELF); Invoke-Expression ($s.Substring($s.IndexOf('#'+'PSBEGIN')))"
set "RC=%errorlevel%"
<nul set /p "=%ESC%[?25h"
exit /b
:downloadRaw
yt-dlp %ARGS% -P "%OUTDIR%" -o "%%(title)s [%%(id)s].%%(ext)s" "%URL%"
set "RC=%errorlevel%"
echo %RST%
exit /b

:: Appends the link in %L% to the queue file (safe for & in URLs)
:addLink
setlocal EnableDelayedExpansion
>>"%QFILE%" echo(!L!
endlocal
exit /b

:: One item of the queue
:queueItem
set /a "IDX+=1"
echo.
echo   %BADGE% %IDX% / %COUNT% %RST%
echo.
call :download
if "%RC%"=="0" goto queueItemOk
set /a "FAILN+=1"
exit /b
:queueItemOk
set /a "OKN+=1"
exit /b

:banner
echo   %RED%██   ██  ███████         ██████   ██       ██████ %RST%
echo   %RED% ██ ██      ██           ██   ██  ██       ██   ██%RST%
echo   %RED%  ███       ██    █████  ██   ██  ██       ██████ %RST%
echo   %RED%   ██       ██           ██   ██  ██       ██     %RST%
echo   %RED%   ██       ██           ██████   ███████  ██     %RST%
echo.
echo   %BADGE%  YouTube  %RST% %WHT%Downloader%RST%  %RED%-%RST%  %WHT%powered by yt-dlp%RST%
exit /b

:: Menu row: item <key> "<title>" "<description>"
:item
echo     %BADGE% %~1 %RST%  %WHT%%~2%RST% %ESC%[0;38;2;255;255;255m%~3%RST%
exit /b

:: Ask for a link. Returns errorlevel 1 if left empty.
:getUrl
cls
title YT-DLP Downloader - Paste Link
set "URL="
echo.
call :banner
echo.
echo   %LINE%
echo   %RED% Mode:%RST% %WHT%%MODE%%RST%
echo   %LINE%
echo.
set /p "URL=  %RED%>%WHT% Paste the link %ESC%[0;38;2;255;255;255m(leave empty to go back)%WHT%: "
<nul set /p "=%RST%"
if not defined URL exit /b 1
set "URL=%URL:"=%"
exit /b 0

#PSBEGIN
# ---------------------------------------------------------------
#  Progress renderer. Reads yt-dlp's machine-readable lines from the pipe
#  and draws title, duration, bar, speed, ETA and size.
#  cmd.exe never reaches this part of the file.
# ---------------------------------------------------------------
$ErrorActionPreference = 'SilentlyContinue'
$e   = [char]27
$blk = [string][char]0x2588
$ci  = [Globalization.CultureInfo]::InvariantCulture
try { [Console]::InputEncoding = [Text.Encoding]::UTF8 } catch {}

$rd = "$e[38;2;255;0;0m"
$wh = "$e[1;38;2;255;255;255m"
$r  = "$e[0m"

$W = 40
$script:part   = 0
$script:cur    = ''
$script:drawn  = $false
$script:err    = $false
$script:lastpp = ''
$script:sw     = [Diagnostics.Stopwatch]::StartNew()
$script:last   = -1000

function Num($s) {
  $d = 0.0
  if ([double]::TryParse([string]$s, [Globalization.NumberStyles]::Float, $ci, [ref]$d)) { return $d }
  return $null
}
function Sz($b) {
  if ($b -eq $null) { $b = 0 }
  if ($b -ge 1GB) { return [string]::Format($ci, '{0:0.00} GiB', $b / 1GB) }
  if ($b -ge 1MB) { return [string]::Format($ci, '{0:0.0} MiB', $b / 1MB) }
  return [string]::Format($ci, '{0:0} KiB', $b / 1KB)
}
function Tm($s) {
  if ($s -eq $null) { return '--:--' }
  $s = [int]$s
  $h = [math]::Floor($s / 3600); $m = [math]::Floor(($s % 3600) / 60); $x = $s % 60
  if ($h -gt 0) { return ('{0}:{1:00}:{2:00}' -f $h, $m, $x) }
  return ('{0:00}:{1:00}' -f $m, $x)
}
function Cut($t, $n) {
  if ($t.Length -gt $n) { return $t.Substring(0, $n - 3) + '...' }
  return $t
}
function Bar($p) {
  $n = [int][math]::Floor($W * $p / 100)
  if ($n -gt $W) { $n = $W }
  return "$e[38;2;255;0;0m" + ($blk * $n) + "$e[38;2;70;0;0m" + ($blk * ($W - $n)) + $r
}
function Draw($p, $dl, $total, $spd, $eta, $final) {
  $label = "Downloading  part $($script:part)"
  if ($final) { $label = "Completed    part $($script:part)" }
  $pp = 0
  $pct = '  ... '
  if ($p -ne $null) { $pp = $p; $pct = [string]::Format($ci, '{0,5:0.0}%', $p) }
  $sp = '-'
  if ($spd) { $sp = (Sz $spd) + '/s' }
  $sz = Sz $dl
  if ($total) { $sz = $sz + ' / ' + (Sz $total) }
  $l1 = "  $rd$blk$r $wh$label$r$e[K"
  $l2 = "  $(Bar $pp)  $wh$pct$r$e[K"
  $l3 = "  ${rd}Speed$r $wh$sp$r    ${rd}ETA$r $wh$(Tm $eta)$r    ${rd}Size$r $wh$sz$r$e[K"
  $out = ''
  if ($script:drawn) { $out = "$e[3A`r" }
  $out += $l1 + "`n" + $l2 + "`n" + $l3 + "`n"
  [Console]::Write($out)
  $script:drawn = $true
}

while (($line = [Console]::In.ReadLine()) -ne $null) {
  $line = $line.Trim()
  if ($line -eq '') { continue }

  if ($line.StartsWith('DL|')) {
    $f = $line -split '\|', 8
    $fn = $f[7]
    if ($fn -ne $script:cur) { $script:cur = $fn; $script:part++; $script:drawn = $false }
    $dl = Num $f[2]
    if ($dl -eq $null) { $dl = 0 }
    $tot = Num $f[3]
    if ($tot -eq $null) { $tot = Num $f[4] }
    $spd = Num $f[5]
    $eta = Num $f[6]
    $p = $null
    if ($tot -ne $null -and $tot -gt 0) { $p = [math]::Min(100, 100 * $dl / $tot) }
    $fin = ($f[1] -eq 'finished')
    if ($fin) { $p = 100; if ($tot -eq $null) { $tot = $dl } }
    if ($fin -or ($script:sw.ElapsedMilliseconds - $script:last) -ge 120) {
      Draw $p $dl $tot $spd $eta $fin
      $script:last = $script:sw.ElapsedMilliseconds
    }
    continue
  }

  if ($line.StartsWith('TITLE|')) {
    $f = $line -split '\|', 3
    $dur = $f[1]
    if ($dur -eq 'NA' -or $dur -eq '') { $dur = 'unknown' }
    $script:part = 0; $script:cur = ''; $script:drawn = $false; $script:lastpp = ''
    [Console]::WriteLine("  ${rd}Title   $r $wh$(Cut ($f[2]) 62)$r")
    [Console]::WriteLine("  ${rd}Length  $r $wh$dur$r")
    [Console]::WriteLine('')
    continue
  }

  if ($line.StartsWith('PP|')) {
    $f = $line -split '\|', 3
    if ($f[1] -eq 'started') {
      $n = ''
      if ($f[2] -like '*Merger*') { $n = 'Merging video and audio' }
      elseif ($f[2] -like '*ExtractAudio*') { $n = 'Converting audio to MP3' }
      elseif ($f[2] -like '*Thumbnail*') { $n = 'Processing cover art' }
      elseif ($f[2] -like '*Metadata*') { $n = 'Writing tags' }
      elseif ($f[2] -like '*Subtitle*') { $n = 'Embedding subtitles' }
      elseif ($f[2] -like '*MoveFiles*') { $n = '' }
      else { $n = $f[2] }
      if ($n -ne '' -and $n -ne $script:lastpp) {
        [Console]::WriteLine("  $rd$blk$r $wh$n...$r")
        $script:lastpp = $n
        $script:drawn = $false
      }
    }
    continue
  }

  if ($line.StartsWith('FILE|')) {
    $name = [IO.Path]::GetFileName($line.Substring(5))
    [Console]::WriteLine('')
    [Console]::WriteLine("  ${rd}Saved   $r $wh$(Cut $name 62)$r")
    $script:drawn = $false
    continue
  }

  if ($line -match '^ERROR') {
    $script:err = $true
    $msg = $line -replace '^ERROR:\s*', ''
    [Console]::WriteLine("  ${rd}Error   $r $wh$msg$r")
    $script:drawn = $false
    continue
  }
}

if ($script:err) { exit 1 } else { exit 0 }
