import QtQuick
import "../../../plugins/yashio.sumi/silver" as Silver
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "yashio.workspaces"

  function workspaceById(id) {
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      if (values[i].id === id) return values[i]
    }

    return null
  }

  function workspaceIds() {
    var ids = [1, 2, 3, 4, 5]
    var values = Hyprland.workspaces.values

    for (var i = 0; i < values.length; i++) {
      var id = values[i].id
      if (id > 0 && id <= 10 && ids.indexOf(id) === -1) ids.push(id)
    }

    ids.sort(function(left, right) { return left - right })
    return ids
  }

  function focusWorkspace(id) {
    if (!root.bar) return
    root.bar.run("hyprctl dispatch " + Util.shellQuote("hl.dsp.focus({ workspace = \"" + id + "\" })"))
  }

  readonly property bool motion: Commons.Color.pick("glass.motion", "true") !== "false"
  readonly property bool kanji: Commons.Color.pick("glass.kanji", "true") !== "false"
  readonly property color ink: bar ? bar.barForeground : Commons.Color.bar.text
  readonly property var ids: workspaceIds()
  readonly property int current: Hyprland.focusedWorkspace ? ids.indexOf(Hyprland.focusedWorkspace.id) : -1
  readonly property int pitch: Style.space(20)
  readonly property int length: ids.length * pitch + Style.space(5)
  implicitWidth: vertical ? barSize : length
  implicitHeight: vertical ? length : barSize

  // Keep the built-in bar in charge of all plugin services and hit testing.
  // Locate this monitor's layout by the two edge ModuleLists. Only read visual
  // geometry and hover state, never descend inside another widget.
  function layoutSurface() {
    for (var node = root.parent; node; node = node.parent) {
      var edges = 0
      for (var child of node.children) {
        if (child && "entries" in child && "region" in child) edges++
      }
      if (edges >= 2) return node
    }
    return null
  }
  readonly property Item surface: layoutSurface()
  // Optional one-shot geometry check for diagnosing a tray layout after login.
  Timer {
    running: Commons.Color.pick("glass.debug-bar", "false") === "true"
    interval: 1900
    onTriggered: console.debug("Navbar", root.surface?.width, "x", root.barSize,
      "background", Commons.Color.bar.background, "frost", Commons.Color.popups.background, "tray ready", !!drawer.tray, "tray items", drawer.tray?.drawerCount,
      "apps", drawer.apps.length, "widths", drawer.apps.map(s => s.width).join(","),
      "natural widths", drawer.apps.map(s => s.implicitWidth).join(","), "clock", root.cells.find(c => c.slot.moduleName === "yashio.clock")?.start)
  }

  function collectSlots(node, offset, out) {
    for (var child of node.children) {
      if (!child || child === glass || !child.visible) continue
      var start = offset + (vertical ? child.y : child.x)
      if ("moduleName" in child && "region" in child) {
        var span = vertical ? child.height : child.width
        if (child.moduleName !== "omarchy.spacer")
          out.push({start: start, end: start + span, slot: child})
      } else {
        collectSlots(child, start, out)
      }
    }
  }

  readonly property var cells: {
    var slots = []
    if (surface) collectSlots(surface, 0, slots)
    return slots
  }

  Item {
    id: glass
    parent: root.surface
    anchors.fill: parent
    z: -5
    Rail {
      visible: !root.bar?.transparent
      anchors.fill: parent
      vertical: root.vertical
      cells: root.cells
    }
    AppDrawer {
      id: drawer
      surface: root.surface
      bar: root.bar
      motion: root.motion
    }
    Repeater {
      model: root.cells.length
      Silver.Light {
        id: parentLight
        required property int index
        readonly property var cell: root.cells[index] || null
        readonly property var slot: cell?.slot ?? null
        readonly property real span: cell ? cell.end - cell.start : 0
        readonly property bool separate: !!slot && span > 0 && slot.moduleName !== root.moduleName
          && slot.moduleName !== "yashio.clock" && slot.moduleName !== "omarchy.tray"
        vertical: root.vertical
        x: vertical ? 0 : (cell ? cell.start : 0) - 5
        y: vertical ? (cell ? cell.start : 0) - 5 : 0
        width: vertical ? root.barSize : span + 10
        height: vertical ? span + 10 : root.barSize
        inset: 3
        hot: separate && slot.hovered
        current: separate && slot.panelOpen
        visible: separate && level > 0
      }
    }
  }

  Silver.Light {
    id: focusMark
    readonly property int size: Math.min(root.barSize - 8, root.pitch - 2)
    property real offset: Style.space(2) + Math.max(0, root.current) * root.pitch
    Behavior on offset { enabled: root.motion; NumberAnimation { duration: 235; easing.type: Easing.InOutSine } }
    hot: root.current >= 0
    vertical: root.vertical
    x: vertical ? 0 : offset - 2
    y: vertical ? offset - 2 : 0
    width: vertical ? root.barSize : root.pitch + 4
    height: vertical ? root.pitch + 4 : root.barSize
    inset: 4
  }

  Repeater {
    model: root.ids
    WidgetButton {
      id: key
      required property int index
      required property int modelData
      readonly property var workspace: root.workspaceById(modelData)
      readonly property bool occupied: workspace !== null && workspace.toplevels.values.length > 0
      readonly property bool focused: root.current === index
      bar: root.bar
      x: root.vertical ? 0 : Style.space(2) + index * root.pitch
      y: root.vertical ? Style.space(2) + index * root.pitch : 0
      fixedWidth: root.vertical ? root.barSize : root.pitch
      fixedHeight: root.vertical ? root.pitch : root.barSize
      fontFamily: Style.font.family
      fontSize: Style.font.body
      text: root.kanji ? "一二三四五六七八九十"[modelData - 1] : String(modelData)
      tooltipText: "Workspace " + modelData
      foreground: focused || tooltipHovered ? "#fafafa" : root.ink
      property real emphasis: focused || tooltipHovered ? 1 : 0
      Behavior on emphasis { enabled: root.motion; NumberAnimation { duration: 190; easing.type: Easing.InOutSine } }
      layer.enabled: emphasis > 0 && GraphicsInfo.api !== GraphicsInfo.Software
      layer.effect: Silver.Glow { shadowOpacity: key.emphasis * 0.34 }
      opacity: focused || tooltipHovered ? 1 : occupied ? 0.84 : 0.53
      Behavior on opacity { enabled: root.motion; NumberAnimation { duration: 190; easing.type: Easing.InOutSine } }
      onPressed: root.focusWorkspace(modelData)

      Silver.Light {
        anchors.fill: parent
        inset: 4
        vertical: root.vertical
        hot: key.tooltipHovered && !key.focused
      }
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.vertical ? 1 : 4
        width: 3
        height: 2
        radius: 1
        color: Util.alpha(root.ink, 0.55)
        visible: key.occupied && !key.focused
      }
    }
  }
}
