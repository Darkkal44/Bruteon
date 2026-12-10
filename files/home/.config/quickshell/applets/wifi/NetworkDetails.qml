import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../components"
import "../../services"
import "../settings"

// Root
Rectangle {
    id: details
    anchors.fill: parent
    radius: Theme.rCard
    color: Theme.panel
    border.color: Theme.lineOuter
    border.width: 2.0
    visible: panel.detailsVisible
    clip: true

    // Config
    required property var panel

    // Data
    property var info: ({})
    property bool loading: false
    property bool saving: false
    property bool dirty: false
    property string errorField: ""
    property string message: ""
    property bool messageOk: false

    // Form
    property bool fAuto: true
    property string fMetered: "unknown"
    property string fMac: ""
    property string fV4: "auto"
    property string fV6: "auto"
    property bool pskLoaded: false

    readonly property var live: info.live || ({})

    // Reveal
    property real reveal: 0
    NumberAnimation { id: revealAnim; target: details; property: "reveal"; to: 1; duration: Theme.durMed; easing.type: Easing.OutCubic }

    function load(ssid) {
        revealAnim.stop();
        reveal = 0;
        info = ({ ssid: ssid });
        loading = true;
        dirty = false;
        message = "";
        errorField = "";
        pskLoaded = false;
        pskField.text = "";
        pskField.revealed = false;
        flick.contentY = 0;
        detailsProc.command = ["python3", panel.helper, "details", ssid];
        detailsProc.running = true;
    }

    function fill(d) {
        info = d;
        fAuto = d.autoconnect;
        fMetered = d.metered === "yes" || d.metered === "no" ? d.metered : "unknown";
        fMac = d.mac === "random" || d.mac === "stable" || d.mac === "permanent" ? d.mac : "";
        fV4 = d.ipv4Method === "manual" ? "manual" : "auto";
        fV6 = d.ipv6Method === "disabled" || d.ipv6Method === "ignore" ? "disabled" : "auto";
        addrField.text = d.address || "";
        gwField.text = d.gateway || "";
        dnsField.text = d.dns || "";
        dirty = false;
    }

    function touch() {
        dirty = true;
        message = "";
        errorField = "";
    }

    function save() {
        if (saving) return;
        var set = {
            autoconnect: fAuto,
            metered: fMetered,
            mac: fMac,
            ipv4Method: fV4,
            address: addrField.text.trim(),
            gateway: gwField.text.trim(),
            dns: dnsField.text.trim(),
            ipv6Method: fV6
        };
        if (pskField.text !== "" && pskField.text !== (info.psk || "")) set.psk = pskField.text;
        saving = true;
        message = "";
        errorField = "";
        applyProc.environment = { "WIFI_SET": JSON.stringify(set) };
        applyProc.command = ["python3", panel.helper, "apply", info.ssid];
        applyProc.running = true;
    }

    function revealPsk() {
        if (pskLoaded) {
            pskField.revealed = !pskField.revealed;
            return;
        }
        secretProc.command = ["python3", panel.helper, "secret", info.ssid];
        secretProc.running = true;
    }

    // Procs
    Process {
        id: detailsProc
        stdout: StdioCollector {
            onStreamFinished: {
                details.loading = false;
                try {
                    var d = JSON.parse(text);
                    if (d.ok) details.fill(d);
                    else { details.message = d.message || "Couldn't read settings."; details.messageOk = false; }
                } catch (e) {}
                if (details.reveal < 1) revealAnim.restart();
            }
        }
    }

    Process {
        id: secretProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(text);
                    if (d.ok) {
                        details.info.psk = d.psk;
                        pskField.text = d.psk;
                        details.pskLoaded = true;
                        pskField.revealed = true;
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: applyProc
        stdout: StdioCollector {
            onStreamFinished: {
                details.saving = false;
                var d = null;
                try { d = JSON.parse(text); } catch (e) {}
                if (d && d.ok) {
                    details.messageOk = true;
                    details.message = "Saved";
                    details.dirty = false;
                    reloadTimer.restart();
                } else {
                    details.messageOk = false;
                    details.message = d ? d.message : "Couldn't save.";
                    details.errorField = d && d.field ? d.field : "";
                }
                details.panel.refresh(false);
            }
        }
    }

    Timer {
        id: reloadTimer
        interval: 600
        onTriggered: {
            detailsProc.command = ["python3", details.panel.helper, "details", details.info.ssid];
            detailsProc.running = true;
        }
    }

    MouseArea { anchors.fill: parent }

    // Inline
    component SectionLabel: Text {
        Layout.topMargin: Theme.spSm
        font.family: Theme.fontBold; font.weight: Font.Bold
        font.pixelSize: Theme.fsSmall
        font.letterSpacing: 0.6
        color: Theme.ink
    }

    component InfoRow: RowLayout {
        property string label: ""
        property string value: ""
        property bool warn: false
        Layout.fillWidth: true
        spacing: Theme.spSm
        visible: value !== ""

        Text {
            text: parent.label
            font.family: Theme.font
            font.pixelSize: Theme.fsSmall
            color: Theme.ink
            opacity: Theme.muted
            Layout.preferredWidth: 92
        }
        Text {
            text: parent.value
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsSmall
            color: parent.warn ? Theme.rose : Theme.ink
            elide: Text.ElideRight
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
        }
    }

    component OptionRow: RowLayout {
        property string label: ""
        property string hint: ""
        default property alias control: slot.data
        Layout.fillWidth: true
        spacing: Theme.spMd

        ColumnLayout {
            spacing: 1
            Layout.fillWidth: true
            Text {
                text: parent.parent.label
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsBody
                color: Theme.ink
            }
            Text {
                text: parent.parent.hint
                visible: text !== ""
                font.family: Theme.font
                font.pixelSize: Theme.fsCaption
                color: Theme.ink
                opacity: Theme.muted
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }
        }
        Item {
            id: slot
            implicitWidth: childrenRect.width
            implicitHeight: childrenRect.height
        }
    }

    // Header
    PanelHeader {
        id: head
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        icon: "󰒓"
        accent: Theme.lavender
        title: details.info.ssid || ""
        subtitle: details.loading ? "Loading…" : (details.info.active ? ("Connected" + (details.live.ip ? " · " + details.live.ip.split("/")[0] : "")) : "Saved network")
        showClose: false

        KeycapButton {
            width: 64; height: 26
            icon: "󰁍"
            text: "Back"
            textSize: Theme.fsCaption
            color: Theme.base
            onClicked: details.panel.detailsVisible = false
        }
    }

    // Body
    Flickable {
        id: flick
        anchors.top: head.bottom
        anchors.bottom: footer.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spLg
        anchors.rightMargin: Theme.spLg
        contentHeight: col.implicitHeight + Theme.spLg
        clip: true
        topMargin: 6
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { width: 4; policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: col
            width: flick.width - 6
            spacing: Theme.spSm
            opacity: details.reveal
            transform: Translate { y: (1 - details.reveal) * 10 }

            // Live
            SectionLabel { text: "CONNECTION"; visible: details.info.active === true }

            Rectangle {
                Layout.fillWidth: true
                visible: details.info.active === true
                implicitHeight: infoCol.implicitHeight + Theme.spMd * 2
                radius: Theme.rCard
                color: Theme.base
                border.color: Theme.line
                border.width: 1.5

                ColumnLayout {
                    id: infoCol
                    anchors.fill: parent
                    anchors.margins: Theme.spMd
                    spacing: 5

                    InfoRow { label: "IPv4 address"; value: details.live.ip ? details.live.ip : "None (DHCP didn't answer)"; warn: !details.live.ip }
                    InfoRow { label: "Gateway"; value: details.live.gateway || "" }
                    InfoRow { label: "DNS"; value: (details.live.dns || []).join(", ") }
                    InfoRow { label: "IPv6 address"; value: details.live.ip6 || "" }
                    InfoRow { label: "Signal"; value: details.live.signal !== undefined ? details.live.signal + "% · " + details.panel.band(details.live.freq) : "" }
                    InfoRow { label: "Link speed"; value: details.live.rate || "" }
                    InfoRow { label: "Security"; value: details.live.securityLabel || "" }
                    InfoRow { label: "MAC address"; value: details.live.mac || "" }
                    InfoRow { label: "Access point"; value: details.live.bssid || "" }
                }
            }

            // General
            SectionLabel { text: "GENERAL" }

            OptionRow {
                label: "Connect automatically"
                hint: "Join this network when it's in range"
                KeycapSwitch {
                    checked: details.fAuto
                    onToggled: (v) => { details.fAuto = v; details.touch(); }
                }
            }

            OptionRow {
                label: "Metered connection"
                hint: "Apps limit background data on metered networks"
            }
            Segmented {
                options: [{ label: "Auto", value: "unknown" }, { label: "Metered", value: "yes" }, { label: "Unmetered", value: "no" }]
                value: details.fMetered
                onPicked: (v) => { details.fMetered = v; details.touch(); }
            }

            OptionRow {
                label: "Private address"
                hint: "MAC address this device shows the network"
            }
            Segmented {
                options: [{ label: "Default", value: "" }, { label: "Random", value: "random" }, { label: "Stable", value: "stable" }, { label: "Device", value: "permanent" }]
                value: details.fMac
                accent: Theme.lavender
                onPicked: (v) => { details.fMac = v; details.touch(); }
            }

            // IPv4
            SectionLabel { text: "IPV4" }

            Segmented {
                options: [{ label: "Automatic (DHCP)", value: "auto" }, { label: "Static", value: "manual" }]
                value: details.fV4
                accent: Theme.mint
                onPicked: (v) => { details.fV4 = v; details.touch(); }
            }

            Field {
                id: addrField
                visible: details.fV4 === "manual"
                placeholder: "Address, e.g. 192.168.0.50/24"
                invalid: details.errorField === "address"
                onEdited: details.touch()
            }

            Field {
                id: gwField
                visible: details.fV4 === "manual"
                placeholder: "Gateway, e.g. 192.168.0.1"
                invalid: details.errorField === "gateway"
                onEdited: details.touch()
            }

            Field {
                id: dnsField
                placeholder: details.fV4 === "manual" ? "DNS, e.g. 1.1.1.1, 8.8.8.8" : "DNS (blank = from router)"
                invalid: details.errorField === "dns"
                onEdited: details.touch()
            }

            // IPv6
            SectionLabel { text: "IPV6" }

            Segmented {
                options: [{ label: "Automatic", value: "auto" }, { label: "Off", value: "disabled" }]
                value: details.fV6
                accent: Theme.mint
                onPicked: (v) => { details.fV6 = v; details.touch(); }
            }

            // Password
            SectionLabel { text: "PASSWORD"; visible: (details.info.security || "") !== "" }

            Field {
                id: pskField
                visible: (details.info.security || "") !== ""
                secret: true
                placeholder: "••••••••  (tap the eye to show)"
                trailingIcon: revealed ? "󰈉" : "󰈈"
                invalid: details.errorField === "psk"
                onTrailingClicked: details.revealPsk()
                onEdited: details.touch()
            }
        }
    }

    // Footer
    Rectangle {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 58
        color: "transparent"
        opacity: details.reveal

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Theme.spLg
            anchors.rightMargin: Theme.spLg
            height: 1.5
            color: Theme.line
            opacity: 0.5
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spLg
            anchors.rightMargin: Theme.spLg
            spacing: Theme.spSm

            KeycapButton {
                width: 76; height: 30
                icon: "󰆴"
                text: "Forget"
                textSize: Theme.fsSmall
                color: Theme.base
                hoverColor: Theme.rose
                onClicked: details.panel.forgetDialogVisible = true
            }

            Text {
                Layout.fillWidth: true
                text: details.saving ? "Applying…" : details.message
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsSmall
                color: details.messageOk || details.saving ? Theme.ink : Theme.rose
                opacity: details.messageOk ? Theme.muted : 1
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                wrapMode: Text.WordWrap
                maximumLineCount: 2
            }

            KeycapButton {
                width: 72; height: 30
                icon: "󰄬"
                text: "Save"
                textSize: Theme.fsSmall
                color: details.dirty ? Theme.mint : Theme.container
                opacity: details.dirty && !details.saving ? 1 : Theme.faint
                enabled: details.dirty && !details.saving
                onClicked: details.save()
            }
        }
    }
}
