import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts

Item {
    id: root
    width: 1440
    height: 900

    readonly property color bg: "@BG@"
    readonly property color surface: "@SURFACE@"
    readonly property color overlay: "@OVERLAY@"
    readonly property color borderColor: "@BORDER@"
    readonly property color dim: "@MUTED@"
    readonly property color muted: "@SUBTEXT@"
    readonly property color ink: "@TEXT@"
    readonly property color bright: "@BRIGHT@"
    readonly property color accent: "@ACCENT@"
    readonly property color accentHover: "@ACCENT_HOVER@"
    readonly property color danger: "@RED@"

    readonly property string uiFont: interFont.name
    readonly property real s: Math.max(1.0, Math.min(width / 1600, height / 1000))
    readonly property color glassBg: Qt.rgba(bg.r, bg.g, bg.b, 0.78)
    readonly property color cardBg: Qt.rgba(surface.r, surface.g, surface.b, 0.82)
    readonly property color hairline: Qt.rgba(ink.r, ink.g, ink.b, 0.12)

    property date now: new Date()
    property bool busy: false
    property string errorMessage: ""

    FontLoader { id: interFont; source: "InterVariable.ttf" }

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    function signIn() {
        if (busy || username.text.trim() === "" || sessions.currentIndex < 0)
            return;
        errorMessage = "";
        busy = true;
        sddm.login(username.text.trim(), password.text, sessions.currentIndex);
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            root.errorMessage = "Incorrect password";
            password.clear();
            password.forceActiveFocus();
            shakeAnim.restart();
        }
    }

    Component.onCompleted: password.forceActiveFocus()

    // Full-bleed matte OLED ambient wallpaper with subtle frosted diffusion
    Image {
        id: bgImage
        anchors.fill: parent
        source: Qt.resolvedUrl(config.Background || "background.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        mipmap: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: bgImage
        blurEnabled: true
        blurMax: 32
        blur: 0.25
    }

    Rectangle {
        anchors.fill: parent
        color: root.alpha(root.bg, 0.22)
    }

    component IslandButton: Button {
        id: iBtn
        property bool destructive: false
        implicitHeight: Math.round(26 * root.s)
        leftPadding: Math.round(10 * root.s)
        rightPadding: Math.round(10 * root.s)
        hoverEnabled: true
        contentItem: Text {
            text: iBtn.text
            color: !iBtn.enabled
                ? root.dim
                : iBtn.hovered
                    ? (iBtn.destructive ? root.danger : root.bright)
                    : root.muted
            font.family: root.uiFont
            font.pixelSize: Math.round(11 * root.s)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            Behavior on color { ColorAnimation { duration: 120 } }
        }
        background: Rectangle {
            radius: Math.round(13 * root.s)
            color: iBtn.hovered
                ? root.alpha(iBtn.destructive ? root.danger : root.ink, 0.10)
                : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
        }
    }

    Item {
        id: canvas
        anchors.fill: parent
        opacity: 0

        Component.onCompleted: introAnim.start()

        ParallelAnimation {
            id: introAnim
            NumberAnimation { target: canvas; property: "opacity"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }
            NumberAnimation { target: cardSlide; property: "y"; from: 10; to: 0; duration: 460; easing.type: Easing.OutCubic }
        }

        // Top Center Dynamic Island — matches Obsidian's Quickshell bar 1:1
        Rectangle {
            id: topIsland
            anchors {
                top: parent.top
                topMargin: Math.round(10 * root.s)
                horizontalCenter: parent.horizontalCenter
            }
            height: Math.round(36 * root.s)
            width: islandRow.implicitWidth + Math.round(26 * root.s)
            radius: height / 2
            color: root.glassBg
            border.width: 1
            border.color: root.hairline

            RowLayout {
                id: islandRow
                anchors.centerIn: parent
                spacing: Math.round(10 * root.s)

                // Accent dot (matches Quickshell ThemePicker indicator)
                Rectangle {
                    Layout.preferredWidth: Math.round(9 * root.s)
                    Layout.preferredHeight: Math.round(9 * root.s)
                    radius: width / 2
                    color: root.accent
                    border.width: 1
                    border.color: root.alpha(root.ink, 0.25)
                }

                // Live date & clock
                Text {
                    color: root.ink
                    font.family: root.uiFont
                    font.variableAxes: ({ "wght": 500 })
                    font.pixelSize: Math.round(12 * root.s)
                    text: Qt.formatDateTime(root.now, "ddd MMM d · h:mm")
                }

                Rectangle {
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: Math.round(14 * root.s)
                    color: root.hairline
                }

                // Inline minimal session selector
                ComboBox {
                    id: sessions
                    objectName: "sessions"
                    implicitHeight: Math.round(26 * root.s)
                    implicitWidth: Math.min(Math.round(150 * root.s), Math.max(Math.round(96 * root.s), sessionMeasure.implicitWidth + Math.round(28 * root.s)))
                    model: sessionModel
                    textRole: "name"
                    currentIndex: sessionModel.lastIndex
                    enabled: !root.busy
                    leftPadding: Math.round(10 * root.s)
                    rightPadding: Math.round(22 * root.s)
                    hoverEnabled: true

                    Text {
                        id: sessionMeasure
                        visible: false
                        text: sessions.displayText
                        font.family: root.uiFont
                        font.pixelSize: Math.round(11 * root.s)
                    }
                    contentItem: Text {
                        text: sessions.displayText
                        color: sessions.hovered ? root.bright : root.muted
                        font.family: root.uiFont
                        font.pixelSize: Math.round(11 * root.s)
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                    }
                    indicator: Text {
                        x: sessions.width - width - Math.round(8 * root.s)
                        anchors.verticalCenter: parent.verticalCenter
                        text: "▾"
                        color: root.muted
                        font.pixelSize: Math.round(10 * root.s)
                    }
                    background: Rectangle {
                        radius: Math.round(13 * root.s)
                        color: sessions.hovered || sessions.popup.visible
                            ? root.alpha(root.ink, 0.08)
                            : "transparent"
                    }
                    delegate: ItemDelegate {
                        width: sessions.popup.width - 8
                        implicitHeight: Math.round(32 * root.s)
                        text: model.name
                        highlighted: sessions.highlightedIndex === index
                        leftPadding: Math.round(12 * root.s)
                        rightPadding: Math.round(12 * root.s)
                        contentItem: Text {
                            text: parent.text
                            color: parent.highlighted ? root.bright : root.ink
                            font.family: root.uiFont
                            font.pixelSize: Math.round(12 * root.s)
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }
                        background: Rectangle {
                            radius: Math.round(8 * root.s)
                            color: parent.highlighted ? root.alpha(root.ink, 0.10) : "transparent"
                        }
                    }
                    popup: Popup {
                        y: sessions.height + Math.round(8 * root.s)
                        width: Math.max(sessions.width, Math.round(200 * root.s))
                        padding: 4
                        implicitHeight: Math.min(contentItem.implicitHeight + 8, Math.round(200 * root.s))
                        contentItem: ListView {
                            clip: true
                            implicitHeight: contentHeight
                            spacing: 2
                            model: sessions.popup.visible ? sessions.delegateModel : null
                            currentIndex: sessions.highlightedIndex
                        }
                        background: Rectangle {
                            radius: Math.round(14 * root.s)
                            color: root.cardBg
                            border.width: 1
                            border.color: root.hairline
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: Math.round(14 * root.s)
                    color: root.hairline
                }

                IslandButton {
                    text: "Sleep"
                    enabled: sddm.canSuspend && !root.busy
                    onClicked: sddm.suspend()
                }
                IslandButton {
                    text: "Restart"
                    enabled: sddm.canReboot && !root.busy
                    onClicked: { powerDialog.action = "restart"; powerDialog.open(); }
                }
                IslandButton {
                    text: "Power"
                    destructive: true
                    enabled: sddm.canPowerOff && !root.busy
                    onClicked: { powerDialog.action = "shut down"; powerDialog.open(); }
                }
            }
        }

        // Centered Frosted Obsidian Card — matches Walker & Quickshell popups
        Rectangle {
            id: loginCard
            anchors.centerIn: parent
            width: Math.round(344 * root.s)
            height: cardCol.implicitHeight + Math.round(44 * root.s)
            radius: Math.round(16 * root.s)
            color: root.cardBg
            border.width: 1
            border.color: root.hairline
            transform: Translate { id: cardSlide; y: 10 }

            ColumnLayout {
                id: cardCol
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: Math.round(22 * root.s)
                }
                spacing: Math.round(14 * root.s)

                // Minimal header: large quiet time + user field
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(2 * root.s)

                    Text {
                        text: Qt.formatTime(root.now, "HH:mm")
                        color: root.bright
                        font.family: root.uiFont
                        font.variableAxes: ({ "wght": 300 })
                        font.pixelSize: Math.round(40 * root.s)
                        font.letterSpacing: -1.5
                    }

                    TextField {
                        id: username
                        objectName: "username"
                        Layout.fillWidth: true
                        implicitHeight: Math.round(26 * root.s)
                        text: userModel.lastUser || "malikk"
                        enabled: !root.busy
                        color: root.muted
                        placeholderText: "username"
                        placeholderTextColor: root.dim
                        font.family: root.uiFont
                        font.variableAxes: ({ "wght": 500 })
                        font.pixelSize: Math.round(13 * root.s)
                        leftPadding: 0
                        rightPadding: 0
                        selectByMouse: true
                        selectionColor: root.accent
                        selectedTextColor: root.bg
                        onAccepted: password.forceActiveFocus()
                        background: Rectangle {
                            radius: Math.round(6 * root.s)
                            color: username.activeFocus ? root.alpha(root.ink, 0.06) : "transparent"
                        }
                    }
                }

                // Rounded frosted password input (matches Walker input)
                Item {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(44 * root.s)

                    transform: Translate { id: shakeTranslate; x: 0 }
                    SequentialAnimation {
                        id: shakeAnim
                        NumberAnimation { target: shakeTranslate; property: "x"; to: -7; duration: 48; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: shakeTranslate; property: "x"; to: 7; duration: 56; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: shakeTranslate; property: "x"; to: -4; duration: 48; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: shakeTranslate; property: "x"; to: 4; duration: 48; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: shakeTranslate; property: "x"; to: 0; duration: 44; easing.type: Easing.OutQuad }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.round(10 * root.s)
                        color: root.alpha(root.bg, 0.72)
                        border.width: 1
                        border.color: root.errorMessage !== ""
                            ? root.danger
                            : password.activeFocus
                                ? root.alpha(root.accent, 0.72)
                                : root.hairline
                        Behavior on border.color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            anchors {
                                fill: parent
                                leftMargin: Math.round(14 * root.s)
                                rightMargin: Math.round(5 * root.s)
                            }
                            spacing: Math.round(6 * root.s)

                            TextField {
                                id: password
                                objectName: "password"
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                placeholderText: "Password"
                                placeholderTextColor: root.dim
                                color: root.bright
                                font.family: root.uiFont
                                font.pixelSize: Math.round(13 * root.s)
                                echoMode: TextInput.Password
                                passwordMaskDelay: 0
                                selectByMouse: true
                                selectionColor: root.accent
                                selectedTextColor: root.bg
                                enabled: !root.busy
                                onAccepted: root.signIn()
                                onTextChanged: {
                                    if (text.length > 0 && root.errorMessage !== "")
                                        root.errorMessage = "";
                                }
                                Keys.onEscapePressed: clear()
                                background: Item {}
                            }

                            Rectangle {
                                visible: keyboard.capsLock
                                implicitWidth: Math.round(38 * root.s)
                                implicitHeight: Math.round(20 * root.s)
                                radius: Math.round(6 * root.s)
                                color: root.alpha(root.accent, 0.18)
                                Text {
                                    anchors.centerIn: parent
                                    text: "CAPS"
                                    color: root.accent
                                    font.family: root.uiFont
                                    font.variableAxes: ({ "wght": 600 })
                                    font.pixelSize: Math.round(9 * root.s)
                                }
                            }

                            Button {
                                id: login
                                objectName: "login"
                                Layout.preferredWidth: Math.round(34 * root.s)
                                Layout.preferredHeight: Math.round(34 * root.s)
                                enabled: !root.busy && username.text.trim() !== "" && sessions.currentIndex >= 0
                                hoverEnabled: true
                                text: root.busy ? "…" : "→"
                                contentItem: Text {
                                    text: login.text
                                    color: root.bg
                                    font.family: root.uiFont
                                    font.variableAxes: ({ "wght": 600 })
                                    font.pixelSize: Math.round(14 * root.s)
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                background: Rectangle {
                                    radius: Math.round(8 * root.s)
                                    color: !login.enabled
                                        ? root.dim
                                        : login.hovered
                                            ? root.accentHover
                                            : root.accent
                                    Behavior on color { ColorAnimation { duration: 130 } }
                                }
                                onClicked: root.signIn()
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.errorMessage !== ""
                    text: root.errorMessage
                    color: root.danger
                    font.family: root.uiFont
                    font.pixelSize: Math.round(11 * root.s)
                }
            }
        }
    }

    // Matching frosted confirmation modal
    Dialog {
        id: powerDialog
        objectName: "powerDialog"
        property string action: "restart"
        anchors.centerIn: parent
        width: Math.min(Math.round(320 * root.s), root.width - 40)
        modal: true
        padding: Math.round(22 * root.s)
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        Overlay.modal: Rectangle { color: root.alpha(root.bg, 0.68) }
        background: Rectangle {
            radius: Math.round(16 * root.s)
            color: root.cardBg
            border.width: 1
            border.color: root.hairline
        }
        contentItem: ColumnLayout {
            spacing: Math.round(18 * root.s)
            Text {
                text: "Ready to " + powerDialog.action + "?"
                color: root.bright
                font.family: root.uiFont
                font.variableAxes: ({ "wght": 500 })
                font.pixelSize: Math.round(15 * root.s)
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.s)
                Item { Layout.fillWidth: true }
                IslandButton { text: "Cancel"; onClicked: powerDialog.close() }
                Button {
                    id: confirmBtn
                    implicitHeight: Math.round(32 * root.s)
                    leftPadding: Math.round(14 * root.s)
                    rightPadding: Math.round(14 * root.s)
                    hoverEnabled: true
                    text: powerDialog.action === "restart" ? "Restart" : "Shut down"
                    contentItem: Text {
                        text: confirmBtn.text
                        color: root.bg
                        font.family: root.uiFont
                        font.variableAxes: ({ "wght": 600 })
                        font.pixelSize: Math.round(12 * root.s)
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: Math.round(10 * root.s)
                        color: powerDialog.action === "restart" ? root.accent : root.danger
                    }
                    onClicked: {
                        powerDialog.close();
                        if (powerDialog.action === "restart") sddm.reboot();
                        else sddm.powerOff();
                    }
                }
            }
        }
    }
}
