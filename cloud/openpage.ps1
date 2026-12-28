# Открывает ли установщик Windows страницу расширений сам: chrome.exe / msedge.exe получает адрес из командной строки,
# как в install.ps1, при закрытом и при уже открытом браузере. Смотрим вкладки через порт отладки (свой профиль).
$list = @(
    @('Chrome', "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", 'chrome://extensions', 9301),
    @('Edge', "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", 'edge://extensions', 9302))
foreach ($b in $list) {
    $name, $exe, $page, $port = $b
    $common = "--user-data-dir=$env:TEMP\p-$name", "--remote-debugging-port=$port", '--no-first-run', '--no-default-browser-check'
    Start-Process $exe ($common + $page)
    Start-Sleep 8
    "$name $((Get-Item $exe).VersionInfo.ProductVersion), был закрыт: " + (((Invoke-RestMethod "http://127.0.0.1:$port/json") | Where-Object type -eq page).url -join ' | ')
    Start-Process $exe ($common + 'https://example.com/')
    Start-Process $exe ($common + $page)
    Start-Sleep 6
    "$name, уже открыт: " + (((Invoke-RestMethod "http://127.0.0.1:$port/json") | Where-Object type -eq page).url -join ' | ')
}
