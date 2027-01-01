import QtQuick
import qs.Commons
import qs.Ui

// Extend this monitor's native tray. Keep the original widgets, their IPC
// registrations, right-click actions and popup anchors alive at all times.
Item {
  id: drawer
  required property Item surface
  required property var bar
  required property bool motion
  readonly property var appIds: ["yashio.remmina", "chyld.easy-capture", "io.github.terrifiedbug.omathock",
    "bert.dropdeck", "io.github.kristoferlund.webcam", "omarchy.system-update"]
  readonly property Item section: {
    if (surface && !bar?.vertical) {
      for (const child of surface.children)
        if (child && child.region === "right" && "entries" in child) return child
    }
    return null
  }
  readonly property var slots: {
    const result = []
    const row = section?.item
    if (row) {
      for (const child of row.children)
        if (child && "moduleName" in child && "activeItem" in child) result.push(child)
    }
    return result
  }
  readonly property var apps: slots.filter(slot => appIds.includes(slot.moduleName))
  readonly property Item traySlot: slots.find(slot => slot.moduleName === "omarchy.tray") ?? null
  // During a plugin rescan the slot briefly contains an empty Item.
  readonly property Item tray: {
    const item = traySlot?.activeItem
    return item && "expanded" in item ? item : null
  }
  readonly property bool hasTray: !!tray && tray.visible && traySlot.width > 0
  readonly property bool busy: apps.some(slot => (slot.activeItem && slot.panelOpen) || slot.activeItem?.opened === true
    || slot.activeItem?.recording === true || slot.activeItem?.streamLive === true) || !!tray?.trayMenuOpen || !!tray?.managePopupOpen
  readonly property bool inside: fallbackHover.hovered || (hasTray && traySlot.hovered)
    || apps.some(slot => slot.hovered)
  property bool expanded: false
  property real progress: expanded ? 1 : 0
  Behavior on progress {
    enabled: drawer.motion
    NumberAnimation { duration: 315; easing.type: Easing.InOutSine }
  }

  // Keep subpixel widths through the slide and fade in once icons have room.
  readonly property real fade: Math.max(0, (progress - 0.32) / 0.68)
  readonly property real ink: fade * fade * (3 - 2 * fade)

  function sync() {
    if (busy || fallbackHover.hovered || (hasTray && tray.expanded)) expanded = true
    if (expanded && (inside || busy)) {
      linger.stop()
      // The tray's own hover handler leaves when crossing onto an app.
      if (hasTray && !tray.expanded) tray.expanded = true
    } else if (expanded && !linger.running) linger.start()
  }
  onInsideChanged: Qt.callLater(sync)
  onBusyChanged: Qt.callLater(sync)
  onHasTrayChanged: Qt.callLater(sync)
  readonly property bool trayOpen: tray?.expanded === true
  onTrayOpenChanged: Qt.callLater(sync)
  Timer {
    id: linger
    interval: 260
    onTriggered: {
      if (drawer.inside || drawer.busy) return
      drawer.expanded = false
      if (drawer.tray) drawer.tray.expanded = false
    }
  }

  // Size only the grouped slots. The right-aligned Row stays anchored, so
  // opening the drawer never shifts the status icons or the centered clock.
  Instantiator {
    model: drawer.apps
    delegate: QtObject {
      id: mount
      required property var modelData
      readonly property Item slot: modelData
      Component.onCompleted: {
        slot.width = Qt.binding(() => mount.slot.implicitWidth * drawer.progress)
        slot.opacity = Qt.binding(() => drawer.ink)
        slot.enabled = Qt.binding(() => drawer.expanded && drawer.progress > 0.8)
        slot.clip = Qt.binding(() => drawer.progress < 1)
      }
      Component.onDestruction: {
        const item = slot
        if (!item) return
        item.width = Qt.binding(function() { return this.implicitWidth })
        item.opacity = 1
        item.enabled = true
        item.clip = false
      }
    }
  }

  // If the last tray app (e.g. Remmina) exits, retain an independent handle.
  BarIconButton {
    id: fallback
    parent: drawer.surface
    z: 3
    visible: !drawer.hasTray && drawer.apps.length > 0
    bar: drawer.bar
    x: (drawer.section?.x ?? 0) - width
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    text: "\uf053"
    tooltipText: "Apps"
    onPressed: { drawer.expanded = true; drawer.sync() }
    HoverHandler { id: fallbackHover }
  }
}
