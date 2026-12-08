pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi
import qs.modules.mochi.life

// MOCHI-OS batch 3: the shell end of ~/.local/bin/mochi-linkd ($XDG_RUNTIME_DIR/mochi/link.sock,
// JSON lines). The daemon keeps all state; this mirrors it and answers its "ask" cards.
// If the link isn't running nothing shows (and every "ask every time" is a no).
Singleton {
    id: root
    readonly property bool enabled: MochiConfig.link
    readonly property bool connected: sock.connected
    property var st: ({ me: {}, off: false, firewall: false, features: {}, friends: [], nearby: [], notes: [],
                        received: [], transfers: [], windows: [], jobs: [], asks: [], visitors: [] })
    readonly property var friends: st.friends ?? []
    readonly property var online: friends.filter(f => f.online)
    readonly property bool off: st.off ?? false
    readonly property var visitOut: st.visitOut ?? null           // my mochi is away
    readonly property var visitors: st.visitors ?? []
    readonly property var asks: st.asks ?? []
    readonly property var jobsRunning: (st.jobs ?? []).filter(j => j.state === "running")
    readonly property bool lending: jobsRunning.length > 0          // headband on the mascot
    property string lastCode: ""
    property string lastError: ""
    property string joinResult: ""
    property bool doodleOpen: false
    property var portalFiles: []                                    // waiting for "which friend?"
    signal act(string side, string fp, string a, string from)       // visit moves
    signal sent(string fp)                                          // mochi carries a card off-screen

    function send(obj) {
        if (!sock.connected) return false;
        sock.write(JSON.stringify(obj) + "\n");
        sock.flush();
        return true;
    }
    function friend(fp) { return friends.find(f => f.fp === fp) ?? null; }
    function setOff(on) { send({ t: "off", on: on }); }
    function pairHost() { lastCode = ""; joinResult = ""; send({ t: "pair_host", req: "pair" }); }
    function pairCancel() { lastCode = ""; send({ t: "pair_cancel" }); }
    function pairJoin(target, code) { joinResult = "trying…"; send({ t: "pair_join", target: target, code: code, req: "join" }); }
    function setPerm(fp, cap, v) { send({ t: "perm", fp: fp, cap: cap, value: v }); }
    function remove(fp) { send({ t: "remove", fp: fp }); }
    function visit(fp) { lastError = ""; send({ t: "visit", fp: fp, req: "visit" }); }
    function visitAct(a, note) { send({ t: "visit_act", a: a, note: note ?? null }); if (a !== "note" && a !== "home") act("out", visitOut?.fp ?? "", a, "me"); }
    function hostAct(fp, a) { send({ t: "host_act", fp: fp, a: a }); if (a !== "home") act("in", fp, a, "me"); }
    function dismissNote(id) { send({ t: "note_dismiss", id: id }); }
    function clearReceived() { send({ t: "received_clear" }); }
    function answer(id, ok) { send({ t: "answer", id: id, ok: ok }); }
    function sendFiles(fp, paths) {
        lastError = "";
        const clean = paths.map(p => String(p).replace(/^file:\/\//, "")).map(p => decodeURIComponent(p)).filter(p => p.length);
        if (!clean.length) return;
        send({ t: "send", fp: fp, paths: clean, req: "send" });
        sent(fp);
    }
    function offerFiles(paths) {           // from the portal or Dolphin: pick a friend if needed
        const p = paths.filter(x => String(x).length);
        if (!p.length) return;
        if (online.length === 1) sendFiles(online[0].fp, p);
        else portalFiles = p;
    }
    function throwApp(fp, cmd, title) { lastError = ""; send({ t: "throw", fp: fp, cmd: cmd, title: title, req: "throw" }); }
    function cut(sid) { send({ t: "cut", sid: sid }); }
    function stopJob(jid) { send({ t: "job_stop", jid: jid }); }
    function showInFolder(path) { Quickshell.execDetached(["dbus-send", "--session", "--dest=org.freedesktop.FileManager1", "--type=method_call",
        "/org/freedesktop/FileManager1", "org.freedesktop.FileManager1.ShowItems", `array:string:file://${path}`, "string:"]); }

    // my mochi's look, so friends see the right colour and hat
    readonly property string look: JSON.stringify({ c: MochiFlavour.target.toString(), h: MochiLife.hat })
    onLookChanged: sendLook()
    function sendLook() {
        const c = MochiFlavour.target;
        const hex = "#" + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join("");
        send({ t: "look", color: hex, hat: MochiLife.hat === "crown" ? "" : MochiLife.hat });
    }

    Socket {
        id: sock
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/mochi/link.sock`
        connected: root.enabled
        parser: SplitParser {
            onRead: line => {
                let m;
                try { m = JSON.parse(line); } catch (e) { return; }
                switch (m.t) {
                case "state": root.st = m; break;
                case "ask": MochiMood.poke("oh"); break;
                case "visit_act": root.act(m.side, m.fp, m.a, m.from ?? ""); if (m.a === "nap") MochiMood.poke("nap"); break;
                case "visit_end": root.act(m.side, m.fp, "end", m.why ?? ""); break;
                case "note": MochiMood.poke("oh"); break;
                case "reply":
                    if (m.req === "pair") root.lastCode = m.code ?? "";
                    else if (m.req === "join") root.joinResult = m.ok ? `added ${m.name}` : (m.error ?? "didn't work");
                    else if (m.ok === false) root.lastError = m.error ?? "that didn't work";
                    break;
                case "paired": root.lastCode = ""; root.joinResult = `added ${m.name}`; break;
                case "pair_failed": root.lastCode = ""; root.joinResult = `didn't work: ${m.why}`; break;
                case "error": root.lastError = m.text; break;
                }
            }
        }
        onConnectedChanged: if (connected) { root.send({ t: "hello", shell: true }); root.sendLook(); }
    }
    Timer { // reconnect (link restarted / started after the shell)
        interval: 5000; repeat: true; running: root.enabled && !sock.connected
        onTriggered: { sock.connected = false; sock.connected = true; }
    }
    Timer { interval: 1000; repeat: true; running: root.asks.length > 0 || root.jobsRunning.length > 0; onTriggered: root.stChanged() }

    IpcHandler {
        target: "mochiLink"
        function status(): string { return JSON.stringify({ connected: root.connected, off: root.off, friends: root.friends.map(f => [f.name, f.online]), visitors: root.visitors.length, asks: root.asks.length }); }
        function sendPick(paths: string): void { root.offerFiles(paths.split("\n")); }
        function answer(id: string, ok: bool): void { root.answer(id, ok); }
        function clearReceived(): void { root.clearReceived(); }
    }
}
