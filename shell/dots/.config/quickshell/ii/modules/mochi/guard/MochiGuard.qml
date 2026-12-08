pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// MOCHI-OS #27 trap + #32 sixth sense: the shell end of ~/.local/bin/mochi-guard
// ($XDG_RUNTIME_DIR/mochi/guard.sock, JSON lines). If the guard isn't running nothing shows.
Singleton {
    id: root
    property var status: ({ helper: false, learning: true, day: 1, days: 14, paused: false, door: "", baits: [], dojo: false })
    property var alerts: []          // newest first, at most 5 on screen
    property var asks: []            // held opens waiting for an answer
    property var apps: []            // what sixth sense learned (on request)
    property var log: []             // last 30 alerts (for the dashboard)
    // MOCHI-NOTIF: how catch cards show (settings > notifications): "cards" stay until ok,
    // "fade" go after 15 s (frozen ones stay), "quiet" only logs (held opens always ask)
    readonly property string cardMode: ["cards", "fade", "quiet"].includes(MochiConfig.get("notifs.guardCards", "cards")) ? MochiConfig.get("notifs.guardCards", "cards") : "cards"
    readonly property bool connected: sock.connected
    readonly property bool spooked: asks.length > 0 || alerts.some(a => Date.now() - a.seen < 8000)
    signal caught(var alert)

    function send(obj) {
        if (!sock.connected) return false;
        sock.write(JSON.stringify(obj) + "\n");
        sock.flush();
        return true;
    }
    function answer(id, choice) { send({ t: "answer", id: id, choice: choice }); asks = asks.filter(a => a.id !== id); }
    function freeze(pid) { send({ t: "freeze", pid: pid }); }
    function thaw(pid) { send({ t: "thaw", pid: pid }); }
    function pause(on) { send({ t: "pause", on: on }); }
    function relearn() { send({ t: "relearn" }); }
    function forget(app, what, item) { send({ t: "forget", app: app, what: what, item: item }); }
    function dojo(on) { send({ t: "dojo", on: on }); }
    function refresh() { send({ t: "state" }); }
    function dismiss(a) { alerts = alerts.filter(x => x.key !== a.key); }   // cards get copies: match by key

    Socket {
        id: sock
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/mochi/guard.sock`
        connected: true
        parser: SplitParser {
            onRead: line => {
                let m;
                try { m = JSON.parse(line); } catch (e) { return; }
                switch (m.t) {
                case "status": root.status = m; break;
                case "state": root.apps = m.apps ?? []; root.asks = m.asks ?? root.asks; break;
                case "ask":
                    m.seen = Date.now();
                    root.asks = [...root.asks.filter(a => a.id !== m.id), m];
                    MochiMood.poke("oh");
                    break;
                case "resolved": root.asks = root.asks.filter(a => a.id !== m.id); break;
                case "alert":
                    m.seen = Date.now();
                    m.frozen = false;
                    m.key = `${m.time}-${m.pid ?? m.from ?? ""}-${Math.random()}`;
                    root.alerts = [m, ...root.alerts].slice(0, 5);
                    root.log = [m, ...root.log].slice(0, 30);
                    MochiMood.poke("oh");
                    root.caught(m);
                    break;
                case "frozen":    // stays up so you can let it go
                    root.alerts = root.alerts.map(a => a.pid === m.pid ? Object.assign({}, a, { frozen: true }) : a);
                    break;
                case "thawed": case "gone":   // let go, or it had already exited: done
                    root.alerts = root.alerts.filter(a => a.pid !== m.pid);
                    break;
                }
            }
        }
        onConnectedChanged: if (connected) root.refresh()
    }
    Timer { // reconnect (guard restarted / started after the shell)
        interval: 5000; repeat: true; running: !sock.connected
        onTriggered: { sock.connected = false; sock.connected = true; }
    }
    Timer { interval: 1000; repeat: true; running: root.alerts.length > 0 || root.asks.length > 0
        onTriggered: {
            if (root.cardMode !== "cards")
                root.alerts = root.alerts.filter(a => a.frozen || Date.now() - a.seen < (root.cardMode === "quiet" ? 8000 : 15000));
            root.alertsChanged(); root.asksChanged();
        } }   // ages, countdowns

    IpcHandler {
        target: "mochiGuard"
        function status(): string { return JSON.stringify({ connected: root.connected, status: root.status, alerts: root.alerts.length, asks: root.asks }); }
        function answer(id: int, choice: string): void { root.answer(id, choice); }
        function clear(): void { root.alerts = []; }
    }
}
