pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// A06 step 4: once per login (a marker in $XDG_RUNTIME_DIR, gone after logout/reboot; shell
// restarts don't replay it) the desktop mascot starts at the bottom centre, where the boot and
// login mochi sat, waves for ~2s, hops to its corner, and the taskbar slides up once.
Singleton {
    id: root
    property bool waving: false      // mascot at the bottom centre, waving
    property bool taskbarPeek: false // taskbar shown once, after the hop

    // Unlock hello: every time the lock screen goes away the mochi waves where it sits and says
    // hi in a bubble. The words follow how long you were away. Switch: mascot > "says hi after
    // unlock" (unlockHello).
    property bool hello: false
    property string greeting: ""
    property real lockedAt: 0
    property string lastMorning: ""     // the date of the last "good morning", so it's once a day
    readonly property string who: (Quickshell.env("USER") || "").toLowerCase()
    readonly property bool locked: MochiConfig.locked
    onLockedChanged: {
        if (locked) { lockedAt = Date.now(); hello = false; greeting = ""; return; }
        if (lockedAt) greet((Date.now() - lockedAt) / 60000);
    }
    function greet(away) {
        if (MochiConfig.get("unlockHello", true) === false || MochiConfig.livingMochi === false) return;
        const d = new Date(), h = d.getHours(), day = d.toDateString();
        const pick = l => l[Math.floor(Math.random() * l.length)];
        let t;
        if (h >= 5 && h < 12 && away >= 30 && lastMorning !== day) { t = `good morning, ${who}`; lastMorning = day; }
        else if (away < 3) t = pick(["that was quick!", "oh, hi again", "back already?"]);
        else if (away < 45) t = pick([`welcome back, ${who}`, "hi hi!", "i kept your seat warm"]);
        else if (away < 240) t = pick(["missed you!", `there you are, ${who}`, "yay, you're back"]);
        else t = pick([`hi ${who}! long time`, "you were gone ages", "hello again!"]);
        if (h >= 23 || h < 4) t = pick(["it's late… hi though", `sleepy hi, ${who}`]);
        greeting = t;
        hello = true;
        helloTimer.restart();
    }
    // MOCHI-OS-4: any other line in the same bubble + wave (walk-away "bye", pocket mochi's delivery)
    function say(text, ms) {
        if (MochiConfig.livingMochi === false) return;
        greeting = text; hello = true;
        helloTimer.interval = ms ?? 3800; helloTimer.restart();
    }
    Timer { id: helloTimer; interval: 3800; onTriggered: { root.hello = false; root.greeting = ""; interval = 3800; } }

    function start() {
        waving = true;
        waveTimer.restart();
    }
    Timer { id: waveTimer; interval: 2200; onTriggered: { root.waving = false; peekDelay.restart(); } }
    Timer { id: peekDelay; interval: 700; onTriggered: { root.taskbarPeek = true; peekTimer.restart(); } }
    Timer { id: peekTimer; interval: 1600; onTriggered: root.taskbarPeek = false }

    Process {
        running: MochiConfig.wakeUp
        command: ["sh", "-c", "f=\"${XDG_RUNTIME_DIR:-/tmp}/mochi-woke\"; if [ -e \"$f\" ]; then echo seen; else : > \"$f\"; echo new; fi"]
        stdout: StdioCollector {
            id: out
            onStreamFinished: if (out.text.trim() === "new") root.start()
        }
    }

    IpcHandler {
        target: "mochiWake"
        function replay(): void { root.start() }   // see it again without logging out
        function hello(minutesAway: int): void { if (!root.locked) root.greet(minutesAway); }   // try it
    }
}
