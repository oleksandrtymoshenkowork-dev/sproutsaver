@echo off
chcp 65001 >nul
title Встановлення Sprout Saver
rem Установщик «по ссылке»: скачивает из открытого репозитория последнюю версию Sprout Saver и ставит её.
rem Это шаблон: tools\make_package.py подставляет язык, тексты и репозиторий и кладёт готовые файлы в dist\
rem (Встановити / Установить / Install Sprout Saver.bat); их же раздаёт сайт. Команда PowerShell — только латиница.
rem В текстах нельзя скобки: они внутри блока if.
echo Завантажую останню версію Sprout Saver...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor 3072; $zip=Join-Path $env:TEMP 'sprout-setup.zip'; $dir=Join-Path $env:TEMP 'sprout-setup'; try { Invoke-WebRequest -UseBasicParsing -UserAgent 'SproutSaver' -Headers @{'Cache-Control'='no-cache'} -Uri 'https://raw.githubusercontent.com/oleksandrtymoshenkowork-dev/sproutsaver/main/release/SproutSaver.zip' -OutFile $zip } catch { Write-Host $_.Exception.Message; exit 2 }; if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }; Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::ExtractToDirectory($zip, $dir); Remove-Item $zip; $setup = Get-ChildItem $dir -Recurse -Filter install.ps1 | Select-Object -First 1; & $setup.FullName -Lang uk"
if errorlevel 2 (
  echo.
  echo Не вдалося завантажити з GitHub.
  echo Перевірте інтернет і запустіть цей файл ще раз.
  echo Якщо знову не виходить, надішліть знімок цього вікна тому, хто надіслав вам файл.
)
echo.
pause
