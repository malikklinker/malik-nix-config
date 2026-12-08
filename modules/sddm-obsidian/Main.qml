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

    // Full-bleed OLED abstract glass backdrop with subtle frosted blur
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
        blur: 0.35
    }

    // Subtle dark scrim for effortless typography contrast
    Rectangle {
        anchors.fill: parent
        color: root.alpha(root.bg, 0.30)
    }

    component PillAction: Button {
        id: pillBtn
        property bool destructive: false
        implicitHeight: 34
        leftPadding: 14
        rightPadding: 14
        hoverEnabled: true
        contentItem: Text {
            text: pillBtn.text
            color: !pillBtn.enabled
                ? root.dim
                : pillBtn.hovered
                    ? (pillBtn.destructive ? root.danger : root.bright)
                    : root.muted
            font.family: root.uiFont
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            Behavior on color { ColorAnimation { duration: 140 } }
        }
        background: Rectangle {
            radius: 17
            color: pillBtn.down
                ? root.alpha(pillBtn.destructive ? root.danger : root.ink, 0.16)
                : pillBtn.hovered
                    ? root.alpha(pillBtn.destructive ? root.danger : root.ink, 0.08)
                    : "transparent"
            Behavior on color { ColorAnimation { duration: 140 } }
        }
    }

    Item {
        id: canvas
        anchors.fill: parent
        opacity: 0

        Component.onCompleted: introAnim.start()

        ParallelAnimation {
            id: introAnim
            NumberAnimation { target: canvas; property: "opacity"; from: 0; to: 1; duration: 480; easing.type: Easing.OutCubic }
            NumberAnimation { target: centerSlide; property: "y"; from: 12; to: 0; duration: 520; easing.type: Easing.OutCubic }
        }

        // Centered minimal clock + sleek translucent pill login
        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -24 * root.s
            transform: Translate { id: centerSlide; y: 12 }
            spacing: 0

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(root.now, "HH:mm")
                color: root.bright
                font.family: root.uiFont
                font.pixelSize: Math.round(120 * root.s)
                font.variableAxes: ({ "wght": 200 })
                font.letterSpacing: -4
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root.now, "dddd, MMMM d")
                color: root.alpha(root.ink, 0.68)
                font.family: root.uiFont
                font.pixelSize: Math.round(16 * root.s)
                font.variableAxes: ({ "wght": 350 })
            }

            Item { width: 1; height: Math.round(40 * root.s) }

            // Subtle username label (click to switch user if needed)
            TextField {
                id: username
                objectName: "username"
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.round(240 * root.s)
                implicitHeight: Math.round(30 * root.s)
                text: userModel.lastUser || "malikk"
                enabled: !root.busy
                horizontalAlignment: Text.AlignHCenter
                color: root.alpha(root.ink, 0.85)
                placeholderText: "username"
                placeholderTextColor: root.dim
                font.family: root.uiFont
                font.variableAxes: ({ "wght": 500 })
                font.pixelSize: Math.round(14 * root.s)
                selectByMouse: true
                selectionColor: root.accent
                selectedTextColor: root.bg
                onAccepted: password.forceActiveFocus()
                background: Rectangle {
                    radius: 14
                    color: username.activeFocus ? root.alpha(root.surface, 0.65) : "transparent"
                    border.width: username.activeFocus ? 1 : 0
                    border.color: root.alpha(root.accent, 0.5)
                }
            }

            Item { width: 1; height: 14 }

            // Translucent rounded pill password field
            Item {
                id: passwordWrap
                anchors.horizontalCenter: parent.horizontalCenter
                width: 296
                height: 48

                transform: Translate { id: shakeTranslate; x: 0 }
                SequentialAnimation {
                    id: shakeAnim
                    NumberAnimation { target: shakeTranslate; property: "x"; to: -8; duration: 50; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: shakeTranslate; property: "x"; to: 8; duration: 60; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: shakeTranslate; property: "x"; to: -5; duration: 50; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: shakeTranslate; property: "x"; to: 5; duration: 50; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: shakeTranslate; property: "x"; to: 0; duration: 45; easing.type: Easing.OutQuad }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 24
                    color: root.alpha(root.surface, 0.72)
                    border.width: 1
                    border.color: root.errorMessage !== ""
                        ? root.danger
                        : password.activeFocus
                            ? root.alpha(root.accent, 0.75)
                            : root.alpha(root.ink, 0.14)
                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 18
                            rightMargin: 6
                        }
                        spacing: 6

                        TextField {
                            id: password
                            objectName: "password"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            placeholderText: "Password"
                            placeholderTextColor: root.alpha(root.muted, 0.7)
                            color: root.bright
                            font.family: root.uiFont
                            font.pixelSize: 14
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
                            implicitWidth: 42
                            implicitHeight: 22
                            radius: 11
                            color: root.alpha(root.accent, 0.18)
                            Text {
                                anchors.centerIn: parent
                                text: "CAPS"
                                color: root.accent
                                font.family: root.uiFont
                                font.variableAxes: ({ "wght": 600 })
                                font.pixelSize: 9
                            }
                        }

                        Button {
                            id: login
                            objectName: "login"
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            enabled: !root.busy && username.text.trim() !== "" && sessions.currentIndex >= 0
                            hoverEnabled: true
                            text: root.busy ? "…" : "→"
                            contentItem: Text {
                                text: login.text
                                color: root.bg
                                font.family: root.uiFont
                                font.variableAxes: ({ "wght": 600 })
                                font.pixelSize: 15
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: 18
                                color: !login.enabled
                                    ? root.dim
                                    : login.hovered
                                        ? root.accentHover
                                        : root.accent
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }
                            onClicked: root.signIn()
                        }
                    }
                }
            }

            Item { width: 1; height: 12 }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 18
                text: root.errorMessage
                opacity: root.errorMessage !== "" ? 1 : 0
                color: root.danger
                font.family: root.uiFont
                font.pixelSize: 12
                Behavior on opacity { NumberAnimation { duration: 160 } }
            }
        }

        // Quiet bottom-left session pill
        ComboBox {
            id: sessions
            objectName: "sessions"
            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 36; bottomMargin: 32 }
            width: 190
            implicitHeight: 34
            model: sessionModel
            textRole: "name"
            currentIndex: sessionModel.lastIndex
            enabled: !root.busy
            leftPadding: 14
            rightPadding: 28
            hoverEnabled: true

            contentItem: Text {
                text: sessions.displayText
                color: root.alpha(root.ink, 0.78)
                font.family: root.uiFont
                font.pixelSize: 12
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
            indicator: Text {
                x: sessions.width - width - 12
                anchors.verticalCenter: parent.verticalCenter
                text: "⌄"
                color: root.muted
                font.pixelSize: 14
            }
            background: Rectangle {
                radius: 17
                color: sessions.hovered || sessions.popup.visible
                    ? root.alpha(root.surface, 0.78)
                    : root.alpha(root.surface, 0.45)
                border.width: 1
                border.color: root.alpha(root.ink, 0.10)
            }
            delegate: ItemDelegate {
                width: sessions.popup.width - 8
                implicitHeight: 34
                text: model.name
                highlighted: sessions.highlightedIndex === index
                leftPadding: 12
                rightPadding: 12
                contentItem: Text {
                    text: parent.text
                    color: parent.highlighted ? root.bright : root.ink
                    font.family: root.uiFont
                    font.pixelSize: 12
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                background: Rectangle {
                    radius: 8
                    color: parent.highlighted ? root.alpha(root.ink, 0.10) : "transparent"
                }
            }
            popup: Popup {
                y: -implicitHeight - 6
                width: Math.max(sessions.width, 220)
                padding: 4
                implicitHeight: Math.min(contentItem.implicitHeight + 8, 210)
                contentItem: ListView {
                    clip: true
                    implicitHeight: contentHeight
                    spacing: 2
                    model: sessions.popup.visible ? sessions.delegateModel : null
                    currentIndex: sessions.highlightedIndex
                }
                background: Rectangle {
                    radius: 12
                    color: root.alpha(root.surface, 0.94)
                    border.width: 1
                    border.color: root.alpha(root.ink, 0.14)
                }
            }
        }

        // Quiet bottom-right rounded power pill
        Rectangle {
            anchors { right: parent.right; bottom: parent.bottom; rightMargin: 36; bottomMargin: 32 }
            width: powerRow.implicitWidth + 12
            height: 40
            radius: 20
            color: root.alpha(root.surface, 0.48)
            border.width: 1
            border.color: root.alpha(root.ink, 0.10)

            Row {
                id: powerRow
                anchors.centerIn: parent
                spacing: 2

                PillAction {
                    text: "Sleep"
                    enabled: sddm.canSuspend && !root.busy
                    onClicked: sddm.suspend()
                }
                PillAction {
                    text: "Restart"
                    enabled: sddm.canReboot && !root.busy
                    onClicked: { powerDialog.action = "restart"; powerDialog.open(); }
                }
                PillAction {
                    text: "Shut down"
                    destructive: true
                    enabled: sddm.canPowerOff && !root.busy
                    onClicked: { powerDialog.action = "shut down"; powerDialog.open(); }
                }
            }
        }
    }

    // Minimal rounded confirmation modal
    Dialog {
        id: powerDialog
        objectName: "powerDialog"
        property string action: "restart"
        anchors.centerIn: parent
        width: Math.min(340, root.width - 40)
        modal: true
        padding: 24
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        Overlay.modal: Rectangle { color: root.alpha(root.bg, 0.72) }
        background: Rectangle {
            radius: 16
            color: root.alpha(root.surface, 0.94)
            border.width: 1
            border.color: root.alpha(root.ink, 0.14)
        }
        contentItem: ColumnLayout {
            spacing: 20
            Text {
                text: "Ready to " + powerDialog.action + "?"
                color: root.bright
                font.family: root.uiFont
                font.variableAxes: ({ "wght": 500 })
                font.pixelSize: 16
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Item { Layout.fillWidth: true }
                PillAction { text: "Cancel"; onClicked: powerDialog.close() }
                Button {
                    id: confirmBtn
                    implicitHeight: 34
                    leftPadding: 16
                    rightPadding: 16
                    hoverEnabled: true
                    text: powerDialog.action === "restart" ? "Restart" : "Shut down"
                    contentItem: Text {
                        text: confirmBtn.text
                        color: root.bg
                        font.family: root.uiFont
                font.variableAxes: ({ "wght": 500 })
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: 17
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
