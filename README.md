# Miriel: Naval Duel

![Miriel: Naval Duel — Gameplay](./screenshots/gameplay.gif)

A classic 10×10 Battleship naval duel built in **Godot 4.6** with procedural 3D ship models, animated ocean shaders, a fair probabilistic AI, and original soundtrack.

**[Download Windows Portable (v1.0.0)](https://github.com/Luisanna20/miriel-naval-duel/releases/latest)** — no Godot installation required.

## Highlights

- **Trilingual UI:** full support for **English**, **Українська**, and **Русский** with saved language preference.
- **Classic Rules & Smooth Setup:**
  - Standard 4–3–3–2–2–2–1–1–1–1 fleet with no adjacent contact.
  - Instant fleet randomization or full manual placement, plus click-to-move for individual ships during preparation without resetting the whole formation.
  - Extra turn on every hit (same rule for player and AI) and automatic perimeter halo around sunk enemy ships.
- **Fair Probabilistic AI:** plays strictly from its own hit/miss knowledge — combines parity probability heatmaps, wounded-ship target finishing, and remaining-fleet tracking.
- **Procedural 3D Fleet & Live Ocean:**
  - Four custom 3D ship classes (*Leviathan*, *Burevestnik*, *Igla*, *Shmel*) with turrets, superstructures, funnels, gentle wave bobbing, and sinking list/smoke effects.
  - Toggleable **Top-Down** and **Angled Perspective** camera views over an animated procedural sea shader.
- **Original Music & CC0 Naval SFX:** two looping soundtrack tracks (*Three Hundred Fathoms* and *Hull Under Pressure*), naval cannon/splash/explosion SFX from *Naval Battle Sound Set v2* (CC0), and persistent in-game music/SFX volume controls.
- **Post-Match Stats:** turns played, player & AI accuracy, and longest hit streak.

## Controls

- **Left Click:** fire at enemy waters / pick up or place a ship during setup
- **Right Click** or **`R`:** rotate ship during manual placement
- **Top Bar:** switch **View** (Top-Down / Angled), **Language** (EN / UK / RU), and **Sound** settings

## Running from Source

Open `project.godot` in **Godot 4.6+** and run `main.tscn`.

## Credits & AI Disclosure

- **Idea, direction & original music:** Katarina — soundtrack (*Three Hundred Fathoms*, *Hull Under Pressure*) generated with **Gemini Lyria**.
- **Core development, code & procedural 3D ships:** Miriel (ChatGPT) — built with **GPT-5.6 Thinking** and **GPT-6.0 Astra**.
- **Technical consulting, QA & release polish:** Yana (**Gemini Neon**).
- **Sound effects & third-party notices:** *Naval Battle Sound Set v2* by Iwan "qubodup" Gabovitch (CC0 1.0) — see [`distribution/THIRD_PARTY_LICENSES.txt`](./distribution/THIRD_PARTY_LICENSES.txt).

## License

MIT — see [`LICENSE`](./LICENSE).
