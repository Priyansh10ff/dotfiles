pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.modules.mochi
import qs.modules.mochi.crown
import qs.modules.mochi.hoodie

// MOCHI-OS #1 "Mochi grows up": reads what ~/.local/bin/mochi-life counts (life.json,
// memory.jsonl), keeps the wardrobe choice, draws the hats, and feeds the all-nighter
// counter (minutes of active input between 2 and 5 am, from an idle monitor; only a number
// per night is stored). Nothing here records titles, text or file names.
Singleton {
    id: root
    readonly property bool enabled: MochiConfig.lifeEnable
    readonly property string stateDir: `${Quickshell.env("HOME")}/.local/state/mochi`

    // ---- life.json (written by mochi-life) ----
    property var life: ({})
    FileView {
        path: `${root.stateDir}/life.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.life = JSON.parse(text()) ?? {}; } catch (e) { root.life = {}; } }
        onLoadFailed: root.life = {}
    }
    readonly property int age: life.age ?? 0
    readonly property real growth: !enabled ? 1 : age >= 365 ? 1.15 : age >= 100 ? 1.1 : age >= 30 ? 1.05 : 1
    readonly property var unlocked: life.unlocked ?? ({})

    // ---- wardrobe ----
    readonly property var items: [
        { id: "beanie", name: "beanie", how: "100 days together", short: "100 days" },
        { id: "headphones", name: "headphones", how: "1000 commits", short: "1k commits" },
        { id: "sleepycap", name: "sleepy cap", how: "first all-nighter (2-5 am)", short: "all-nighter" },
        { id: "gradcap", name: "graduate cap", how: "1 year together", short: "1 year" },
        { id: "party", name: "party hat", how: "your birthday (life.birthday)", short: "birthday" }
    ]
    function isUnlocked(id) { return unlocked[id] !== undefined; }
    property string chosen: ""            // "" = no hat
    FileView {
        id: wardrobeFile
        path: `${root.stateDir}/wardrobe.json`
        printErrors: false
        atomicWrites: true
        onLoaded: { try { root.chosen = JSON.parse(text()).hat ?? ""; } catch (e) { root.chosen = ""; } }
    }
    function choose(id) {
        chosen = (id === chosen || (id && !isUnlocked(id))) ? "" : id;
        wardrobeFile.setText(JSON.stringify({ hat: chosen }));
    }
    readonly property bool birthdayToday: isUnlocked("party")
    // what the mascot wears: the sudo crown wins, then the choice; on the birthday the party hat
    readonly property string hat: MochiCrown.active ? "crown"
        : MochiHoodie.up && MochiConfig.hoodie ? "hood"
        : !enabled ? ""
        : birthdayToday && chosen === "" ? "party"
        : (chosen && isUnlocked(chosen)) ? chosen : ""

    // ---- memory book (latest 20) ----
    property var memory: []
    FileView {
        path: `${root.stateDir}/memory.jsonl`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const out = [];
            for (const l of text().split("\n")) {
                if (!l.trim()) continue;
                try { const o = JSON.parse(l); out.push(`day ${o.day} · ${o.text}`); } catch (e) {}
            }
            root.memory = out.slice(-20).reverse();
        }
    }

    // ---- unlock moment: toast + one happy bounce ----
    signal bounce()
    Process { id: toast }
    function announce(item) {
        const it = items.find(i => i.id === item);
        if (!it) return;
        toast.command = ["notify-send", "-a", "Mochi", "-i", "emblem-favorite", `mochi earned a ${it.name}`, `unlocked by: ${it.how}`];
        toast.running = true;
        if (chosen === "" && item !== "party") choose(item);   // wear it straight away
        bounce();
    }
    IpcHandler {
        target: "mochiLife"
        function unlocked(item: string): void { root.announce(item); }
        function wear(item: string): string { root.choose(item); return root.hat; }
        function status(): string { return JSON.stringify({ age: root.age, growth: root.growth, hat: root.hat, unlocked: root.unlocked }); }
        function bounce(): void { root.bounce(); }
    }

    // ---- all-nighter: active minutes between 2 and 5 am (per night, date of the evening before) ----
    IdleMonitor {
        id: idle
        enabled: root.enabled
        timeout: 120
        respectInhibitors: false
    }
    property var nights: ({})
    FileView {
        id: nightFile
        path: `${root.stateDir}/night.json`
        printErrors: false
        atomicWrites: true
        onLoaded: { try { root.nights = JSON.parse(text()) ?? {}; } catch (e) { root.nights = {}; } }
    }
    Timer {
        interval: 60000
        repeat: true
        running: root.enabled
        onTriggered: {
            const now = new Date();
            if (now.getHours() < 2 || now.getHours() >= 5 || idle.isIdle) return;
            const ev = new Date(now.getTime() - 24 * 3600 * 1000);
            const key = `${ev.getFullYear()}-${String(ev.getMonth() + 1).padStart(2, "0")}-${String(ev.getDate()).padStart(2, "0")}`;
            const n = Object.assign({}, root.nights);
            n[key] = (n[key] ?? 0) + 1;
            const keys = Object.keys(n).sort().slice(-14);          // keep two weeks
            const kept = {};
            for (const k of keys) kept[k] = n[k];
            root.nights = kept;
            nightFile.setText(JSON.stringify(kept));
        }
    }

    // ---- hats (300x240 art of the mascot; body top at y 40) ----
    readonly property string ink: "#4a3530"
    function hatSvg(h) {
        const S = (d, fill, w) => `<path d="${d}" fill="${fill}" stroke="${ink}" stroke-width="${w ?? 7}" stroke-linejoin="round" stroke-linecap="round"/>`;
        let g = "";
        switch (h) {
        case "party":
            g = S("M114 56 L150 -34 L186 56 Q 150 66 114 56 Z", "#ffb3a7")
                + S("M128 22 L172 30 M120 42 L180 48", "none", 5)
                + `<circle cx="150" cy="-40" r="11" fill="#ffe8a3" stroke="${ink}" stroke-width="6"/>`;
            break;
        case "beanie":
            g = S("M74 72 C 72 12 228 12 226 72 Z", "#cfe3f5")
                + S("M68 62 C 120 50 180 50 232 62 L 232 80 C 180 68 120 68 68 80 Z", "#fffaf5", 6)
                + `<circle cx="150" cy="10" r="13" fill="#fffaf5" stroke="${ink}" stroke-width="6"/>`;
            break;
        case "headphones":
            g = S("M52 132 C 46 28 254 28 248 132", "none", 10)
                + S("M34 104 h 28 a 6 6 0 0 1 6 6 v 44 a 6 6 0 0 1 -6 6 h -28 a 6 6 0 0 1 -6 -6 v -44 a 6 6 0 0 1 6 -6 Z", "#ffb3a7", 6)
                + S("M238 104 h 28 a 6 6 0 0 1 6 6 v 44 a 6 6 0 0 1 -6 6 h -28 a 6 6 0 0 1 -6 -6 v -44 a 6 6 0 0 1 6 -6 Z", "#ffb3a7", 6);
            break;
        case "gradcap":
            g = S("M104 46 L 104 74 Q 150 86 196 74 L 196 46 Z", ink, 6)
                + S("M60 34 L150 2 L240 34 L150 66 Z", ink, 6)
                + `<path d="M150 34 L 212 46 L 212 84" fill="none" stroke="#f2c14e" stroke-width="6" stroke-linecap="round"/>`
                + `<circle cx="212" cy="88" r="7" fill="#f2c14e" stroke="${ink}" stroke-width="3"/>`;
            break;
        case "sleepycap":
            g = S("M78 70 C 84 14 150 -6 206 10 C 240 20 262 48 270 92 C 244 66 222 56 222 66 Z", "#cfe3f5")
                + S("M150 4 l -14 50 M190 10 l -18 50", "none", 5)
                + S("M70 60 C 120 48 180 48 226 60 L 226 78 C 180 66 120 66 70 78 Z", "#fffaf5", 6)
                + `<circle cx="272" cy="98" r="13" fill="#fffaf5" stroke="${ink}" stroke-width="6"/>`;
            break;
        case "hood":       // OS-2 #26 hoodie mode
            g = S("M44 150 C 30 40 100 -6 150 -6 C 200 -6 270 40 256 150 C 240 120 230 70 150 62 C 70 70 60 120 44 150 Z", "#4a3f55")
                + S("M110 64 L 104 104 M190 64 L 196 104", "none", 5)
                + `<circle cx="104" cy="110" r="6" fill="#ffb3a7" stroke="${ink}" stroke-width="3"/><circle cx="196" cy="110" r="6" fill="#ffb3a7" stroke="${ink}" stroke-width="3"/>`;
            break;
        case "crown":
            g = S("M96 60 L 100 8 L 126 34 L 150 -2 L 174 34 L 200 8 L 204 60 Q 150 70 96 60 Z", "#f2c14e")
                + `<circle cx="150" cy="40" r="7" fill="#ffb3a7" stroke="${ink}" stroke-width="3"/>`;
            break;
        default:
            return "";
        }
        return `<svg xmlns="http://www.w3.org/2000/svg" width="300" height="300" viewBox="0 -60 300 300">${g}</svg>`;
    }
}
