// Builds site/data/deaths.json from shared submissions.
// Input: a JSON Lines file, one submission per line: {"format":"PW1","entries":[...]}
// Usage: node scripts/aggregate.js submissions.jsonl
const fs = require("fs");
const path = require("path");
const { summarize } = require("../site/assets/decode.js");

const file = process.argv[2];
if (!file) {
  console.error("Usage: node scripts/aggregate.js <submissions.jsonl>");
  process.exit(1);
}

const seen = new Set(); // drop duplicate uploads of the same entry
const all = [];
let submissions = 0;
for (const line of fs.readFileSync(file, "utf8").split(/\r?\n/)) {
  if (!line.trim()) continue;
  let sub;
  try { sub = JSON.parse(line); } catch { continue; }
  if (sub.format !== "PW1" || !Array.isArray(sub.entries)) continue;
  submissions++;
  for (const e of sub.entries) {
    const key = [e.k, e.ts, e.map, e.x, e.y, e.lvl, e.class, e.race, e.src, e.env, e.spell, e.zone].join("|");
    if (seen.has(key)) continue;
    seen.add(key);
    all.push(e);
  }
}

const s = summarize(all);
const out = {
  updated: new Date().toISOString(),
  submissions,
  deaths: s.deaths,
  closeCalls: s.closeCalls,
  byKiller: s.byKiller.slice(0, 50),
  byZone: s.byZone.slice(0, 50),
  byBand: s.byBand,
  closeCallZones: s.closeCallZones.slice(0, 50),
};
const target = path.join(__dirname, "..", "site", "data", "deaths.json");
fs.writeFileSync(target, JSON.stringify(out, null, 2) + "\n");
console.log(`Wrote ${target}: ${s.deaths} deaths, ${s.closeCalls} close calls from ${submissions} submissions.`);
