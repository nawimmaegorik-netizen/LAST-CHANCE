# LAST CHANCE — Prototype 0.3

An original Godot 4 mobile-first card-game prototype for the fictional game mode ZERO CHANCE.

## Current prototype
- Landscape 2D table interface.
- Starting stamina: 5 for each side.
- A 12-card pool; each side receives 3 cards per round.
- Three-round match.
- Local heuristic opponent.
- Card effects: Mirror, Void, Oracle, Jester, Debt, Fate.
- One-use Eye of Truth item.
- Non-redeemable in-game score points; no wagers, real-money betting, or prizes.
- A lost match automatically restarts after a short result screen.

## Run
1. Install Godot 4.3 or later.
2. Import this folder using project.godot.
3. Press F6/F5 or use Project > Run.

## Android APK
The GitHub Actions workflow **Build Android APK** exports a debug APK on every push to `main`, and can also be started manually from the Actions tab. Download the `LAST-CHANCE-Android-debug` artifact from a successful run.

The APK is a test build, not a Play Store release. CI uses a temporary debug signing key; it is not intended for publishing.

## Prototype rules / temporary balance assumptions
- Losing a round costs 1 stamina; no points are wagered or deducted.
- Winning a round grants 5 score points.
- Debt grants +3 power and costs 1 stamina.
- Oracle gains +2 power against a special card.
- The match ends after three rounds or when either side reaches zero stamina.
- Higher remaining stamina wins the match.
These values are provisional for playtesting and should be balanced after feedback.

## Originality and source note
The project is a fresh implementation. The supplied reference archives were treated for broad inspiration only; their code, art, names, and weapon-related mechanics are not included.
