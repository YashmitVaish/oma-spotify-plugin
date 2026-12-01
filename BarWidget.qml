import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.Ui
import qs.Commons
import qs.Commons as Commons

// Spotify now-playing for the bar.
//  - Bar: Spotify glyph, prev / play-pause / next, scrolling "title · artist".
//  - Click the title (or glyph): expand a card with art, album, seekable
//    progress, shuffle / repeat, volume, and a button to focus Spotify.
//  - Scroll over the widget: previous / next track.
BarWidget {
  id: root
  moduleName: "yash.spotify"

  // ---- Player lookup ------------------------------------------------------
  readonly property var players: Mpris.players ? Mpris.players.values : []

  function isSpotify(p) {
    if (!p) return false
    var id = String(p.identity || "").toLowerCase()
    var de = String(p.desktopEntry || "").toLowerCase()
    var bus = String(p.dbusName || "").toLowerCase()
    return id.indexOf("spotify") !== -1 || de.indexOf("spotify") !== -1 || bus.indexOf("spotify") !== -1
  }

  readonly property var player: {
    var list = root.players
    for (var i = 0; i < list.length; i++) if (isSpotify(list[i])) return list[i]
    return null
  }

  readonly property bool hasTrack: !!player && !!(player.trackTitle || player.trackArtist)
  readonly property bool isPlaying: !!player && !!player.isPlaying
  readonly property string title: player ? String(player.trackTitle || "") : ""
  readonly property string artist: player ? String(player.trackArtist || "") : ""
  readonly property string album: player ? String(player.trackAlbum || "") : ""
  // Any MPRIS player can claim to be Spotify, and trackArtUrl is fed straight
  // to the image loader, so only load art from Spotify's own CDN. Anything
  // else (other hosts, LAN addresses, file://, http://) shows the placeholder.
  function safeArtUrl(u) {
    u = String(u || "")
    return /^https:\/\/i\.scdn\.co\/image\/[A-Za-z0-9]+$/.test(u) ? u : ""
  }
  readonly property string artUrl: player ? safeArtUrl(player.trackArtUrl) : ""
  readonly property real length: player && player.lengthSupported ? player.length : 0

  property bool popupOpen: false
  property real maxLabelWidth: 220
  function close() { popupOpen = false }

  onPlayerChanged: if (!player) popupOpen = false

  // MPRIS doesn't push position updates; poll while something can see it.
  Timer {
    interval: 1000
    repeat: true
    running: !!root.player && root.isPlaying && (root.popupOpen || root.visible)
    onTriggered: if (root.player) root.player.positionChanged()
  }

  function fmtTime(sec) {
    if (!isFinite(sec) || sec < 0) sec = 0
    sec = Math.floor(sec)
    var m = Math.floor(sec / 60)
    var s = sec % 60
    if (m >= 60) {
      var h = Math.floor(m / 60)
      m = m % 60
      return h + ":" + (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
    }
    return m + ":" + (s < 10 ? "0" : "") + s
  }

  function togglePlay() {
    if (!player) return
    if (player.canTogglePlaying) player.togglePlaying()
    else if (player.isPlaying && player.canPause) player.pause()
    else if (player.canPlay) player.play()
  }
  function next() { if (player && player.canGoNext) player.next() }
  function previous() { if (player && player.canGoPrevious) player.previous() }

  function focusSpotify() {
    // Match the Spotify window by class only; title matching would also hit
    // any terminal or browser tab with "Spotify" in its title.
    // If the window was hidden on close (hypr/spotify.lua), bring it back to
    // the current workspace first.
    Quickshell.execDetached(["sh", "-c",
      "c=$(hyprctl clients -j | jq -r '[.[] | select(.class | test(\"^spotify$\"; \"i\"))][0] // empty | \"\\(.address) \\(.workspace.name)\"'); " +
      "addr=${c%% *}; ws=${c#* }; " +
      "if [ -n \"$addr\" ]; then " +
        "case \"$ws\" in special:spotify*) " +
          "cur=$(hyprctl activeworkspace -j | jq -r '.id'); " +
          "hyprctl dispatch \"hl.dsp.window.move({ workspace = \\\"$cur\\\", follow = true, window = \\\"address:$addr\\\" })\" >/dev/null 2>&1 || hyprctl dispatch movetoworkspace \"$cur,address:$addr\";; " +
        "esac; " +
        "hyprctl dispatch \"hl.dsp.focus({ window = \\\"address:$addr\\\" })\" >/dev/null 2>&1 || hyprctl dispatch focuswindow \"address:$addr\"; " +
      "else exec setsid uwsm-app -- spotify; fi"])
    popupOpen = false
  }

  // ---- Bar content --------------------------------------------------------
  // Always shown; with nothing playing it is just the icon and dimmed controls.
  implicitWidth: row.implicitWidth + Style.space(14)
  implicitHeight: barSize

  // Scroll anywhere on the widget to skip tracks.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    onWheel: function(wheel) {
      if (wheel.angleDelta.y > 0) root.previous()
      else if (wheel.angleDelta.y < 0) root.next()
    }
  }

  component BarGlyph: Text {
    id: g
    property bool hot: ma.containsMouse
    property bool active: true
    signal activated()
    textFormat: Text.PlainText
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    color: root.bar.barForeground
    opacity: !active ? 0.35 : (hot ? 1.0 : 0.75)
    font.family: root.bar.fontFamily
    font.pixelSize: Style.font.body
    Behavior on opacity { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    MouseArea {
      id: ma
      anchors.fill: parent
      anchors.margins: -Style.space(3)
      hoverEnabled: true
      cursorShape: g.active ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: if (g.active) g.activated()
    }
  }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Style.space(6)
    LayoutMirroring.enabled: false
    LayoutMirroring.childrenInherit: true

    BarGlyph {
      text: "󰓇"
      color: "#1DB954"
      opacity: 1
      onActivated: { if (root.player) root.popupOpen = !root.popupOpen; else root.focusSpotify() }
    }

    BarGlyph {
      text: "󰒮"
      active: root.hasTrack && root.player.canGoPrevious
      onActivated: root.previous()
    }

    BarGlyph {
      text: root.isPlaying ? "󰏤" : "󰐊"
      opacity: !active ? 0.35 : (hot ? 1.0 : 0.9)
      active: !!root.player
      onActivated: root.togglePlay()
    }

    BarGlyph {
      text: "󰒭"
      active: root.hasTrack && root.player.canGoNext
      onActivated: root.next()
    }

    Item {
      id: scrollClip
      width: Math.min(root.maxLabelWidth, labelText.implicitWidth)
      height: labelText.implicitHeight
      clip: true
      anchors.verticalCenter: parent.verticalCenter
      visible: !root.bar.vertical && root.hasTrack && root.title !== ""

      Text {
        id: labelText
        textFormat: Text.PlainText
        text: root.title + (root.artist ? "  ·  " + root.artist : "")
        color: root.bar.barForeground
        font.family: root.bar.fontFamily
        font.pixelSize: Style.font.body
        anchors.verticalCenter: parent.verticalCenter

        property bool needsScroll: implicitWidth > scrollClip.width

        NumberAnimation on x {
          running: labelText.needsScroll && root.isPlaying && root.visible && !root.bar.barHidden
                   && !root.popupOpen && !root.bar.vertical && !Style.reduceMotion
          onRunningChanged: if (!running) labelText.x = 0
          loops: Animation.Infinite
          duration: Style.duration(Math.max(6000, labelText.implicitWidth * 25))
          from: scrollClip.width
          to: -labelText.implicitWidth
          easing.type: Easing.Linear
        }
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: function(mouse) {
          if (mouse.button === Qt.MiddleButton) root.togglePlay()
          else root.popupOpen = !root.popupOpen
        }
      }
    }
  }

  // Idle (nothing playing): the whole widget is one button that opens Spotify.
  MouseArea {
    anchors.fill: parent
    visible: !root.hasTrack
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.focusSpotify()
    onEntered: if (root.bar) root.bar.showTooltip(root, "Open Spotify")
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  // ---- Expanded card ------------------------------------------------------
  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(340))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      anchors.fill: parent
      spacing: Style.space(12)

      // Album art
      BorderSurface {
        id: art
        width: parent.width
        height: width
        radius: Style.spacing.labelGap
        color: Style.normalFillFor(root.bar.foreground, Commons.Color.accent)
        borderSpec: Border.controlSpec("normal", root.bar.foreground, Commons.Color.accent)

        SizedImage {
          anchors.fill: parent
          anchors.margins: Style.space(2)
          crop: true
          url: root.popupOpen ? root.artUrl : ""
          visible: url != ""
        }

        Text {
          anchors.centerIn: parent
          visible: root.artUrl === ""
          textFormat: Text.PlainText
          text: "󰓇"
          color: "#1DB954"
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.displayLarge * 2
        }
      }

      // Track info
      Column {
        width: parent.width
        spacing: Style.space(3)

        Text {
          textFormat: Text.PlainText
          text: root.title || "Nothing playing"
          color: root.bar.foreground
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.subtitle
          font.bold: true
          elide: Text.ElideRight
          width: parent.width
        }
        Text {
          textFormat: Text.PlainText
          text: root.artist
          visible: text !== ""
          color: Qt.darker(root.bar.foreground, 1.25)
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.body
          elide: Text.ElideRight
          width: parent.width
        }
        Text {
          textFormat: Text.PlainText
          text: root.album
          visible: text !== ""
          color: Qt.darker(root.bar.foreground, 1.6)
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.bodySmall
          elide: Text.ElideRight
          width: parent.width
        }
      }

      // Progress / seek
      Column {
        width: parent.width
        spacing: Style.space(2)
        visible: root.length > 0

        PanelSlider {
          id: seek
          bar: root.bar
          width: parent.width
          minimum: 0
          maximum: Math.max(1, root.length)
          step: 1
          value: root.player && root.player.positionSupported ? root.player.position : 0
          enabled: !!root.player && root.player.canSeek
          onReleased: function(v) { if (root.player && root.player.canSeek) root.player.position = v }
        }

        Item {
          width: parent.width
          height: posText.implicitHeight
          Text {
            id: posText
            anchors.left: parent.left
            textFormat: Text.PlainText
            text: root.fmtTime(seek.dragging ? seek.liveValue : seek.value)
            color: Qt.darker(root.bar.foreground, 1.5)
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.caption
          }
          Text {
            anchors.right: parent.right
            textFormat: Text.PlainText
            text: root.fmtTime(root.length)
            color: Qt.darker(root.bar.foreground, 1.5)
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
      }

      // Transport controls
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(6)
        LayoutMirroring.enabled: false
        LayoutMirroring.childrenInherit: true

        Button {
          iconText: "󰒝"
          tooltipText: "Shuffle"
          foreground: root.bar.foreground
          selected: !!root.player && root.player.shuffle
          visible: !!root.player && root.player.shuffleSupported
          enabled: !!root.player && root.player.canControl
          onClicked: root.player.shuffle = !root.player.shuffle
        }
        Button {
          iconText: "󰒮"
          foreground: root.bar.foreground
          enabled: !!root.player && root.player.canGoPrevious
          opacity: enabled ? 1.0 : 0.4
          onClicked: root.previous()
        }
        Button {
          iconText: root.isPlaying ? "󰏤" : "󰐊"
          foreground: root.bar.foreground
          horizontalPadding: Style.spacing.panelGap
          iconSize: Style.font.iconLarge
          onClicked: root.togglePlay()
        }
        Button {
          iconText: "󰒭"
          foreground: root.bar.foreground
          enabled: !!root.player && root.player.canGoNext
          opacity: enabled ? 1.0 : 0.4
          onClicked: root.next()
        }
        Button {
          readonly property int ls: root.player ? root.player.loopState : MprisLoopState.None
          iconText: ls === MprisLoopState.Track ? "󰑘" : "󰑖"
          tooltipText: ls === MprisLoopState.Track ? "Repeat one" : (ls === MprisLoopState.Playlist ? "Repeat all" : "Repeat off")
          foreground: root.bar.foreground
          selected: ls !== MprisLoopState.None
          visible: !!root.player && root.player.loopSupported
          enabled: !!root.player && root.player.canControl
          onClicked: {
            root.player.loopState = ls === MprisLoopState.None ? MprisLoopState.Playlist
                                  : ls === MprisLoopState.Playlist ? MprisLoopState.Track
                                  : MprisLoopState.None
          }
        }
      }

      // Volume (Spotify only exposes this on some versions)
      Row {
        width: parent.width
        spacing: Style.space(8)
        visible: !!root.player && root.player.volumeSupported && root.player.canControl

        Text {
          id: volIcon
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: "󰕾"
          color: root.bar.foreground
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.body
        }
        PanelSlider {
          bar: root.bar
          width: parent.width - volIcon.width - parent.spacing
          minimum: 0
          maximum: 1
          step: 0.05
          value: root.player ? root.player.volume : 0
          onMoved: function(v) { if (root.player) root.player.volume = v }
        }
      }

      PanelSeparator { foreground: root.bar.foreground }

      Button {
        width: parent.width
        text: "Open Spotify"
        iconText: "󰓇"
        foreground: root.bar.foreground
        onClicked: root.focusSpotify()
      }

      // Closing the window only hides Spotify (hypr/spotify.lua), so offer a real quit.
      Button {
        width: parent.width
        visible: root.player ? root.player.canQuit : false
        text: "Quit Spotify"
        iconText: "󰗼"
        foreground: root.bar.foreground
        onClicked: { if (root.player) root.player.quit(); root.popupOpen = false }
      }
    }
  }
}
