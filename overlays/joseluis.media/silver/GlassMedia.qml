import "../../yashio.sumi/silver" as Silver
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// MPRIS now-playing bar widget.
//   left click  -> open/close the panel
//   right click -> play/pause
//   middle      -> next track
//   scroll      -> volume up/down
// The island keeps the cover visible and expands for a playing track.
// By default the spectrum is live only on hover or in the panel.
// In the popup, the panel shows cover art, title/artist, media controls and a live seek
// bar.
BarWidget {
  id: root
  moduleName: "joseluis.media"

  readonly property var players: Mpris.players ? Mpris.players.values : []
  readonly property var defaultSink: Pipewire.defaultAudioSink

  property string preferredKey: ""
  property bool popupOpen: false
  property real positionValue: 0
  property bool userSeeking: false

  readonly property int visualizerBars: 5
  property var levels: []
  property int cavaFailures: 0
  property bool cavaOk: true

  readonly property string cavaConfigPath: String(Qt.resolvedUrl("../glass/glass-cava.conf")).replace("file://", "")
  readonly property real coverSize: Math.max(12, Math.round(root.barSize * 0.62))

  function isProxy(player) {
    var dbus = String(player && player.dbusName || "").toLowerCase()
    var entry = String(player && player.desktopEntry || "").toLowerCase()
    return dbus.indexOf("playerctld") !== -1 || entry === "playerctld"
  }

  function hasMetadata(player) {
    return !!(player && (player.trackTitle || player.trackArtist || player.identity || player.desktopEntry))
  }

  function playerKey(player) {
    return player ? String(player.dbusName || player.desktopEntry || player.identity || "") : ""
  }

  readonly property var activePlayer: {
    var preferred = null
    var playing = null
    var playingProxy = null
    var track = null
    var trackProxy = null
    var identity = null

    for (var i = 0; i < players.length; i++) {
      var p = players[i]
      if (!p) continue
      var proxy = isProxy(p)
      if (preferredKey && playerKey(p) === preferredKey && hasMetadata(p)) preferred = p
      if (p.isPlaying) {
        if (!proxy && !playing) playing = p
        else if (proxy && !playingProxy) playingProxy = p
      } else if (hasMetadata(p)) {
        if (!proxy && !track) track = p
        else if (proxy && !trackProxy) trackProxy = p
      } else if (!proxy && !identity) {
        identity = p
      }
    }

    if (preferred && preferred.isPlaying) return preferred
    return playing || playingProxy || preferred || track || trackProxy || identity || null
  }

  readonly property bool hasMedia: activePlayer !== null
    && !!(activePlayer.trackTitle || activePlayer.trackArtist || activePlayer.identity)
  readonly property string title: activePlayer ? (activePlayer.trackTitle || "") : ""
  readonly property string artist: activePlayer ? (activePlayer.trackArtist || "") : ""
  readonly property string album: activePlayer ? (activePlayer.trackAlbum || "") : ""
  readonly property string artUrl: activePlayer ? (activePlayer.trackArtUrl || "") : ""
  readonly property bool playing: activePlayer ? !!activePlayer.isPlaying : false

  readonly property real trackLength: activePlayer && activePlayer.lengthSupported
    ? Math.max(0, activePlayer.length) : 0

  function action(name) {
    var p = activePlayer
    if (!p) return
    if (name === "next" && p.canGoNext) p.next()
    else if (name === "previous" && p.canGoPrevious) p.previous()
    if (playerKey(p) !== "") preferredKey = playerKey(p)
  }

  function togglePlayPause() {
    var p = activePlayer
    if (!p) return
    if (p.isPlaying && p.canPause) p.pause()
    else if (!p.isPlaying && p.canPlay) p.play()
    else if (p.canTogglePlaying) p.togglePlaying()
    if (playerKey(p) !== "") preferredKey = playerKey(p)
  }

  function changeVolume(delta) {
    var p = activePlayer
    if (p && p.canControl && p.volumeSupported) {
      p.volume = Math.max(0, Math.min(1, p.volume + delta))
    } else if (defaultSink && defaultSink.audio) {
      defaultSink.audio.volume = Math.max(0, Math.min(1, defaultSink.audio.volume + delta))
    }
  }

  function seekTo(position) {
    var p = activePlayer
    if (!p) return
    var clamped = Math.max(0, Math.min(trackLength, position))
    if (p.canSeek && p.positionSupported) p.position = clamped
    else if (p.canSeek) p.seek(clamped - p.position)
    positionValue = clamped
  }

  function formatTime(seconds) {
    var total = Math.max(0, Math.floor(seconds || 0))
    var hours = Math.floor(total / 3600)
    var minutes = Math.floor((total % 3600) / 60)
    var secs = total % 60
    function pad(n) { return n < 10 ? "0" + n : "" + n }
    return hours > 0
      ? hours + ":" + pad(minutes) + ":" + pad(secs)
      : minutes + ":" + pad(secs)
  }

  function ingestLevels(line) {
    if (!line) return
    var parts = String(line).split(";")
    var out = []
    for (var i = 0; i < root.visualizerBars && i < parts.length; i++) {
      var v = parseInt(parts[i], 10)
      out.push(isNaN(v) ? 0 : Math.max(0, Math.min(1, v / 100)))
    }
    if (out.length > 0) root.levels = out
  }

  // ---- Popup contract so shell.summon/hide/toggle routing can drive it.
  readonly property bool opened: popupOpen

  function open() { if (root.hasMedia) popupOpen = true }
  onPopupOpenChanged: if (popupOpen && activePlayer) positionValue = activePlayer.position
  function close() { popupOpen = false }

  function togglePanel() {
    if (root.hasMedia) popupOpen = !popupOpen
    else popupOpen = false
  }

  onHasMediaChanged: if (!hasMedia) popupOpen = false
  onActivePlayerChanged: positionValue = activePlayer ? activePlayer.position : 0
  onPlayingChanged: if (playing) {
    cavaFailures = 0
    cavaOk = true
  }

  readonly property string mode: Commons.Color.pick("glass.spectrum", "hover")
  readonly property bool motion: Commons.Color.pick("glass.motion", "true") !== "false"
  readonly property bool showLevels: playing && motion && (mode === "playing" ||
    (mode === "hover" && (button.tooltipHovered || popupOpen)))
  onShowLevelsChanged: if (!showLevels) {
    cavaProc.running = false
    levels = []
  }
  readonly property color ink: bar ? bar.barForeground : Commons.Color.bar.text
  readonly property real maxTitle: Math.max(0, Math.min(200, Number(Commons.Color.pick("glass.title-width", "112")) || 0))
  readonly property real targetWidth: playing || button.tooltipHovered || popupOpen
    ? Math.min(maxTitle, Math.ceil(track.implicitWidth)) : 0
  property real captionWidth: targetWidth
  Behavior on captionWidth { enabled: root.motion; NumberAnimation { duration: 165; easing.type: Easing.OutCubic } }
  visible: hasMedia
  implicitWidth: hasMedia ? (vertical ? barSize : coverSize + 38 + captionWidth) : 0
  implicitHeight: hasMedia ? (vertical ? barSize + 17 : barSize) : 0

  PwObjectTracker { objects: root.defaultSink ? [root.defaultSink] : [] }

  IpcHandler {
    target: "joseluis.media"

    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.togglePanel() }
  }

  Process {
    id: cavaProc
    command: ["cava", "-p", root.cavaConfigPath]
    stdout: SplitParser {
      onRead: function(line) { root.ingestLevels(line) }
    }
    onExited: function(exitCode, exitStatus) {
      if (root.showLevels && exitCode !== 0) {
        root.cavaFailures++
        if (root.cavaFailures >= 4) root.cavaOk = false
      }
    }
  }

  Timer {
    interval: 350
    repeat: true
    running: root.showLevels && root.cavaOk && !cavaProc.running
    onTriggered: cavaProc.running = true
  }

  Timer {
    id: positionTicker
    interval: 250
    repeat: true
    running: root.popupOpen && root.activePlayer !== null && root.playing && !root.userSeeking
    onTriggered: if (root.activePlayer) root.positionValue = root.activePlayer.position
  }

  Connections {
    target: root.activePlayer
    function onPositionChanged() {
      if (root.popupOpen && root.activePlayer && !root.userSeeking) root.positionValue = root.activePlayer.position
    }
    function onLengthChanged() {
      if (root.activePlayer) root.positionValue = root.activePlayer.position
    }
    function onTrackChanged() {
      root.positionValue = 0
    }
  }

  Item {
    anchors.fill: parent
    Rectangle {
      id: cover
      x: root.vertical ? (parent.width - width) / 2 : 6
      y: root.vertical ? 4 : (parent.height - height) / 2
      width: root.coverSize
      height: width
      radius: width * 0.34
      color: "transparent"
      ClippingRectangle {
        anchors.fill: parent
        radius: cover.radius
        color: "transparent"
        visible: art.status === Image.Ready
        Image {
          id: art
          anchors.fill: parent
          sourceSize: Qt.size(48, 48)
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          source: root.artUrl
          layer.enabled: visible && status === Image.Ready && GraphicsInfo.api !== GraphicsInfo.Software
          layer.effect: MultiEffect { saturation: -1 }
        }
      }
      Text {
        anchors.centerIn: parent
        visible: art.status !== Image.Ready
        textFormat: Text.PlainText
        text: "󰝚"
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: Math.max(8, root.coverSize - 4)
      }
    }

    Text {
      id: track
      x: cover.x + cover.width + 6
      anchors.verticalCenter: parent.verticalCenter
      visible: !root.vertical && width > 0
      width: root.captionWidth
      textFormat: Text.PlainText
      text: (root.title || root.artist || (root.playing ? "Now playing" : "Paused")).replace(/[\r\n]+/g, " ")
      color: root.ink
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.weight: Font.Medium
      elide: Text.ElideRight
      maximumLineCount: 1
    }

    Row {
      id: spectrum
      x: root.vertical ? (parent.width - width) / 2 : parent.width - width - 7
      y: root.vertical ? parent.height - height - 3 : (parent.height - height) / 2
      height: 14
      spacing: 1.5
      Repeater {
        model: root.visualizerBars
        Rectangle {
          required property int index
          anchors.verticalCenter: parent.verticalCenter
          width: 2
          radius: 1
          height: !root.playing ? (index === 1 || index === 3 ? 9 : 0)
            : (root.showLevels && root.levels.length ? 2 + root.levels[index] * 12 : [4,9,14,7,4][index])
          color: root.ink
        }
      }
    }
    Rectangle {
      visible: !root.vertical
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: 1
      height: 11
      color: Util.alpha(root.ink, 0.24)
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    hasVisualContent: true
    labelVisible: false
    tooltipText: root.hasMedia
      ? (root.title + (root.artist ? " — " + root.artist : "")) : ""

    onPressed: function(b) {
      if (!root.hasMedia) return
      if (b === Qt.RightButton) root.togglePlayPause()
      else if (b === Qt.MiddleButton) root.action("next")
      else root.togglePanel()
    }
    onWheelMoved: function(delta) {
      if (!root.hasMedia) return
      root.changeVolume(delta > 0 ? 0.05 : -0.05)
    }
  }

  Silver.Frame {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(430))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      anchors.fill: parent
      spacing: Style.space(12)

      RowLayout {
        width: parent.width
        spacing: Style.space(12)

        BorderSurface {
          Layout.preferredWidth: Style.space(96)
          Layout.preferredHeight: Style.space(96)
          radius: Style.spacing.labelGap
          color: Style.normalFillFor(Commons.Color.popups.text, "#f1f1f1")
          borderSpec: Border.controlSpec("normal", Commons.Color.popups.text, "#f1f1f1")

          Image {
            anchors.fill: parent
            anchors.margins: Style.space(2)
            sourceSize: Qt.size(192, 192)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            source: root.artUrl
            layer.enabled: visible && status === Image.Ready && GraphicsInfo.api !== GraphicsInfo.Software
            layer.effect: MultiEffect { saturation: -1 }
            visible: source !== ""
          }

          Text {
            anchors.centerIn: parent
            visible: root.artUrl === ""
            textFormat: Text.PlainText
            text: "󰝚"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.display
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          Layout.alignment: Qt.AlignVCenter
          spacing: Style.space(4)

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: root.title || "Nothing playing"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.title
            font.bold: true
            elide: Text.ElideRight
          }

          Text {
            Layout.fillWidth: true
            visible: root.artist !== ""
            textFormat: Text.PlainText
            text: root.artist
            color: Util.alpha(Commons.Color.popups.text, 0.8)
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            elide: Text.ElideRight
          }

          Text {
            Layout.fillWidth: true
            visible: root.album !== ""
            textFormat: Text.PlainText
            text: root.album
            color: Util.alpha(Commons.Color.popups.text, 0.62)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
          }
        }

        RowLayout {
          Layout.alignment: Qt.AlignVCenter
          spacing: Style.space(4)

          Silver.Choice {
            iconText: "󰒮"
            foreground: Commons.Color.popups.text
            horizontalPadding: Style.spacing.controlPaddingX
            verticalPadding: Style.spacing.controlPaddingY
            enabled: !!root.activePlayer && root.activePlayer.canGoPrevious
            opacity: enabled ? 1.0 : 0.4
            onClicked: root.action("previous")
          }

          Silver.Choice {
            iconText: root.playing ? "󰏤" : "󰐊"
            foreground: Commons.Color.popups.text
            horizontalPadding: Style.spacing.panelGap
            verticalPadding: Style.spacing.controlPaddingY
            iconSize: Style.font.iconLarge
            enabled: !!root.activePlayer
              && (root.activePlayer.canTogglePlaying || root.activePlayer.canPlay || root.activePlayer.canPause)
            opacity: enabled ? 1.0 : 0.4
            onClicked: root.togglePlayPause()
          }

          Silver.Choice {
            iconText: "󰒭"
            foreground: Commons.Color.popups.text
            horizontalPadding: Style.spacing.controlPaddingX
            verticalPadding: Style.spacing.controlPaddingY
            enabled: !!root.activePlayer && root.activePlayer.canGoNext
            opacity: enabled ? 1.0 : 0.4
            onClicked: root.action("next")
          }
        }
      }

      Item {
        width: parent.width
        height: Math.max(seekSlider.implicitHeight,
          Math.max(positionText.implicitHeight, durationText.implicitHeight))

        Text {
          id: positionText
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: root.formatTime(root.positionValue)
          color: Util.alpha(Commons.Color.popups.text, 0.74)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }

        Text {
          id: durationText
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: root.formatTime(root.trackLength)
          color: Util.alpha(Commons.Color.popups.text, 0.74)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }

        PanelSlider {
          id: seekSlider
          anchors.left: positionText.right
          anchors.right: durationText.left
          anchors.leftMargin: Style.space(8)
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          bar: root.bar
          minimum: 0
          maximum: root.trackLength > 0 ? root.trackLength : 1
          value: root.positionValue
          enabled: !!root.activePlayer && root.activePlayer.canSeek && root.trackLength > 0
          opacity: enabled ? 1.0 : 0.45
          onMoved: function(value) { root.userSeeking = true }
          onReleased: function(value) {
            root.userSeeking = false
            root.seekTo(value)
          }
        }
      }
    }
  }
}
