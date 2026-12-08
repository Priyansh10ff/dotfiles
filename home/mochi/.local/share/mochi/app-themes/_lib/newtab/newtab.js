// Mochi new tab. MOCHI (name, accent) comes from config.js, written by the recipe.
const cfg = Object.assign({ name: "", accent: "#e07a6a" }, window.MOCHI || {});
const $ = (id) => document.getElementById(id);
const INK = "#4a3530", PAPER = "#fffaf5";
document.documentElement.style.setProperty("--accent", cfg.accent);
const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;

const hour = new Date().getHours();
const part = hour < 5 ? "night" : hour < 12 ? "morning" : hour < 17 ? "afternoon" : hour < 21 ? "evening" : "night";
const night = part === "night" || part === "evening";
document.body.classList.toggle("night", night);

// ---------------------------------------------------------------- the mochi
const mochi = $("mochi");
mochi.innerHTML = `<svg viewBox="0 0 150 130">
  <path d="M14 120 C 8 60 40 14 75 14 C 110 14 142 60 136 120 C 112 128 38 128 14 120 Z" fill="${PAPER}" stroke="${INK}" stroke-width="4"/>
  <g class="eyes"><g class="lids">
    <circle cx="56" cy="68" r="6" fill="${INK}"/><circle cx="94" cy="68" r="6" fill="${INK}"/>
    <circle cx="58" cy="66" r="2" fill="${PAPER}"/><circle cx="96" cy="66" r="2" fill="${PAPER}"/>
  </g></g>
  <path class="sleepy" d="M48 68 q 8 6 16 0 M86 68 q 8 6 16 0" fill="none" stroke="${INK}" stroke-width="4" stroke-linecap="round" opacity="0"/>
  <path class="mouth" d="M66 84 q 9 9 18 0" fill="none" stroke="${INK}" stroke-width="4" stroke-linecap="round"/>
  <ellipse cx="40" cy="84" rx="10" ry="6" fill="${cfg.accent}"/><ellipse cx="110" cy="84" rx="10" ry="6" fill="${cfg.accent}"/>
  <g class="zz" font-family="Fredoka" font-weight="600" fill="${INK}"><text x="124" y="34" font-size="18">z</text><text x="134" y="22" font-size="13">z</text></g>
</svg>`;
mochi.addEventListener("animationend", (e) => { if (e.animationName === "drop") mochi.classList.add("landed"); });
if (calm) mochi.classList.add("landed");
const eyes = mochi.querySelector(".eyes"), lids = mochi.querySelector(".lids");
const sleepy = mochi.querySelector(".sleepy"), mouth = mochi.querySelector(".mouth");
const MOUTH = { smile: "M66 84 q 9 9 18 0", o: "M70 86 a 5 5 0 1 0 10 0 a 5 5 0 1 0 -10 0", flat: "M68 87 h 14" };

function look(x, y) {               // eyes follow a point on the page, at most 3.5px
  const r = mochi.getBoundingClientRect();
  const dx = x - (r.left + r.width / 2), dy = y - (r.top + r.height * 0.52);
  const d = Math.hypot(dx, dy) || 1, k = Math.min(3.5, d / 40);
  eyes.setAttribute("transform", `translate(${(dx / d * k).toFixed(2)} ${(dy / d * k).toFixed(2)})`);
}

let dozing = false, idleTimer = 0;
function doze(on) {
  if (dozing === on) return;
  dozing = on;
  document.body.classList.toggle("dozing", on);
  lids.style.opacity = on ? 0 : 1;
  sleepy.setAttribute("opacity", on ? 1 : 0);
  mouth.setAttribute("d", on ? MOUTH.flat : MOUTH.smile);
}
function wake() {
  if (dozing) { doze(false); say("oh! hi again"); }
  clearTimeout(idleTimer);
  idleTimer = setTimeout(() => doze(true), 30000);
}
addEventListener("pointermove", (e) => { look(e.clientX, e.clientY); wake(); }, { passive: true });
addEventListener("keydown", wake);
wake();
if (part === "night") doze(true);

// speech bubble
const bubble = $("bubble");
let bubbleTimer = 0;
function say(text, ms = 2400) {
  bubble.textContent = text;
  bubble.classList.add("show");
  clearTimeout(bubbleTimer);
  bubbleTimer = setTimeout(() => bubble.classList.remove("show"), ms);
}

// poke: squish, hearts, a line
const lines = ["boop.", "hehe", "that tickles", "*squish*", "again!", "you're nice", "mochi mochi"];
let pokes = 0;
const heart = `<svg width="22" height="20" viewBox="0 0 22 20"><path d="M11 18 C 2 12 0 7 3 4 C 6 1 9 2 11 5 C 13 2 16 1 19 4 C 22 7 20 12 11 18 Z" fill="${cfg.accent}" stroke="${INK}" stroke-width="2"/></svg>`;
mochi.addEventListener("click", () => {
  wake();
  mochi.classList.remove("squish"); void mochi.offsetWidth; mochi.classList.add("squish");
  mouth.setAttribute("d", MOUTH.o);
  setTimeout(() => !dozing && mouth.setAttribute("d", MOUTH.smile), 600);
  say(lines[pokes++ % lines.length], 1600);
  if (calm) return;
  const box = $("hearts");
  for (let i = 0; i < 3; i++) {
    const h = document.createElement("div");
    h.innerHTML = heart;
    const s = h.firstChild;
    s.style.setProperty("--x", `${(Math.random() * 90 - 45).toFixed(0)}px`);
    s.style.setProperty("--r", `${(Math.random() * 50 - 25).toFixed(0)}deg`);
    s.style.animationDelay = `${i * 90}ms`;
    box.append(s);
    setTimeout(() => s.remove(), 1400);
  }
});

setTimeout(() => say(part === "night" ? "zzz… oh, hi" : `hi${cfg.name ? " " + cfg.name : ""}!`), calm ? 0 : 1000);
$("greet").textContent = (part === "night" ? "still up" : `good ${part}`) + (cfg.name ? `, ${cfg.name}` : "");

// ---------------------------------------------------------------- clock with rolling digits
const clock = $("clock");
let shown = "";
function tick() {
  const d = new Date();
  const t = d.toLocaleTimeString([], { hour: "numeric", minute: "2-digit" }).replace(/\s?[AP]M$/i, "");
  if (t.length !== shown.length) clock.innerHTML = [...t].map(() => `<span class="d"><span></span></span>`).join("");
  [...t].forEach((c, i) => {
    if (shown[i] === c) return;
    const cell = clock.children[i];
    cell.firstChild.textContent = c;
    if (shown && !calm) { cell.classList.remove("roll"); void cell.offsetWidth; cell.classList.add("roll"); }
  });
  shown = t;
  $("date").textContent = d.toLocaleDateString([], { weekday: "long", day: "numeric", month: "long" }).toLowerCase();
}
tick();
setTimeout(() => { tick(); setInterval(tick, 60000); }, (60 - new Date().getSeconds()) * 1000 + 50);

// ---------------------------------------------------------------- search
const q = $("q");
addEventListener("keydown", (e) => {
  if (e.key === "/" && document.activeElement !== q) { e.preventDefault(); q.focus(); }
});
q.addEventListener("focus", () => { const r = q.getBoundingClientRect(); look(r.left + r.width / 2, r.top); });
q.addEventListener("input", () => mouth.setAttribute("d", q.value ? MOUTH.o : MOUTH.smile));
$("search").addEventListener("submit", (e) => {
  e.preventDefault();
  const v = q.value.trim();
  if (!v) return;
  if (/^[a-z]+:\/\//i.test(v)) location.href = v;
  else if (/^[\w-]+(\.[\w-]+)+(:\d+)?(\/\S*)?$/.test(v)) location.href = `https://${v}`;
  else if (globalThis.chrome?.search) chrome.search.query({ text: v, disposition: "CURRENT_TAB" });
  else location.href = `https://www.google.com/search?q=${encodeURIComponent(v)}`;
});

// ---------------------------------------------------------------- top sites
(globalThis.chrome?.topSites ? chrome.topSites.get.bind(chrome.topSites) : (f) => f([]))((sites) => {
  const nav = $("sites");
  sites.slice(0, 8).forEach((s, i) => {
    let host = "";
    try { host = new URL(s.url).hostname.replace(/^www\./, ""); } catch (e) { return; }
    const a = document.createElement("a");
    a.href = s.url;
    a.style.setProperty("--i", i);
    const badge = document.createElement("span");
    badge.className = "badge";
    badge.textContent = (s.title || host)[0].toUpperCase();
    const img = new Image(18, 18);
    img.alt = "";
    // the browser's generic globe is 16x16 grey; only keep icons it really has (>= 32px source)
    img.onload = () => { if (img.naturalWidth < 32) img.remove(); };
    img.onerror = () => img.remove();
    img.src = `/_favicon/?pageUrl=${encodeURIComponent(s.url)}&size=32`;
    badge.append(img);
    const t = document.createElement("span");
    t.textContent = s.title || host;
    a.append(badge, t);
    nav.append(a);
  });
});

// ---------------------------------------------------------------- sky doodles
const sky = $("sky");
const doodle = {
  cloud: `<svg width="90" height="44" viewBox="0 0 90 44"><path d="M14 38 C 2 38 2 22 14 22 C 14 8 34 4 40 16 C 48 4 70 8 68 22 C 84 20 86 38 72 38 Z" fill="${PAPER}" stroke="${INK}" stroke-width="3"/></svg>`,
  star: `<svg width="22" height="22" viewBox="0 0 22 22"><path d="M11 2 L13.5 8.5 L20 11 L13.5 13.5 L11 20 L8.5 13.5 L2 11 L8.5 8.5 Z" fill="#ffe8a3" stroke="${INK}" stroke-width="2" stroke-linejoin="round"/></svg>`,
  sun: `<svg width="70" height="70" viewBox="0 0 70 70"><g stroke="${INK}" stroke-width="3" stroke-linecap="round">${[...Array(8)].map((_, i) => { const a = i * Math.PI / 4; return `<line x1="${35 + Math.cos(a) * 24}" y1="${35 + Math.sin(a) * 24}" x2="${35 + Math.cos(a) * 31}" y2="${35 + Math.sin(a) * 31}"/>`; }).join("")}</g><circle cx="35" cy="35" r="16" fill="#ffe8a3" stroke="${INK}" stroke-width="3"/></svg>`,
  moon: `<svg width="60" height="60" viewBox="0 0 60 60"><path d="M40 8 A 24 24 0 1 0 52 40 A 18 18 0 1 1 40 8 Z" fill="#ffe8a3" stroke="${INK}" stroke-width="3" stroke-linejoin="round"/></svg>`,
};
function place(html, css, cls) {
  const w = document.createElement("div");
  w.innerHTML = html;
  const s = w.firstChild;
  for (const [k, v] of Object.entries(css)) s.style.setProperty(k, v);
  if (cls) s.classList.add(cls);
  sky.append(s);
  return s;
}
if (night) {
  place(doodle.moon, { right: "9vw", top: "9vh" });
  for (let i = 0; i < 14; i++) {
    const s = place(doodle.star, { left: `${Math.random() * 94}vw`, top: `${Math.random() * 50}vh`, scale: (0.5 + Math.random() * 0.6).toFixed(2) }, "twinkle");
    s.style.setProperty("--d", `${(Math.random() * 3).toFixed(1)}s`);
  }
} else {
  place(doodle.sun, { right: "9vw", top: "8vh" }, "sun");
  for (let i = 0; i < 4; i++) {
    const t = 90 + Math.random() * 70;
    place(doodle.cloud, { top: `${6 + i * 11 + Math.random() * 5}vh`, "--t": `${t}s`, "--d": `${-Math.random() * t}s`, scale: (0.7 + Math.random() * 0.5).toFixed(2) });
  }
}

// ---------------------------------------------------------------- garden: one flower per day you visit
const today = new Date().toISOString().slice(0, 10);
let days = [];
try { days = JSON.parse(localStorage.getItem("mochi-garden") || "[]"); } catch (e) {}
const isNew = days[days.length - 1] !== today;
if (isNew) { days.push(today); days = days.slice(-30); localStorage.setItem("mochi-garden", JSON.stringify(days)); }
const petals = [cfg.accent, "#ffe8a3", "#cfe3f5", "#cfe8d4", "#ffb3a7"];
const garden = $("garden");
const room = Math.max(6, Math.floor(innerWidth / 70));
days.slice(-room).forEach((d, i, all) => {
  const seed = [...d].reduce((a, c) => a * 31 + c.charCodeAt(0), 7) >>> 0;
  const h = 26 + (seed % 24), col = petals[seed % petals.length];
  const w = document.createElement("div");
  w.innerHTML = `<svg width="26" height="${h + 14}" viewBox="0 0 26 ${h + 14}">
    <path d="M13 ${h + 14} V 14" stroke="${INK}" stroke-width="2.5" stroke-linecap="round"/>
    <path d="M13 ${h} q 8 -4 10 -10 q -8 0 -10 8" fill="#cfe8d4" stroke="${INK}" stroke-width="2"/>
    ${[0, 72, 144, 216, 288].map((a) => `<ellipse cx="13" cy="7" rx="4" ry="6" transform="rotate(${a} 13 13)" fill="${col}" stroke="${INK}" stroke-width="2"/>`).join("")}
    <circle cx="13" cy="13" r="3.5" fill="#ffe8a3" stroke="${INK}" stroke-width="2"/></svg>`;
  const s = w.firstChild;
  s.style.setProperty("--i", i);
  s.style.setProperty("--s", `${-(seed % 50) / 10}s`);
  if (isNew && i === all.length - 1) s.classList.add("new");
  garden.append(s);
});
if (isNew && days.length > 1) setTimeout(() => say("a new flower grew!"), 3600);

// ---------------------------------------------------------------- a cat peeks up now and then
const cat = $("cat");
cat.innerHTML = `<svg viewBox="0 0 90 80">
  <path d="M10 80 C 8 40 16 26 22 14 L 30 30 C 38 26 52 26 60 30 L 68 14 C 74 26 82 40 80 80 Z" fill="${PAPER}" stroke="${INK}" stroke-width="3" stroke-linejoin="round"/>
  <circle cx="34" cy="50" r="4" fill="${INK}"/><circle cx="56" cy="50" r="4" fill="${INK}"/>
  <path d="M41 58 q 4 4 8 0" fill="none" stroke="${INK}" stroke-width="2.5" stroke-linecap="round"/>
  <path d="M18 56 h -10 M18 61 l -9 3 M72 56 h 10 M72 61 l 9 3" stroke="${INK}" stroke-width="2" stroke-linecap="round"/>
  <ellipse cx="26" cy="58" rx="5" ry="3" fill="${cfg.accent}"/><ellipse cx="64" cy="58" rx="5" ry="3" fill="${cfg.accent}"/>
  <g class="paw"><ellipse cx="74" cy="56" rx="8" ry="10" fill="${PAPER}" stroke="${INK}" stroke-width="3"/></g>
</svg>`;
let catBusy = false;
function peek() {
  if (calm || catBusy || document.hidden) return;
  catBusy = true;
  cat.style.left = `${4 + Math.random() * 18}vw`;
  cat.classList.add("up");
  setTimeout(() => { cat.classList.remove("up", "wave"); catBusy = false; }, 4500);
}
cat.addEventListener("click", () => { cat.classList.add("wave"); say("the cat says hi"); });
setTimeout(peek, 9000);
setInterval(peek, 40000);
