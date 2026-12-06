# PerilWatch

Danger alerts and death stats for **WoW: Forever Hardcore**. PerilWatch warns you about
elites, high-level mobs and risky pulls before they kill you, and keeps a close-call log
you can share with the community.

- Website: https://perilwatch-7g4.pages.dev
- CurseForge: https://www.curseforge.com/wow/addons/perilwatch
- Wago: https://addons.wago.io/addons/perilwatch

## Install

Download the zip from CurseForge, Wago or WoWInterface, or copy `addon/PerilWatch` into
your game's `Interface/AddOns` folder. In game: `/pw test`.

## Repository layout

| Path | What it is |
|---|---|
| `addon/PerilWatch/` | The addon (Lua). |
| `addon/CURSEFORGE.md` | Project page text. |
| `site/` | Static website (HTML/CSS/JS, no build step). Settings in `site/assets/config.js`. |
| `backend/001_perilwatch.sql` | Supabase schema: the raw table is private; the site only calls `pw_submit_log` and `pw_get_stats`. |
| `scripts/aggregate.js` | Builds `site/data/deaths.json` from submitted logs (JSON Lines). |
| `scripts/serve.js` | Local preview: `node scripts/serve.js`, then http://localhost:8765 |
| `scripts/package.ps1` | Builds the release zip into `dist/`. |
| `branding/` | Logos (SVG and PNG). |

## Bugs and ideas

Open an issue. If you see a Lua error, paste the full error text.

## License

MIT. See [LICENSE](LICENSE).
