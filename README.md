# LAST CHANCE — Prototype 0.2

An original Godot 4 mobile-first card-game prototype for the fictional game mode ZERO CHANCE.

## Current prototype
- Landscape 2D table interface.
- Starting stamina: 5 for each side.
- A 12-card pool; each side receives 3 cards per round.
- Three-round match.
- Local heuristic opponent.
- Mystical card effects: Mirror, Void, Jester, Debt, Fate.
- One-use Eye of Truth item.
- Fictional tokens only; no real-money betting.
- Match restart button.

## Run
1. Install Godot 4.3 or later.
2. Import this folder using project.godot.
3. Press F6/F5 or use Project > Run.

## Android
Open the project in Godot 4, install Android build templates and configure the Android SDK/JDK in Editor Settings. Then create an Android export preset and export an APK. This source archive is not an APK.

## Prototype rules / temporary balance assumptions
- Losing a round costs 1 stamina and 5 fictional tokens.
- Winning a round grants 5 fictional tokens.
- The match ends after three rounds or when either side reaches zero stamina.
- Higher remaining stamina wins the match.
These values are provisional for playtesting and should be balanced after feedback.

## Originality and source note
The project is a fresh implementation. The supplied reference archives were treated for broad inspiration only; their code, art, names, and weapon-related mechanics are not included.
