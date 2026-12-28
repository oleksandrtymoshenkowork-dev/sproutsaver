# Sprout Saver

Розширення для браузера: завантаження відео й музики з YouTube, Instagram, TikTok, курсів та інших сайтів.
Працює на Windows, macOS і Linux у Chrome, Edge та Opera.

Встановлення та інструкція з картинками (українською, російською, англійською):
https://oleksandrtymoshenkowork-dev.github.io/sproutsaver/

Тут лежать сайт, інсталятори (`install/`) і готовий пакет (`release/`), з якого розширення оновлюється саме.

## Install from the command line (for terminals, servers and AI agents)

macOS 12+ and Linux (x86-64, ARM64; glibc). No administrator rights, do not use `sudo`:

```sh
curl -fsSL https://oleksandrtymoshenkowork-dev.github.io/sproutsaver/install.sh | sh -s en
```

`en` is the language of the messages: `uk`, `ru` or `en`. About 150 MB is downloaded. Everything goes into one folder:
`~/Library/Application Support/SproutSaver` on macOS, `~/.local/share/SproutSaver` on Linux.
Running the command again updates and repairs the installation.

Windows 10 and 11: download and run
https://oleksandrtymoshenkowork-dev.github.io/sproutsaver/install/SproutSaver-en.bat
(about 300 MB, into `%LOCALAPPDATA%\SproutSaver`; it waits for a key press at the end).

### Download from the terminal (macOS and Linux, no browser needed)

```sh
~/.local/bin/sproutsaver "https://..."          # video, best quality, MP4
~/.local/bin/sproutsaver "https://..." --mp3    # audio only
~/.local/bin/sproutsaver "https://..." --to DIR # into another folder; the default is the current one
~/.local/bin/sproutsaver --version
~/.local/bin/sproutsaver --remove               # uninstall
```

If installed as root, the command is `/usr/local/bin/sproutsaver`. It prints the paths of the finished files, exits with a
non-zero code on failure and passes all other options to [yt-dlp](https://github.com/yt-dlp/yt-dlp).
YouTube often refuses rented servers without a sign-in; other sites work.

### Add the extension to the browser

Browsers do not let programs do this step, the person does it once: open `chrome://extensions` (Edge: `edge://extensions`),
turn on Developer mode, click "Load unpacked" and choose the `extension` folder inside the installation folder.
The browser must not come from Snap or Flatpak.
