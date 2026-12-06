// Decodes a PerilWatch export string (see addon/PerilWatch/Export.lua).
// Works in the browser (window.PerilWatchDecode) and in Node (module.exports).
(function (root) {
  const FIELDS = ["k", "ts", "v", "zone", "sub", "map", "x", "y", "lvl", "class",
    "race", "src", "npc", "srcLvl", "spell", "env", "grp", "minHp"];
  const NUMERIC = new Set(["ts", "map", "x", "y", "lvl", "npc", "srcLvl", "grp", "minHp"]);

  function base64ToUtf8(b64) {
    const clean = b64.replace(/\s+/g, "");
    if (typeof atob === "function") {
      const bin = atob(clean);
      const bytes = new Uint8Array(bin.length);
      for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
      return new TextDecoder("utf-8").decode(bytes);
    }
    return Buffer.from(clean, "base64").toString("utf8");
  }

  function decode(input) {
    let text;
    try {
      text = base64ToUtf8(input.trim());
    } catch (e) {
      throw new Error("This is not a PerilWatch export string (base64 decoding failed).");
    }
    const lines = text.split("\n");
    if (lines[0] !== "PW1") {
      throw new Error("This is not a PerilWatch export string (unknown format).");
    }
    const entries = [];
    for (const line of lines.slice(1)) {
      if (!line) continue;
      const parts = line.split(";");
      if (parts.length !== FIELDS.length) continue; // skip malformed rows
      const e = {};
      FIELDS.forEach((f, i) => {
        const raw = parts[i];
        if (raw === "") { e[f] = null; return; }
        e[f] = NUMERIC.has(f) ? Number(raw) : raw;
      });
      if (e.k !== "D" && e.k !== "C") continue;
      entries.push(e);
    }
    return entries;
  }

  // Summary used by both the upload page and the aggregation script.
  function summarize(entries) {
    const count = (arr, keyFn) => {
      const m = new Map();
      for (const e of arr) {
        const k = keyFn(e);
        if (k == null || k === "") continue;
        m.set(k, (m.get(k) || 0) + 1);
      }
      return [...m.entries()].sort((a, b) => b[1] - a[1]);
    };
    const deaths = entries.filter((e) => e.k === "D");
    const calls = entries.filter((e) => e.k === "C");
    const band = (lvl) => {
      if (!lvl) return null;
      const lo = Math.floor((lvl - 1) / 10) * 10 + 1;
      return `${lo}-${lo + 9}`;
    };
    return {
      deaths: deaths.length,
      closeCalls: calls.length,
      byZone: count(deaths, (e) => e.zone),
      byKiller: count(deaths, (e) => e.src || (e.env ? `[${e.env}]` : null)),
      byBand: count(deaths, (e) => band(e.lvl)),
      closeCallZones: count(calls, (e) => e.zone),
    };
  }

  const api = { decode, summarize, FIELDS };
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  else root.PerilWatchDecode = api;
})(typeof window !== "undefined" ? window : globalThis);
