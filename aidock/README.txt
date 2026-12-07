AI DOCK
=======
1. Unzip this folder (right-click > Extract All).
2. Double-click Install.cmd.
   The dock appears on the right of your main screen and starts at every log-in.

Using it
- Click a tile to open that app in your browser.
- + adds an app. Right-click a tile to remove it.
- The (three-line) button opens options: edit the app list in Notepad, reload,
  turn "Start when I log in" on/off, close the dock.
- In apps.json, "label" is the short text on the tile and "color" is any #RRGGBB colour.
  After editing, choose Reload apps.

It sits behind your windows on the desktop, like a sticky note, with no taskbar icon.
Win+D (show desktop) hides it like everything else; press Win+D again to bring it back.

Files live in %LOCALAPPDATA%\AIDock. If the dock does not appear, look for error.log there.
To remove it, double-click Uninstall.cmd.
