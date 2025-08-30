# IGClient (macOS menubar MVP)

A lightweight macOS menubar app that generates and detects IG glyphs in clipboard and files, and logs sightings to a local SQLite database.

## Features
- Generate stable glyphs like `[[IG:7J4F-KMM3-9X2H]]` for ideas.
- Clipboard watcher: detects glyphs when you copy/paste and logs app context.
- File watcher: monitors `~/IGWatch` for glyphs in filenames or small text files, plus `.ig.txt` sidecar tags.
- Local SQLite store: ideas, glyphs, sightings; no cloud required.

## Build and Run
- Open with Xcode: `open -a Xcode ~/code/igclient`
  - Select the `IGClientApp` scheme and run.
- Or via SwiftPM: `cd ~/code/igclient && swift run IGClientApp`

### First Run Permissions
- Accessibility: Needed to read frontmost window title (for context). The app will prompt. Grant in System Settings → Privacy & Security → Accessibility.
- Files: The app watches `~/IGWatch`. Create files there to tag via filenames or `.ig.txt` sidecars.

## Usage
- Menubar icon → New Idea (Copy Glyph): Enter an optional title. The app creates an idea + glyph and copies it to your clipboard.
- Paste the glyph anywhere. The clipboard watcher records a sighting with app name and window title.
- Tag a folder/file: create a file named like `Prospect [[IG:XXXX-XXXX-XXXX-XXXX]].txt` in `~/IGWatch`, or drop a `something.ig.txt` containing just the glyph.
- Open Watch Folder / Database Folder from the menu to inspect.

## Data Locations
- Watch folder: `~/IGWatch`
- Database: `~/Library/Application Support/IGClient/igclient.sqlite3`

## Glyph Format
- Canonical: `[[IG:XXXX-XXXX-XXXX-XXXX]]` (Crockford Base32, 80-bit payload). Optional `-CC` checksum.
- Regex (strict): `\\[\\[IG:([A-Z2-7]{4}-){3}[A-Z2-7]{4}(-[A-Z2-7]{1,2})?\\]\\]`

## Notes
- URL capture from browsers is not automatic in MVP. For robust URLs, a tiny browser extension can be added later.
- Image OCR is not automatic; can be added on-demand in a future version.

## Troubleshooting
- No window titles logged: Ensure Accessibility permission is granted for the built binary (Xcode may place each run at a different path; re-grant if needed).
- No file events: Ensure you’re creating files under `~/IGWatch`. Large/binary files are ignored; small text files are sampled up to 64KB.

## Roadmap
- Localhost read-only API for “nearest AI”.
- Browser extension to capture URL/title.
- Idea versions and aliases management UI.
- Graph links between glyphs (branching/collaboration).
