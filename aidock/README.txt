AI DOCK
=======
1. Unzip this folder (right-click > Extract All).
2. Double-click Install.cmd.
   The dock appears on the right of your main screen and starts at every log-in.

Using it
- Click a tile to open that app. If you have installed it as an app (a desktop or
  Start menu shortcut), it opens the app window and shows its real icon; otherwise it
  opens in your browser. Right-click a tile for "Open in browser tab".
- It sits still when idle (almost no CPU) and wakes up and animates when you hover.
- + adds an app. Right-click a tile to remove it.
- The (three-line) button opens options: edit the app list in Notepad, reload,
  turn "Start when I log in" on/off, close the dock.
- In apps.json, "label" is the short text on the tile and "color" is any #RRGGBB colour and
  "match" is part of the installed shortcut's name.
  After editing, choose Reload apps.

If you close the dock, reopen it from the Start menu: search for "AI Dock".

It sits behind your windows on the desktop, like a sticky note, with no taskbar icon.
Win+D (show desktop) hides it like everything else; press Win+D again to bring it back.

Files live in %LOCALAPPDATA%\AIDock, with a copy in N:\AIDock so the dock
follows you to any school computer you log into (it sets itself up there on first log-in). If the dock does not appear, look for error.log there.
To remove it, double-click Uninstall.cmd.
