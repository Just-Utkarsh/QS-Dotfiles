import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: rail
  required property bool vertical
  required property var cells
  readonly property real edge: Style.space(10)
  readonly property int gap: height < 26 && !vertical ? 1 : 2

  Rectangle {
    id: shell
    anchors.fill: parent
    anchors.leftMargin: rail.vertical ? rail.gap : rail.edge
    anchors.rightMargin: anchors.leftMargin
    anchors.topMargin: rail.vertical ? rail.edge : rail.gap
    anchors.bottomMargin: anchors.topMargin
    // Same translucent fill as KeyboardPanel. The omarchy-bar layer
    // handles the frost only where the surface has nonzero alpha.
    radius: Math.min(Style.cornerRadius, Style.space(7), height / 2, width / 2)
    antialiasing: true
    color: Commons.Color.popups.background
  }

  // Optical dividers use each module's actual coordinates on this output.
  Repeater {
    model: rail.vertical ? 0 : rail.cells.length
    Rectangle {
      required property int index
      readonly property var cell: rail.cells[index]
      readonly property string name: cell?.slot?.moduleName ?? ""
      visible: name === "yashio.clock" || name === "yashio.system" || name === "yashio.weather"
      width: 1
      height: Style.space(13)
      x: cell ? Math.round(cell.start) : 0
      anchors.verticalCenter: parent.verticalCenter
      gradient: Gradient {
        GradientStop { position: 0; color: "#00dddddd" }
        GradientStop { position: 0.5; color: "#49dddddd" }
        GradientStop { position: 1; color: "#00dddddd" }
      }
    }
  }
}
