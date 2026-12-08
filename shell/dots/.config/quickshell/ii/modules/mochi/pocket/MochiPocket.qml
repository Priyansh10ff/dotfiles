pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.modules.mochi

// MOCHI-OS-4 #21 pocket mochi (board F08): the shell end of ~/.local/bin/mochi-pocket.
// The helper serves the phone page (HTTPS on 47802, same Wi-Fi, the link's key) only while a
// phone is paired or pairing is open. Lock: the phone shows "mochi is with you". Unlock: the
// phone hands its queue over; links/notes go to the clipboard, files to ~/Downloads/Mochi.
Singleton {
    id: root
    property var phones: []
    property bool pairing: false
    property bool listening: false
    property string pairSvg: ""
    property string pairUrl: ""
    property string error: ""
    property string lastPaired: ""
    readonly property bool locked: GlobalStates.screenLocked

    function send(s) { if (proc.running) proc.write(s + "\n"); }
    function pair() { lastPaired = ""; send("pair"); }
    function unpair() { pairSvg = ""; send("unpair"); }
    function forget(id) { send("forget " + id); }
    onLockedChanged: send("state " + (locked ? "locked" : "awake"))

    Process {
        id: proc
        running: MochiConfig.pocket
        stdinEnabled: true
        command: ["mochi-pocket"]
        onRunningChanged: {
            if (running) root.send("state " + (root.locked ? "locked" : "awake"));
            else { root.listening = false; root.pairing = false; root.pairSvg = ""; }
        }
        stdout: SplitParser {
            onRead: line => {
                let m; try { m = JSON.parse(line); } catch (e) { return; }
                if (m.phones !== undefined) {
                    root.phones = m.phones; root.pairing = m.pairing; root.listening = m.listening;
                    if (!m.pairing) root.pairSvg = "";
                } else if (m.pair) { root.pairSvg = m.pair.svg; root.pairUrl = m.pair.url; root.error = ""; }
                else if (m.paired) { root.lastPaired = m.paired.name; root.pairSvg = ""; }
                else if (m.error) root.error = m.error;
                else if (m.brought !== undefined && m.brought > 0) {
                    const n = m.brought;
                    MochiWake.say(`i brought ${n} thing${n > 1 ? "s" : ""} back!`, 4200);   // the mascot jumps back and waves
                    const bits = [];
                    if (m.texts) bits.push(`${m.texts} in your clipboard`);
                    if (m.files?.length) bits.push(`${m.files.length} in Downloads/Mochi`);
                    Quickshell.execDetached(["notify-send", "-a", "mochi", `mochi brought ${n} thing${n > 1 ? "s" : ""} back`, bits.join(" · ")]);
                }
            }
        }
    }
    Timer { interval: 180000; running: root.pairing; onTriggered: root.unpair() }   // pairing closes by itself
}
