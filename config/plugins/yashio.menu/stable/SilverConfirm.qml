import QtQuick
import qs.Commons

Item {
  id: root

  property bool opened: false
  property string message: ""
  property string cancelText: "Cancel"
  property string confirmText: "Confirm"
  property int selectedIndex: 1
  property color foreground: "#e0e0e0"
  property color selectedText: "#f1f1f1"
  property string fontFamily: Style.font.family

  signal canceled()
  signal confirmed()

  function handleKey(event) {
    if (!root.opened) return false

    if (event.key === Qt.Key_Escape) {
      root.canceled()
      return true
    } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
      root.selectedIndex = root.selectedIndex === 0 ? 1 : 0
      return true
    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      if (root.selectedIndex === 0) root.canceled()
      else root.confirmed()
      return true
    }

    return false
  }

  visible: opened

  MouseArea { anchors.fill: parent; onClicked: root.canceled() }
  Column {
    anchors.centerIn: parent
    width: Math.max(1, parent.width - Style.space(32))
    spacing: Style.space(20)
    Text {
      width: parent.width
      text: root.message
      textFormat: Text.PlainText
      wrapMode: Text.Wrap
      font.family: root.fontFamily
      font.pixelSize: Style.font.title
      horizontalAlignment: Text.AlignHCenter
      color: root.foreground
    }
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: Style.space(10)
      Repeater {
        model: [root.cancelText, root.confirmText]
        delegate: Item {
          required property int index
          required property string modelData
          readonly property bool selected: root.selectedIndex === index
          width: Style.space(88)
          height: Style.space(34)
          Image {
            anchors.fill: parent
            source: "halo.svg"
            opacity: selected ? 0.2 : 0
          }
          Text {
            anchors.centerIn: parent
            text: modelData
            color: root.selectedText
            opacity: selected ? 1 : 0.6
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            font.underline: selected
          }
          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.selectedIndex = index
            onClicked: {
              if (index === 0) root.canceled()
              else root.confirmed()
            }
          }
        }
      }
    }
  }
}
