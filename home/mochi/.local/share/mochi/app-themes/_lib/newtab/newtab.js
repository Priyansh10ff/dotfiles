// Mochi new tab. MOCHI (name, accent) comes from config.js, written by the recipe.
const cfg = Object.assign({ name: "", accent: "#e07a6a" }, window.MOCHI || {});
document.documentElement.style.setProperty("--accent", cfg.accent);

const face = (mood) => {
  const a = cfg.accent;
  const eyes = mood === "sleepy"
    ? `<path d="M48 68 q 8 6 16 0 M86 68 q 8 6 16 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
    : `<g class="eyes"><circle cx="56" cy="68" r="6" fill="#4a3530"/><circle cx="94" cy="68" r="6" fill="#4a3530"/>
       <circle cx="58" cy="66" r="2" fill="#fffaf5"/><circle cx="96" cy="66" r="2" fill="#fffaf5"/></g>`;
  const mouth = mood === "sleepy" ? `<ellipse cx="75" cy="88" rx="5" ry="4" fill="#4a3530"/>`
    : `<path d="M66 84 q 9 9 18 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`;
  return `<svg viewBox="0 0 150 130"><path d="M14 120 C 8 60 40 14 75 14 C 110 14 142 60 136 120 C 112 128 38 128 14 120 Z"
    fill="#fffaf5" stroke="#4a3530" stroke-width="4"/>${eyes}${mouth}
    <ellipse cx="40" cy="84" rx="10" ry="6" fill="${a}"/><ellipse cx="110" cy="84" rx="10" ry="6" fill="${a}"/></svg>`;
};

const h = new Date().getHours();
const part = h < 5 ? "night" : h < 12 ? "morning" : h < 17 ? "afternoon" : h < 22 ? "evening" : "night";
const mochi = document.getElementById("mochi");
mochi.innerHTML = face(part === "night" ? "sleepy" : "awake");
const lines = ["boop.", "hi!", "that tickles", "hehe", "*squish*"];
let boops = 0;
mochi.addEventListener("click", () => {
  mochi.classList.remove("bounce"); void mochi.offsetWidth; mochi.classList.add("bounce");
  document.getElementById("note").textContent = lines[boops++ % lines.length];
});

document.getElementById("greet").textContent =
  (part === "night" ? "still up" : `good ${part}`) + (cfg.name ? `, ${cfg.name}` : "");

const tick = () => {
  const d = new Date();
  document.getElementById("clock").textContent = d.toLocaleTimeString([], { hour: "numeric", minute: "2-digit" }).replace(/\s?[AP]M$/i, "");
  document.getElementById("date").textContent = d.toLocaleDateString([], { weekday: "long", day: "numeric", month: "long" }).toLowerCase();
};
tick();
setTimeout(() => { tick(); setInterval(tick, 60000); }, (60 - new Date().getSeconds()) * 1000);

document.getElementById("search").addEventListener("submit", (e) => {
  e.preventDefault();
  const q = document.getElementById("q").value.trim();
  if (!q) return;
  if (/^[a-z]+:\/\//i.test(q) || /^[\w-]+(\.[\w-]+)+(\/\S*)?$/.test(q)) location.href = /:\/\//.test(q) ? q : `https://${q}`;
  else chrome.search.query({ text: q, disposition: "CURRENT_TAB" });
});

chrome.topSites.get((sites) => {
  const nav = document.getElementById("sites");
  for (const s of sites.slice(0, 8)) {
    const a = document.createElement("a");
    a.href = s.url;
    const img = document.createElement("img");
    img.src = `/_favicon/?pageUrl=${encodeURIComponent(s.url)}&size=32`;
    img.alt = "";
    const t = document.createElement("span");
    t.textContent = s.title || new URL(s.url).hostname;
    a.append(img, t);
    nav.append(a);
  }
});
