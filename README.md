**English** · [Қазақша](README.kk.md) · [Русский](README.ru.md)

# Wheely

A macOS menu bar app that makes the mouse wheel scroll like it does on Windows.
Each wheel notch scrolls a fixed number of lines (3 by default), without macOS
scroll acceleration. Trackpads and the Magic Mouse are not affected.

## Requirements

- macOS 13 or later
- To build from source, Xcode Command Line Tools: `xcode-select --install`

## Installation

1. Download `Wheely.zip` from the [latest release](https://github.com/kazbekov1899/Wheely/releases/latest) and unzip it,
   or build the app yourself:

   ```bash
   git clone https://github.com/kazbekov1899/Wheely.git
   cd Wheely
   ./build.sh
   ```

2. Move `Wheely.app` (in `build` if you built it) to Applications and open it. A mouse icon appears in
   the menu bar; there is no window or Dock icon.
   The downloaded app is not notarized by Apple, so macOS will block the first
   launch. To allow it, go to System Settings → Privacy & Security and click
   “Open Anyway”.
3. Turn Wheely on in System Settings → Privacy & Security → Accessibility.
   If it is not in the list, add it with the “+” button. No restart is needed.

While the icon is dimmed, Wheely is not changing your scrolling: it is either
turned off or missing the permission.

The app is signed locally, so macOS may stop recognizing it after an update or rebuild.
If that happens, remove Wheely from the Accessibility list with the “−” button
and add it again.

## Menu

The menu is currently in Russian only.

| Item | What it does |
| --- | --- |
| **Включено** (Enabled) | Turns Wheely on or off. |
| **Строк за щелчок** (Lines per notch) | From 1 to 10. |
| **Ускорять быструю прокрутку** (Accelerate fast scrolling) | Up to 4×. Off by default, as Windows has no wheel acceleration. |
| **Исключения** (Exclusions) | Apps that keep standard macOS scrolling. The app under the pointer counts, even if it is not active. |
| **Запускать при входе** (Launch at login) | Turn this on after moving the app to Applications. |

## Limitations

- The app you scroll in decides how tall a line is, so the step can vary between apps.
- On wheels that spin freely without notches, the step may be too large. Lower the number of lines.
