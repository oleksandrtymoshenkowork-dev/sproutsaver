@echo off
chcp 65001 >nul
title Sprout Saver setup
rem Установщик «по ссылке»: скачивает из открытого репозитория последнюю версию Sprout Saver и ставит её.
rem Это шаблон: tools\make_package.py подставляет язык, тексты и репозиторий и кладёт готовые файлы в dist\
rem (Встановити / Установить / Install Sprout Saver.bat); их же раздаёт сайт. Команда PowerShell — только латиница.
rem В текстах нельзя скобки: они внутри блока if.
echo Downloading the latest Sprout Saver...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor 3072; $zip=Join-Path $env:TEMP 'sprout-setup.zip'; $dir=Join-Path $env:TEMP 'sprout-setup'; try { Invoke-WebRequest -UseBasicParsing -UserAgent 'SproutSaver' -Headers @{'Cache-Control'='no-cache'} -Uri 'https://raw.githubusercontent.com/oleksandrtymoshenkowork-dev/sproutsaver/main/release/SproutSaver.zip' -OutFile $zip } catch { Write-Host $_.Exception.Message; exit 2 }; if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }; Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::ExtractToDirectory($zip, $dir); Remove-Item $zip; $setup = Get-ChildItem $dir -Recurse -Filter install.ps1 | Select-Object -First 1; & $setup.FullName -Lang en"
if errorlevel 2 (
  echo.
  echo Could not download from GitHub.
  echo Check the internet connection and run this file again.
  echo Still not working? Send a screenshot of this window to the person who sent you the file.
)
echo.
pause
