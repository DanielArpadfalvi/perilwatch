// Shared behaviour: fills config-driven links, hides elements whose link is not set yet.
(function () {
  const cfg = window.PW_CONFIG || {};
  document.querySelectorAll("[data-link]").forEach((el) => {
    const url = cfg[el.dataset.link];
    if (url) {
      el.href = url;
    } else if (el.dataset.fallback) {
      el.href = el.dataset.fallback;
    } else {
      el.classList.add("is-hidden");
    }
  });
  // Whole blocks (e.g. the affiliate box) that only make sense once a link is set.
  document.querySelectorAll("[data-requires]").forEach((el) => {
    if (!cfg[el.dataset.requires]) el.classList.add("is-hidden");
  });
  const here = location.pathname.split("/").pop() || "index.html";
  document.querySelectorAll(".nav a").forEach((a) => {
    if (a.getAttribute("href").split("/").pop() === here) a.setAttribute("aria-current", "page");
  });
})();

// Backend helpers -------------------------------------------------------------
function pwRpc(name, body) {
  const cfg = window.PW_CONFIG || {};
  return fetch(`${cfg.supabaseUrl.replace(/\/$/, "")}/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      apikey: cfg.supabaseKey,
    },
    body: JSON.stringify(body || {}),
  }).then(async (r) => {
    if (!r.ok) throw new Error(`HTTP ${r.status}: ${await r.text()}`);
    return r.json();
  });
}

window.pwBackendEnabled = function () {
  const cfg = window.PW_CONFIG || {};
  return Boolean(cfg.supabaseUrl && cfg.supabaseKey);
};

// Live stats from the backend, or the static data/deaths.json as a fallback.
window.pwLoadStats = function () {
  const fromFile = () => fetch("data/deaths.json").then((r) => r.json());
  if (!window.pwBackendEnabled()) return fromFile();
  return pwRpc("pw_get_stats").catch(fromFile);
};

window.pwSubmit = function (entries) {
  return pwRpc("pw_submit_log", { entries });
};

// Small helper to render a ranked list into an element.
window.pwRenderRanked = function (el, rows, emptyText, limit = 10) {
  el.innerHTML = "";
  if (!rows || rows.length === 0) {
    const p = document.createElement("p");
    p.className = "muted";
    p.textContent = emptyText;
    el.appendChild(p);
    return;
  }
  const max = rows[0][1];
  const ol = document.createElement("ol");
  ol.className = "ranked";
  rows.slice(0, limit).forEach(([label, n]) => {
    const li = document.createElement("li");
    const name = document.createElement("span");
    name.className = "ranked-label";
    name.textContent = label;
    const bar = document.createElement("span");
    bar.className = "ranked-bar";
    bar.style.setProperty("--w", `${Math.max(4, (n / max) * 100)}%`);
    const val = document.createElement("span");
    val.className = "ranked-value";
    val.textContent = n;
    li.append(name, bar, val);
    ol.appendChild(li);
  });
  el.appendChild(ol);
};
