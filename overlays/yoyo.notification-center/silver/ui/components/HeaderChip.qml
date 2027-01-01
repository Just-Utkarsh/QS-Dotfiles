import "../../../../yashio.sumi/silver" as Silver
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Rectangle {
  id: root

  property string text: ""
  property string tooltipText: ""
  property bool on: false
  property bool enabled: true
  // When on+danger, fill with Commons.Color.urgent (destructive confirms like Empty trash).
  property bool danger: false
  property color contentForeground: Commons.Color.foreground
  property string contentFontFamily: Style.font.family

  signal clicked()

  readonly property color activeFill: root.danger ? Commons.Color.urgent : "#f1f1f1"
  readonly property color hoverFill: Style.hoverFillFor(contentForeground, "#f1f1f1", Commons.Color.urgent)
  readonly property color idleFill: Style.normalFillFor(contentForeground, "#f1f1f1", Commons.Color.urgent)
  readonly property color borderIdle: Qt.rgba(contentForeground.r, contentForeground.g, contentForeground.b, 0.12)

  width: label.implicitWidth + Style.space(16)
  height: Style.space(24)
  radius: Style.space(8)
  opacity: root.enabled ? 1 : 0.4
  color: "transparent"
  Silver.Light { anchors.fill: parent; hot: chipMouse.containsMouse; current: root.on }
  border.width: 0
  border.color: root.on && root.enabled ? root.activeFill : root.borderIdle

  Text {
    id: label
    anchors.centerIn: parent
    text: root.text
    color: root.on && root.enabled ? Qt.tint(root.activeFill, Util.alpha(root.contentForeground, 0.45)) : root.contentForeground
    font.family: root.contentFontFamily
    font.pixelSize: Style.font.caption
    font.weight: Font.Medium
  }

  MouseArea {
    id: chipMouse
    anchors.fill: parent
    enabled: root.enabled
    hoverEnabled: true
    cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: root.clicked()
  }

  PanelToolTip {
    visible: root.tooltipText !== "" && chipMouse.containsMouse
    text: root.tooltipText
    fontFamily: root.contentFontFamily
  }
}
