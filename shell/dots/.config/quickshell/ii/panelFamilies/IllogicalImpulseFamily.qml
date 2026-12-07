import QtQuick
import Quickshell

import qs.modules.common
import qs.modules.ii.background
import qs.modules.ii.bar
import qs.modules.ii.cheatsheet
import qs.modules.ii.dock
import qs.modules.ii.lock
import qs.modules.ii.mediaControls
import qs.modules.ii.notificationPopup
import qs.modules.ii.onScreenDisplay
import qs.modules.ii.onScreenKeyboard
import qs.modules.ii.overview
import qs.modules.ii.polkit
import qs.modules.ii.regionSelector
import qs.modules.ii.screenCorners
import qs.modules.ii.screenTranslator
import qs.modules.ii.sessionScreen
import qs.modules.ii.sidebarLeft
import qs.modules.ii.sidebarRight
import qs.modules.ii.overlay
import qs.modules.ii.verticalBar
import qs.modules.ii.wallpaperSelector
import qs.modules.mochi.taskbar
import qs.modules.mochi.dashboard // Mochi
import qs.modules.mochi.launcher
import qs.modules.mochi.panels
import qs.modules.mochi.desktop
import qs.modules.mochi.power
import qs.modules.mochi.switcher
import qs.modules.mochi.lock
import qs.modules.mochi // Mochi: MochiConfig switches (MOCHI-ALIVE)
import qs.modules.mochi.bongo
import qs.modules.mochi.shots
import qs.modules.mochi.saver // Mochi: MOCHI-SAVER

Scope {
    PanelLoader { extraCondition: !Config.options.bar.vertical; component: MochiTaskbar {} } // Mochi: was Bar {}
    PanelLoader { component: MochiDashboard {} } // Mochi: N01 top-centre hover dashboard (Super+H)
    PanelLoader { component: Background {} }
    PanelLoader { component: MochiSwitcher {} } // Mochi: K05 Alt+Tab
    PanelLoader { component: MochiDesktop {} }
    PanelLoader { extraCondition: MochiConfig.bongo; component: MochiBongo {} } // Mochi: A02 bongo mochi
    PanelLoader { extraCondition: MochiConfig.cameraScreenshot; component: MochiShotsUi {} } // Mochi: A08 camera screenshot stack
    PanelLoader { extraCondition: MochiConfig.saverEnable; component: MochiSaver {} } // Mochi: screensaver (idle 5 min / Super+Ctrl+M); its layer is a LazyLoader, unloaded at rest
    PanelLoader { component: MochiLockPreview {} } // Mochi: lock screen preview (IPC, for screenshots) // Mochi: K01 desktop widgets + mascot
    PanelLoader { component: Cheatsheet {} }
    PanelLoader { extraCondition: Config.options.dock.enable; component: Dock {} }
    PanelLoader { component: Lock {} }
    PanelLoader { component: MediaControls {} }
    PanelLoader { component: MochiToasts {} } // Mochi: was NotificationPopup {}
    PanelLoader { component: MochiOsd {} } // Mochi: was OnScreenDisplay {}
    PanelLoader { component: OnScreenKeyboard {} }
    PanelLoader { component: Overlay {} }
    PanelLoader { component: MochiLauncher {} } // Mochi: was Overview {}
    PanelLoader { component: Polkit {} }
    PanelLoader { component: RegionSelector {} }
    PanelLoader { component: ScreenCorners {} }
    PanelLoader { component: ScreenTranslator {} }
    PanelLoader { component: MochiPowerMenu {} } // Mochi: was SessionScreen {}
    PanelLoader { component: SidebarLeft {} }
    PanelLoader { component: MochiQuickSettings {} } // Mochi: was SidebarRight {}
    PanelLoader { component: MochiNotificationCenter {} } // Mochi: K04
    PanelLoader { extraCondition: Config.options.bar.vertical; component: VerticalBar {} }
    PanelLoader { component: WallpaperSelector {} }
}
