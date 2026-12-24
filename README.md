# CursorCraft

CursorCraft is a lightweight, user-scoped collection of animated cursor packs for Windows 10 and Windows 11.

## Cursor Gallery

Browse the available cursor packs to view their animated previews and cursor files.

| Cursor Pack   | Preview                                                                                           |
| ------------- | ------------------------------------------------------------------------------------------------- |
| Blue Flower   | [![Blue Flower preview](Design/blue-flower-cursor/preview.gif)](Design/blue-flower-cursor/)       |
| Constellation | [![Constellation preview](Design/constellation-cursor/preview.gif)](Design/constellation-cursor/) |
| Electric      | [![Electric preview](Design/electric-cursor/preview.gif)](Design/electric-cursor/)                |
| Ember         | [![Ember preview](Design/ember-cursor/preview.gif)](Design/ember-cursor/)                         |
| Glow          | [![Glow preview](Design/glow-cursor/preview.gif)](Design/glow-cursor/)                            |
| Gyro          | [![Gyro preview](Design/gyro-cursor/preview.gif)](Design/gyro-cursor/)                            |
| Mercury       | [![Mercury preview](Design/mercury-cursor/preview.gif)](Design/mercury-cursor/)                   |
| Neon          | [![Neon preview](Design/neon-cursor/preview.gif)](Design/neon-cursor/)                            |
| Night Sky     | [![Night Sky preview](Design/night-sky-cursor/preview.gif)](Design/night-sky-cursor/)             |
| Origami       | [![Origami preview](Design/origami-cursor/preview.gif)](Design/origami-cursor/)                   |
| Pearl         | [![Pearl preview](Design/pearl-cursor/preview.gif)](Design/pearl-cursor/)                         |
| Pink Flower   | [![Pink Flower preview](Design/pink-flower-cursor/preview.gif)](Design/pink-flower-cursor/)       |
| Sword         | [![Sword preview](Design/sword-cursor/preview.gif)](Design/sword-cursor/)                         |
| Water         | [![Water preview](Design/water-cursor/preview.gif)](Design/water-cursor/)                         |

## Install

1. Download or clone this repository.
2. Run `install.bat` and choose a pack from the numbered menu.
3. Windows may display the selected cursors immediately. If not, sign out and back in or reopen Mouse settings.

The installer checks that all five required cursor files are present before installation. It copies the chosen files to `%LOCALAPPDATA%\CursorDesign\Design\<pack-name>\`, saves the original cursor registry values and their types on the first install, then applies the pack for the current Windows user. No administrator privileges or third-party dependencies are required.

The original settings backup is kept when switching between packs, so switching never replaces the settings captured before the first installation.

## Uninstall and restore

Run `uninstall.bat` and confirm the restore prompt. CursorDesign first restores the saved cursor registry values and refreshes the system cursors. It removes the installed cursor files only after that succeeds. If the restore fails, the files and backup are kept so you can retry.

## Compatibility

- Windows 10 and Windows 11
- Windows PowerShell 5.1 (included with Windows)
- Current-user cursor settings; administrator rights are not needed
- Animated `.ani` cursor files

## Contributing a cursor pack

1. Create a uniquely named subdirectory under `Design/`.
2. Add these five non-empty cursor files using the exact filenames:
   - `pointer.ani` — arrow
   - `link.ani` — hand/link
   - `text.ani` — text input
   - `busy.ani` — busy/wait
   - `working.ani` — working in background
3. Add a `preview.gif` and include it in the gallery when contributing a new pack.
4. Keep each design's files and preview together in its own directory.

The installer discovers subdirectories automatically and validates the five cursor files when a pack is selected. No installer changes are needed for new designs.
