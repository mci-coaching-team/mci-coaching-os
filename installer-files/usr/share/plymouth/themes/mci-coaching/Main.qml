import QtQuick 2.15
import QtQuick.Controls 2.15
import SddmComponents 2.0

Rectangle {
    id: root
    width: Screen.width
    height: Screen.height

    // MCI Gradient Background
    gradient: Gradient {
        GradientStop { position: 0.0; color: "#0D2847" }
        GradientStop { position: 1.0; color: "#1A4F8C" }
    }

    // Skalierungsfaktor basierend auf Bildschirmhoehe
    property real scaleFactor: Math.max(0.5, Math.min(2.0, height / 1080))

    // Logo
    Image {
        id: logo
        source: "logo.png"
        width: 150 * scaleFactor
        height: 150 * scaleFactor
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: parent.height * 0.12
        fillMode: Image.PreserveAspectFit
    }

    // Title
    Text {
        id: title
        text: "MCI Coaching OS"
        color: "#E8F1FC"
        font.pixelSize: Math.round(32 * scaleFactor)
        font.family: "Ubuntu"
        font.bold: true
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: logo.bottom
        anchors.topMargin: 20 * scaleFactor
    }

    // Login Box
    Rectangle {
        id: loginBox
        width: Math.min(400, parent.width * 0.9) * scaleFactor
        height: 220 * scaleFactor
        color: "#1A4F8C"
        opacity: 0.9
        radius: 12 * scaleFactor
        anchors.centerIn: parent

        // Besserer Kontrast durch leichten Rand
        border.color: "#2B7DE9"
        border.width: 1

        Column {
            anchors.centerIn: parent
            spacing: 15 * scaleFactor

            // Username
            TextField {
                id: username
                width: loginBox.width * 0.8
                height: 45 * scaleFactor
                placeholderText: "Benutzername"
                placeholderTextColor: "#A8CCF5"
                font.pixelSize: Math.round(16 * scaleFactor)
                color: "#FFFFFF"
                background: Rectangle {
                    color: "#0D2847"
                    radius: 8 * scaleFactor
                    border.color: username.activeFocus ? "#5A9DF5" : "#2B7DE9"
                    border.width: username.activeFocus ? 2 : 1
                }
                Keys.onReturnPressed: password.forceActiveFocus()
                Keys.onTabPressed: password.forceActiveFocus()
            }

            // Password
            TextField {
                id: password
                width: loginBox.width * 0.8
                height: 45 * scaleFactor
                placeholderText: "Passwort"
                placeholderTextColor: "#A8CCF5"
                echoMode: TextInput.Password
                font.pixelSize: Math.round(16 * scaleFactor)
                color: "#FFFFFF"
                background: Rectangle {
                    color: "#0D2847"
                    radius: 8 * scaleFactor
                    border.color: password.activeFocus ? "#5A9DF5" : "#2B7DE9"
                    border.width: password.activeFocus ? 2 : 1
                }
                Keys.onReturnPressed: sddm.login(username.text, password.text, sessionModel.lastIndex)
            }

            // Login Button - Verbesserter Kontrast
            Button {
                id: loginBtn
                width: loginBox.width * 0.8
                height: 45 * scaleFactor
                text: "Anmelden"
                font.pixelSize: Math.round(16 * scaleFactor)
                font.bold: true
                background: Rectangle {
                    color: loginBtn.pressed ? "#1A4F8C" : (loginBtn.hovered ? "#3A8DF9" : "#2B7DE9")
                    radius: 8 * scaleFactor
                    border.color: "#5A9DF5"
                    border.width: loginBtn.activeFocus ? 2 : 0
                }
                contentItem: Text {
                    text: loginBtn.text
                    font: loginBtn.font
                    color: "#FFFFFF"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                onClicked: sddm.login(username.text, password.text, sessionModel.lastIndex)
            }
        }
    }

    // Error Message - Gut sichtbar
    Text {
        id: errorMessage
        color: "#FF6B6B"
        font.pixelSize: Math.round(14 * scaleFactor)
        font.bold: true
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: loginBox.bottom
        anchors.topMargin: 15 * scaleFactor
        visible: false

        Connections {
            target: sddm
            function onLoginFailed() {
                errorMessage.text = "Anmeldung fehlgeschlagen"
                errorMessage.visible = true
                errorTimer.start()
            }
        }

        Timer {
            id: errorTimer
            interval: 3000
            onTriggered: errorMessage.visible = false
        }
    }

    // Clock
    Text {
        id: clock
        color: "#E8F1FC"
        font.pixelSize: Math.round(48 * scaleFactor)
        font.family: "Ubuntu"
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 50 * scaleFactor
        anchors.horizontalCenter: parent.horizontalCenter

        function updateTime() {
            text = Qt.formatTime(new Date(), "HH:mm")
        }

        Timer {
            interval: 1000
            running: true
            repeat: true
            onTriggered: parent.updateTime()
        }

        Component.onCompleted: updateTime()
    }

    // Date
    Text {
        id: dateText
        color: "#A8CCF5"
        font.pixelSize: Math.round(18 * scaleFactor)
        font.family: "Ubuntu"
        anchors.top: clock.bottom
        anchors.topMargin: 5 * scaleFactor
        anchors.horizontalCenter: parent.horizontalCenter

        function updateDate() {
            var locale = Qt.locale("de_DE")
            text = new Date().toLocaleDateString(locale, Locale.LongFormat)
        }

        Component.onCompleted: updateDate()

        Timer {
            interval: 60000
            running: true
            repeat: true
            onTriggered: parent.updateDate()
        }
    }

    // Focus on username field at startup
    Component.onCompleted: {
        username.forceActiveFocus()
    }
}
