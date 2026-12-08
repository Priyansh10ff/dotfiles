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
import qs.modules.mochi.xray // Mochi OS #23
import qs.modules.mochi.guard // Mochi OS-2 #27 #32
import qs.modules.mochi.ospanel
import qs.modules.mochi.bubble // Mochi OS-2 #28 #35
import qs.modules.mochi.hoodie // Mochi OS-2 #26
import qs.modules.mochi.link // Mochi OS-3 link
import qs.modules.mochi.taste // Mochi OS-2 #31
import qs.modules.mochi.dojo // Mochi OS-2 #33
import qs.modules.mochi.menu // MOCHI-WIN menus, pickers, super+number
import qs.modules.mochi.settings // MOCHI-WIN settings app
import qs.modules.mochi.taskmgr // MOCHI-WIN task manager
import qs.modules.mochi.demos // MOCHI-OS-4 demos
import qs.modules.mochi.walkaway // MOCHI-OS-4 #4
import qs.modules.mochi.pocket // MOCHI-OS-4 #21

Scope {
    PanelLoader { extraCondition: !Config.options.bar.vertical; component: MochiTaskbar {} } // Mochi: was Bar {}
    PanelLoader { component: MochiDashboard {} } // Mochi: N01 top-centre hover dashboard (Super+H)
    PanelLoader { component: Background {} }
    PanelLoader { component: MochiSwitcher {} } // Mochi: K05 Alt+Tab
    PanelLoader { component: MochiDesktop {} }
    PanelLoader { extraCondition: MochiConfig.bongo; component: MochiBongo {} } // Mochi: A02 bongo mochi
    PanelLoader { extraCondition: MochiConfig.cameraScreenshot; component: MochiShotsUi {} } // Mochi: A08 camera screenshot stack
    PanelLoader { extraCondition: MochiConfig.saverEnable; component: MochiSaver {} } // Mochi: screensaver (idle 5 min / Super+Ctrl+M); its layer is a LazyLoader, unloaded at rest
    PanelLoader { extraCondition: MochiConfig.xray; component: MochiXray {} } // Mochi OS #23: X-ray overlay (hold Super+Alt+X); LazyLoader, nothing at rest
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
    PanelLoader { component: MochiGuardAlerts {} } // Mochi OS-2: trap + sixth sense alerts
    PanelLoader { component: MochiOsPanel {} } // Mochi OS-2: radar / sense / trap / bubbles / glass / taste / dojo pages
    PanelLoader { extraCondition: MochiConfig.bubble; component: MochiBubbleChips {} }
    PanelLoader { extraCondition: MochiConfig.hoodie; component: MochiHoodieLayer {} }
    PanelLoader { extraCondition: MochiConfig.link; component: MochiLinkLayer {} }
    PanelLoader { component: MochiMenuLayer {} } // MOCHI-WIN: right-click menus, clear recents, snap layouts, displays, super+number
    PanelLoader { component: MochiSettingsWindow {} } // MOCHI-WIN: mochi settings (Super+I); unloaded while closed
    PanelLoader { extraCondition: MochiConfig.taskManager; component: MochiTaskManagerWindow {} } // MOCHI-WIN: task manager (Ctrl+Shift+Esc); unloaded while closed
    PanelLoader { component: MochiDemosIpc {} } // MOCHI-OS-4: `qs ipc call mochiDemos open|photo` (file manager action)
    PanelLoader { extraCondition: MochiConfig.walkAway && MochiConfig.walkAwayDevice !== ""; component: MochiWalkAway {} } // MOCHI-OS-4 #4: walk-away lock
    PanelLoader { extraCondition: MochiConfig.pocket; component: MochiPocketHook {} } // MOCHI-OS-4 #21: pocket mochi (listens only once a phone is paired)
}
