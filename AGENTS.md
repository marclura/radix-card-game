# Radix Card Game — Agent Instructions

## Project structure
- `app/` — the web application (vanilla HTML/CSS/JS + Stylus/Gulp)
- `docs/setup/` — GMKtec G10 kiosk deployment guide (agent maintains this)
- `AGENTS.md` — this file (agent rules)
- `kilo.json` — Kilo Code project commands

## Build
```
cd app
npm install
npx gulp css    # one-shot CSS compile
npx gulp        # CSS compile + watch
```
Never edit `app/src/css/main.css` directly. Edit `.styl` files and rebuild.

## Coding conventions (from source)
- ES modules — `import`/`export` throughout
- No frameworks — vanilla JS only
- Scene pattern: each scene file exports `el`, `onEnter()`, `onExit()`
- Event handlers added in `onEnter()`, removed in `onExit()` via `handlers` object or `AbortController`
- `document.querySelector` / `document.querySelectorAll` for DOM access
- `Array.prototype.forEach.call()` for HTMLCollection/NodeList iteration
- Audio via `Audio.js` module — `playSound()` returns Promise, `playTickSound()` for rapid overlapped plays, `preloadSounds()` for cache warming
- Stylus: `$`-prefixed variables, nested selectors with `&`, `@extends`
- 2-space indentation throughout (JS, Stylus, HTML)
- Minimal inline comments — match the existing sparse style
- Sound paths in `app/src/js/` use `assets/sounds/...` (relative to page URL)

## Deployment reference
See `docs/setup/gmktec-g10-setup.md` — read it for all kiosk details. Edit it when the setup changes.

## Agent rules
- Do not commit unless explicitly asked
- Do not add external dependencies (keep vanilla)
- Do not edit `app/src/css/main.css` — edit `.styl` files and rebuild
- Do not change structural IDs in `index.html` without understanding the scene lifecycle
- After Stylus edits, verify with `cd app && npx gulp css`
- When editing `docs/setup/gmktec-g10-setup.md`, match the existing style: concise, command-focused, same ordering

## SSH Testing
See `.kilo/agent/ssh-test.md` for remote testing on the GMKtec G10 kiosk.
Before any SSH task, read `docs/setup/gmktec-g10-setup.md` for full hardware/OS/network/autostart context.