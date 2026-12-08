import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi.pocket

// Keeps the pocket mochi singleton (and so its helper) alive while the feature is on.
// `qs ipc call mochiPocket pair|unpair|state`: the same as the buttons in settings > phone.
Scope {
    readonly property bool listening: MochiPocket.listening
    IpcHandler {
        target: "mochiPocket"
        function pair(): void { MochiPocket.pair(); }
        function unpair(): void { MochiPocket.unpair(); }
        function state(): string { return JSON.stringify({ phones: MochiPocket.phones.length, pairing: MochiPocket.pairing, listening: MochiPocket.listening }); }
    }
}
