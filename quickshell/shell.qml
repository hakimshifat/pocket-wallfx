// Adapted from Pocket Dots WallpaperFx.qml, GPL-3.0. See LICENSE.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: root

    readonly property string connector: Quickshell.env("WALLFX_OUTPUT")
    readonly property string newPath: Quickshell.env("WALLFX_NEW")
    readonly property bool outline: Quickshell.env("WALLFX_KIND") === "perfil"
    readonly property bool nativeHandoff: Quickshell.env("WALLFX_NATIVE") === "1"
    readonly property int nativeDuration: Number(Quickshell.env("WALLFX_DURATION")) || 1500
    readonly property int handoffFade: nativeHandoff ? Math.min(130, Math.round(nativeDuration * 0.2)) : 130
    readonly property bool preview: Quickshell.env("WALLFX_PREVIEW") === "1"
    readonly property real seed: Math.random() * 100
    property real progress: 0
    property real alpha: 0
    property bool settled: false

    function fileUrl(path) {
        return "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F")
    }

    function begin() {
        if (!startup.running)
            return
        startup.stop()
        animation.start()
        fadeIn.start()
    }

    function finishWhenReady() {
        if (!animation.running && settled)
            fadeOut.start()
    }

    Timer { id: startup; interval: 2500; running: true; onTriggered: Qt.exit(1) }
    Timer {
        id: settle
        interval: Math.max(70, Number(Quickshell.env("WALLFX_SETTLE")) + 70)
        onTriggered: {
            root.settled = true
            root.finishWhenReady()
        }
    }

    NumberAnimation {
        id: animation
        target: root; property: "progress"; from: 0; to: 1
        duration: root.nativeHandoff ? root.nativeDuration : root.outline ? 2000 : 1800
        onFinished: root.finishWhenReady()
    }
    NumberAnimation {
        id: fadeIn
        target: root; property: "alpha"; from: 0; to: 1
        duration: root.handoffFade; easing.type: Easing.OutQuad
        onFinished: {
            if (root.nativeHandoff) {
                // Noctalia promotes its prepared wallpaper once this opaque layer covers it.
                console.info("WALLFX_HANDOFF")
                settle.start()
            } else if (root.preview) {
                root.settled = true
            } else {
                swap.running = true
            }
        }
    }
    NumberAnimation {
        id: fadeOut
        target: root; property: "alpha"; from: 1; to: 0
        duration: root.handoffFade; easing.type: Easing.OutQuad
        onFinished: Qt.quit()
    }

    Process {
        id: swap
        command: ["noctalia", "msg", "wallpaper-set", root.connector, root.newPath]
        onExited: code => {
            if (code === 0)
                settle.start()
            else
                Qt.exit(1)
        }
    }

    Variants {
        model: Quickshell.screens.filter(screen => screen.name === root.connector)
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "quickshell:wallfx"

            readonly property bool ready: width > 0 && height > 0
                && oldImage.status === Image.Ready && newImage.status === Image.Ready
                && fieldImage.status === Image.Ready && lineImage.status === Image.Ready
            onReadyChanged: if (ready) root.begin()

            Image {
                id: oldImage
                visible: false; asynchronous: true
                source: root.fileUrl(Quickshell.env("WALLFX_OLD"))
                sourceSize: Qt.size(win.width, win.height)
                fillMode: Image.PreserveAspectCrop
            }
            Image {
                id: newImage
                visible: false; asynchronous: true
                source: root.fileUrl(root.newPath)
                sourceSize: Qt.size(win.width, win.height)
                fillMode: Image.PreserveAspectCrop
            }
            Image {
                id: fieldImage
                visible: false; asynchronous: true; smooth: root.outline
                source: root.fileUrl(Quickshell.env("WALLFX_FIELD"))
            }
            Image {
                id: lineImage
                visible: false; asynchronous: true
                source: root.fileUrl(Quickshell.env("WALLFX_LINE"))
            }

            function crop(image) {
                const iw = Math.max(image.implicitWidth, 1)
                const ih = Math.max(image.implicitHeight, 1)
                const scale = Math.max(width / iw, height / ih)
                const w = width / (iw * scale)
                const h = height / (ih * scale)
                return Qt.vector4d((1 - w) / 2, (1 - h) / 2, w, h)
            }

            ShaderEffect {
                anchors.fill: parent
                visible: win.ready
                opacity: root.alpha
                property var oldTex: oldImage
                property var newTex: newImage
                property var fieldTex: fieldImage
                property var lineTex: lineImage
                property real t: root.progress
                property real mode: root.outline ? 1 : 0
                property real sw: win.width
                property real sh: win.height
                property real fw: Math.max(fieldImage.implicitWidth, 1)
                property real fh: Math.max(fieldImage.implicitHeight, 1)
                property real lw: Math.max(lineImage.implicitWidth, 1)
                property real lh: Math.max(lineImage.implicitHeight, 1)
                property real glow: 0.9
                property real lineW: 1.5
                property real sdRange: 16
                property real seed: root.seed
                property vector4d cropOld: win.crop(oldImage)
                property vector4d cropNew: win.crop(newImage)
                property color ember: "#ffae60"
                property color ink: "#fff8ec"
                fragmentShader: Qt.resolvedUrl("shaders/wallfx.v15.frag.qsb")
            }
        }
    }
}
