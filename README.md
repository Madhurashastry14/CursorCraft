# CursorDesign

CursorDesign is a lightweight, user-scoped collection of animated cursor packs for Windows 10 and Windows 11. The universal installer discovers packs in `Design/`, so adding a compatible pack does not require changing the installer.

## Cursor gallery

|                          Constellation                          |                          Ember                          |                          Glow                          |
| :-------------------------------------------------------------: | :-----------------------------------------------------: | :----------------------------------------------------: |
| <img src="Design/constellation-cursor/preview.gif" width="250"> | <img src="Design/ember-cursor/preview.gif" width="250"> | <img src="Design/glow-cursor/preview.gif" width="250"> |

|                          Neon                          |                          Pearl                          |
| :----------------------------------------------------: | :-----------------------------------------------------: |
| <img src="Design/neon-cursor/preview.gif" width="250"> | <img src="Design/pearl-cursor/preview.gif" width="250"> |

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
