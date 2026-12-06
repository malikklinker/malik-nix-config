import QtQuick
import QtQuick.Controls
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
    readonly property color secondary: "@SECONDARY@"
    readonly property color warning: "@YELLOW@"
    readonly property color danger: "@RED@"

    readonly property string mono: regularFont.name
    readonly property string monoLight: lightFont.name
    readonly property string monoMedium: mediumFont.name
    readonly property real uiScale: Math.min(width / 1440, height / 900)

    property date now: new Date()
    property bool busy: false
    property string errorMessage: ""

    FontLoader { id: regularFont; source: "JetBrainsMono-Regular.ttf" }
    FontLoader { id: lightFont; source: "JetBrainsMono-Light.ttf" }
    FontLoader { id: mediumFont; source: "JetBrainsMono-Medium.ttf" }

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    function userInitial() {
        var name = username.text.trim();
        return name.length > 0 ? name.charAt(0).toUpperCase() : "?";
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
            root.errorMessage = "Authentication failed. Try again.";
            password.clear();
            password.forceActiveFocus();
            shakeAnim.restart();
        }
    }

    Component.onCompleted: password.forceActiveFocus()

    // Full-bleed wallpaper
    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl(config.Background || "background.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        mipmap: true
    }

    // Gentle edge vignette so the mountain silhouette and horizon stay vivid
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.alpha(root.bg, 0.42) }
            GradientStop { position: 0.28; color: root.alpha(root.bg, 0.08) }
            GradientStop { position: 0.68; color: root.alpha(root.bg, 0.04) }
            GradientStop { position: 1.0; color: root.alpha(root.bg, 0.68) }
        }
    }

    component Caption: Text {
        color: root.muted
        font.family: root.mono
        font.pixelSize: 11
        font.letterSpacing: 2.4
    }

    component DockButton: Button {
        id: dockBtn
        property bool destructive: false
        implicitHeight: 34
        leftPadding: 14
        rightPadding: 14
        hoverEnabled: true
        contentItem: Text {
            text: dockBtn.text
            color: !dockBtn.enabled
                ? root.dim
                : dockBtn.hovered
                    ? (dockBtn.destructive ? root.danger : root.bright)
                    : root.ink
            font.family: root.mono
            font.pixelSize: 11
            font.letterSpacing: 0.6
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            Behavior on color { ColorAnimation { duration: 140 } }
        }
        background: Rectangle {
            color: dockBtn.down
                ? root.alpha(dockBtn.destructive ? root.danger : root.accent, 0.24)
                : dockBtn.hovered
                    ? root.alpha(dockBtn.destructive ? root.danger : root.accent, 0.14)
                    : "transparent"
            border.width: dockBtn.activeFocus ? 1 : 0
            border.color: root.accent
            Behavior on color { ColorAnimation { duration: 140 } }
        }
    }

    Item {
        id: canvas
        width: root.width / root.uiScale
        height: root.height / root.uiScale
        scale: root.uiScale
        transformOrigin: Item.TopLeft
        opacity: 0

        Component.onCompleted: introAnim.start()

        ParallelAnimation {
            id: introAnim
            NumberAnimation {
                target: canvas
                property: "opacity"
                from: 0
                to: 1
                duration: 520
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: heroSlide
                property: "y"
                from: 14
                to: 0
                duration: 580
                easing.type: Easing.OutCubic
            }
        }

        // Top-left host wordmark with sharp vertical accent bar
        Row {
            anchors { left: parent.left; top: parent.top; leftMargin: 56; topMargin: 44 }
            spacing: 12
            Rectangle {
                width: 3
                height: 14
                color: root.accent
                anchors.verticalCenter: parent.verticalCenter
            }
            Caption {
                text: "Z E P H Y R U S"
                color: root.alpha(root.ink, 0.88)
                font.pixelSize: 12
                font.letterSpacing: 3.0
            }
        }

        // Top-right environment tag
        Caption {
            anchors { right: parent.right; top: parent.top; rightMargin: 56; topMargin: 45 }
            text: "NIXOS  ·  WAYLAND"
            color: root.alpha(root.muted, 0.82)
            font.pixelSize: 11
        }

        // Centered hero clock + sharp floating obsidian glass card in the upper sky
        Column {
            id: heroStack
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                topMargin: Math.round(canvas.height * 0.105)
            }
            transform: Translate { id: heroSlide; y: 14 }
            spacing: 0

            // Subtle theme eyebrow
            Caption {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "@SPACED_NAME@"
                color: root.alpha(root.secondary, 0.88)
                font.pixelSize: 10
                font.letterSpacing: 3.6
            }

            Item { width: 1; height: 6 }

            // Hero clock
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(root.now, "HH:mm")
                color: root.bright
                font.family: root.monoLight
                font.pixelSize: 108
                font.weight: Font.Light
                font.letterSpacing: -4
            }

            // Date subtitle
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root.now, "dddd, MMMM d")
                color: root.alpha(root.ink, 0.78)
                font.family: root.mono
                font.pixelSize: 15
                font.letterSpacing: 1.2
            }

            Item { width: 1; height: 28 }

            // Sharp floating obsidian glass login card (0-radius to match Hyprland/Walker)
            Item {
                id: cardContainer
                anchors.horizontalCenter: parent.horizontalCenter
                width: 424
                height: cardContent.implicitHeight + 36
                Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                // Soft layered drop shadow
                Rectangle {
                    anchors.fill: card
                    anchors.margins: -8
                    anchors.topMargin: -4
                    anchors.bottomMargin: -12
                    color: root.alpha(root.bg, 0.34)
                }
                Rectangle {
                    anchors.fill: card
                    anchors.margins: -3
                    anchors.bottomMargin: -6
                    color: root.alpha(root.bg, 0.48)
                }

                // Glass card body
                Rectangle {
                    id: card
                    anchors.fill: parent
                    border.width: 1
                    border.color: root.alpha(root.borderColor, 0.88)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: root.alpha(root.surface, 0.82) }
                        GradientStop { position: 1.0; color: root.alpha(root.bg, 0.90) }
                    }

                    // Crisp 2px top accent bar (matches GRUB panel & desktop language)
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; top: parent.top }
                        height: 2
                        color: root.alpha(root.accent, 0.75)
                    }

                    ColumnLayout {
                        id: cardContent
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: 18
                        }
                        spacing: 14

                        // Compact user + session header row
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            // Sharp square user monogram badge
                            Rectangle {
                                Layout.preferredWidth: 34
                                Layout.preferredHeight: 34
                                color: root.alpha(root.accent, 0.14)
                                border.width: 1
                                border.color: root.alpha(root.accent, 0.55)
                                Text {
                                    anchors.centerIn: parent
                                    text: root.userInitial()
                                    color: root.bright
                                    font.family: root.monoMedium
                                    font.pixelSize: 14
                                }
                            }

                            // Inline editable username field
                            TextField {
                                id: username
                                objectName: "username"
                                Layout.fillWidth: true
                                implicitHeight: 34
                                text: userModel.lastUser || "malikk"
                                enabled: !root.busy
                                Accessible.name: "Username"
                                color: root.bright
                                placeholderText: "username"
                                placeholderTextColor: root.dim
                                font.family: root.monoMedium
                                font.pixelSize: 14
                                leftPadding: 8
                                rightPadding: 8
                                selectByMouse: true
                                selectionColor: root.accent
                                selectedTextColor: root.bg
                                onAccepted: password.forceActiveFocus()
                                background: Rectangle {
                                    color: username.activeFocus
                                        ? root.alpha(root.overlay, 0.65)
                                        : username.hovered
                                            ? root.alpha(root.overlay, 0.32)
                                            : "transparent"
                                    border.width: username.activeFocus ? 1 : 0
                                    border.color: root.alpha(root.accent, 0.8)
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                            }

                            // Compact sharp session selector
                            ComboBox {
                                id: sessions
                                objectName: "sessions"
                                Layout.maximumWidth: 184
                                implicitHeight: 32
                                model: sessionModel
                                textRole: "name"
                                currentIndex: sessionModel.lastIndex
                                enabled: !root.busy
                                Accessible.name: "Desktop session"
                                leftPadding: 10
                                rightPadding: 26
                                hoverEnabled: true

                                contentItem: Text {
                                    text: sessions.displayText
                                    color: root.alpha(root.ink, 0.9)
                                    font.family: root.mono
                                    font.pixelSize: 11
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                                indicator: Text {
                                    x: sessions.width - width - 9
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "⌄"
                                    color: root.accent
                                    font.pixelSize: 15
                                }
                                background: Rectangle {
                                    color: sessions.hovered || sessions.popup.visible
                                        ? root.alpha(root.overlay, 0.72)
                                        : root.alpha(root.overlay, 0.44)
                                    border.width: 1
                                    border.color: sessions.activeFocus || sessions.popup.visible
                                        ? root.accent
                                        : root.alpha(root.borderColor, 0.75)
                                    Behavior on color { ColorAnimation { duration: 140 } }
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
                                        font.family: root.mono
                                        font.pixelSize: 12
                                        verticalAlignment: Text.AlignVCenter
                                        elide: Text.ElideRight
                                    }
                                    background: Rectangle {
                                        color: parent.highlighted ? root.alpha(root.overlay, 0.9) : "transparent"
                                        Rectangle {
                                            visible: parent.parent.highlighted
                                            width: 3
                                            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                                            color: root.accent
                                        }
                                    }
                                }
                                popup: Popup {
                                    y: sessions.height + 4
                                    x: sessions.width - width
                                    width: Math.max(sessions.width, 230)
                                    padding: 4
                                    implicitHeight: Math.min(contentItem.implicitHeight + 8, 210)
                                    contentItem: ListView {
                                        clip: true
                                        implicitHeight: contentHeight
                                        spacing: 2
                                        model: sessions.popup.visible ? sessions.delegateModel : null
                                        currentIndex: sessions.highlightedIndex
                                        ScrollIndicator.vertical: ScrollIndicator { }
                                    }
                                    background: Rectangle {
                                        color: root.alpha(root.surface, 0.96)
                                        border.width: 2
                                        border.color: root.accent
                                    }
                                }
                            }
                        }

                        // Recessed sharp password input with inline Caps Lock badge and Sign-in button
                        Item {
                            id: passwordRow
                            Layout.fillWidth: true
                            implicitHeight: 48

                            transform: Translate { id: shakeTranslate; x: 0 }
                            SequentialAnimation {
                                id: shakeAnim
                                NumberAnimation { target: shakeTranslate; property: "x"; to: -8; duration: 55; easing.type: Easing.InOutQuad }
                                NumberAnimation { target: shakeTranslate; property: "x"; to: 8; duration: 65; easing.type: Easing.InOutQuad }
                                NumberAnimation { target: shakeTranslate; property: "x"; to: -5; duration: 55; easing.type: Easing.InOutQuad }
                                NumberAnimation { target: shakeTranslate; property: "x"; to: 5; duration: 55; easing.type: Easing.InOutQuad }
                                NumberAnimation { target: shakeTranslate; property: "x"; to: 0; duration: 50; easing.type: Easing.OutQuad }
                            }

                            Rectangle {
                                id: passwordFrame
                                anchors.fill: parent
                                color: root.alpha(root.bg, 0.78)
                                border.width: password.activeFocus ? 2 : 1
                                border.color: root.errorMessage !== ""
                                    ? root.danger
                                    : password.activeFocus
                                        ? root.accent
                                        : root.alpha(root.overlay, 0.95)
                                Behavior on border.color { ColorAnimation { duration: 150 } }

                                RowLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: 4
                                        rightMargin: 4
                                    }
                                    spacing: 6

                                    TextField {
                                        id: password
                                        objectName: "password"
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        placeholderText: "Enter password"
                                        placeholderTextColor: root.dim
                                        color: root.bright
                                        font.family: root.mono
                                        font.pixelSize: 14
                                        leftPadding: 10
                                        rightPadding: 6
                                        echoMode: TextInput.Password
                                        passwordMaskDelay: 0
                                        selectByMouse: true
                                        selectionColor: root.accent
                                        selectedTextColor: root.bg
                                        enabled: !root.busy
                                        Accessible.name: "Password"
                                        onAccepted: root.signIn()
                                        onTextChanged: {
                                            if (text.length > 0 && root.errorMessage !== "")
                                                root.errorMessage = "";
                                        }
                                        Keys.onEscapePressed: clear()
                                        background: Item {}
                                    }

                                    // Inline Caps Lock indicator
                                    Rectangle {
                                        visible: keyboard.capsLock
                                        implicitWidth: capsLabel.implicitWidth + 12
                                        implicitHeight: 22
                                        color: root.alpha(root.warning, 0.16)
                                        border.width: 1
                                        border.color: root.alpha(root.warning, 0.55)
                                        Text {
                                            id: capsLabel
                                            anchors.centerIn: parent
                                            text: "CAPS"
                                            color: root.warning
                                            font.family: root.monoMedium
                                            font.pixelSize: 10
                                            font.letterSpacing: 1
                                        }
                                    }

                                    // Integrated sharp Sign-In button
                                    Button {
                                        id: login
                                        objectName: "login"
                                        Layout.preferredWidth: 38
                                        Layout.preferredHeight: 38
                                        enabled: !root.busy && username.text.trim() !== "" && sessions.currentIndex >= 0
                                        hoverEnabled: true
                                        Accessible.name: "Sign in"
                                        text: root.busy ? "…" : "→"
                                        contentItem: Text {
                                            text: login.text
                                            color: root.bg
                                            font.family: root.monoMedium
                                            font.pixelSize: 16
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                        background: Rectangle {
                                            color: !login.enabled
                                                ? root.dim
                                                : login.down
                                                    ? root.secondary
                                                    : login.hovered
                                                        ? root.accentHover
                                                        : root.accent
                                            border.width: login.activeFocus ? 2 : 0
                                            border.color: root.bright
                                            Behavior on color { ColorAnimation { duration: 140 } }
                                        }
                                        onClicked: root.signIn()
                                    }
                                }
                            }
                        }

                        // Collapsible inline error feedback
                        Text {
                            id: errorLabel
                            Layout.fillWidth: true
                            Layout.preferredHeight: root.errorMessage !== "" ? implicitHeight + 2 : 0
                            visible: root.errorMessage !== ""
                            opacity: root.errorMessage !== "" ? 1 : 0
                            text: root.errorMessage
                            color: root.danger
                            font.family: root.mono
                            font.pixelSize: 11
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            Accessible.role: Accessible.AlertMessage
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                        }
                    }
                }
            }
        }

        // Bottom-left subtle theme tagline
        Caption {
            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 56; bottomMargin: 44 }
            text: "@TAGLINE@"
            color: root.alpha(root.muted, 0.72)
            font.pixelSize: 10
            font.letterSpacing: 2.8
        }

        // Bottom-right sharp floating glass power dock
        Rectangle {
            anchors { right: parent.right; bottom: parent.bottom; rightMargin: 56; bottomMargin: 34 }
            width: powerRow.implicitWidth + 12
            height: 44
            color: root.alpha(root.surface, 0.72)
            border.width: 1
            border.color: root.alpha(root.borderColor, 0.75)

            Row {
                id: powerRow
                anchors.centerIn: parent
                spacing: 4

                DockButton {
                    text: "Sleep"
                    enabled: sddm.canSuspend && !root.busy
                    onClicked: sddm.suspend()
                }
                Rectangle {
                    width: 1
                    height: 16
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.alpha(root.borderColor, 0.6)
                }
                DockButton {
                    text: "Restart"
                    enabled: sddm.canReboot && !root.busy
                    onClicked: {
                        powerDialog.action = "restart";
                        powerDialog.open();
                    }
                }
                Rectangle {
                    width: 1
                    height: 16
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.alpha(root.borderColor, 0.6)
                }
                DockButton {
                    text: "Power off"
                    destructive: true
                    enabled: sddm.canPowerOff && !root.busy
                    onClicked: {
                        powerDialog.action = "power off";
                        powerDialog.open();
                    }
                }
            }
        }
    }

    // Matching sharp floating glass confirmation modal
    Dialog {
        id: powerDialog
        objectName: "powerDialog"
        property string action: "restart"
        anchors.centerIn: parent
        width: Math.min(380, root.width - 40)
        modal: true
        padding: 26
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        Overlay.modal: Rectangle {
            color: root.alpha(root.bg, 0.74)
        }
        background: Rectangle {
            color: root.alpha(root.surface, 0.96)
            border.width: 2
            border.color: powerDialog.action === "restart" ? root.accent : root.danger
        }
        contentItem: ColumnLayout {
            spacing: 22
            ColumnLayout {
                spacing: 6
                Caption {
                    text: powerDialog.action === "restart" ? "SYSTEM RESTART" : "SYSTEM SHUTDOWN"
                    color: powerDialog.action === "restart" ? root.accent : root.danger
                    font.pixelSize: 10
                }
                Text {
                    text: "Ready to " + powerDialog.action + "?"
                    color: root.bright
                    font.family: root.monoMedium
                    font.pixelSize: 17
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Item { Layout.fillWidth: true }
                DockButton {
                    text: "Cancel"
                    onClicked: powerDialog.close()
                }
                Button {
                    id: confirmBtn
                    implicitHeight: 36
                    leftPadding: 18
                    rightPadding: 18
                    hoverEnabled: true
                    text: powerDialog.action === "restart" ? "Restart" : "Power off"
                    contentItem: Text {
                        text: confirmBtn.text
                        color: root.bg
                        font.family: root.monoMedium
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        color: {
                            var base = powerDialog.action === "restart" ? root.accent : root.danger;
                            return confirmBtn.hovered ? Qt.lighter(base, 1.12) : base;
                        }
                        Behavior on color { ColorAnimation { duration: 140 } }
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
