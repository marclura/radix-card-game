# Radix Card Game

Local 2-player card game on a single screen. Each player uses their own controller (P1 on the left, P2 on the right) to pick a character, place a bet, and draw cards until time runs out.

**Demo:** https://marclura.github.io/radix-card-game/

## Quick Start

```
cd app
npm install
npx gulp
```

Open `app/index.html` in a browser.

## Project Structure

- **`app/`** — web application (HTML, JS, Stylus/Gulp, assets)
- **`docs/setup/`** — GMKtec G10 kiosk deployment guide
- **`plans/`** — upstream planning docs

## Rules

- **Goal:** achieve the highest score within the time limit (90 seconds).
- **Score:** players start at 100 points. Positive cards add points (+5/+10/+15/+20), negative cards subtract them (−5/−10/−15/−20), and special cards give 0 points but modify skills.
- **Bet:** from 2 to 12 chips. The winner receives double their bet in tokens.
- **Characters:** 6 teams, each with 4 skills (strength, discipline, strategy, luck) that evolve during the match based on the cards drawn.
- **Turns:** players take turns drawing from one of the 3 decks on their controller.

## Game Phases

1. **Welcome** — Both players press "Start" to begin a new match.
2. **Character Select** — Each player browses and picks a character from the shared roster.
3. **Bet** — Players set their bet (2–12) and confirm.
4. **Game Play** — Players take turns drawing from the deck: cards reveal points and messages, while score and skills update in real time. A countdown timer ends the phase.
5. **Winner** — The player with the highest score wins and earns double their bet in tokens; ties are possible. From here the game restarts.

## Build / Dev

Styles are written in Stylus and compiled with Gulp:

- `npx gulp css` — one-shot CSS compile
- `npx gulp` — build + watch loop

Compiles `app/src/stylus/main.styl` → `app/src/css/main.css` with sourcemaps. JS is served directly as ES6 modules.

## Deployment

See `docs/setup/gmktec-g10-setup.md` for kiosk deployment on GMKtec G10 hardware.