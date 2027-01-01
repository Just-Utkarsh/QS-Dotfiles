import "../../../../yashio.sumi/silver" as Silver
import QtQuick
import qs.Commons
import qs.Commons as Commons

Row {
  id: root

  property var chips: []
  property string selectedKey: ""
  property bool compact: false
  property color foreground: Commons.Color.foreground
  property string fontFamily: Style.font.family
  property int cursorIndex: -1
  property bool cursorActive: false

  signal selected(string key)
  signal chipHovered(int index)

  spacing: compact ? Style.space(6) : Style.space(4)

  readonly property color selectedFill: Style.selectedFillFor(foreground, "#f1f1f1", Commons.Color.urgent)
  readonly property color hoverFill: Style.hoverFillFor(foreground, "#f1f1f1", Commons.Color.urgent)
  readonly property color idleBorder: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.12)

  Repeater {
    model: root.chips

    Rectangle {
      required property var modelData
      required property int index
      readonly property bool isSelected: String(modelData.key) === root.selectedKey
      readonly property bool hasCursor: root.cursorActive && root.cursorIndex === index

      width: label.implicitWidth + (root.compact ? Style.space(16) : Style.space(20))
      height: root.compact ? Style.space(24) : Style.space(28)
      radius: Style.space(8)
      Behavior on color { enabled: Commons.Color.pick("glass.motion", "true") !== "false"; ColorAnimation { duration: 95 } }
      color: "transparent"
      Silver.Light { anchors.fill: parent; hot: parent.hasCursor; current: parent.isSelected }
      border.width: 0
      border.color: root.idleBorder

      Text {
        id: label
        anchors.centerIn: parent
        text: modelData.label
        color: isSelected ? Qt.tint("#f1f1f1", Util.alpha(root.foreground, 0.40))
          : hasCursor ? root.foreground : Util.alpha(root.foreground, 0.69)
        font.family: root.fontFamily
        font.pixelSize: root.compact ? Style.font.bodySmall : Style.font.subtitle
        font.weight: isSelected ? Font.DemiBold : Font.Medium
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: if (containsMouse) root.chipHovered(index)
        onClicked: root.selected(String(modelData.key))
      }
    }
  }
}
