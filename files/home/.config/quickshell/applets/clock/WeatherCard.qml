import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import Quickshell.Io
import "../../components"
import "../../services"

// Root
Item {
    id: weatherCard
    Layout.fillWidth: true
    Layout.preferredHeight: forecast.length > 0 ? 154 : 78

    // Config
    property string temp: "--°"
    property string feels: ""
    property string condition: "Loading..."
    property string code: ""
    property string humidity: "--"
    property string wind: "--"
    property string location: "Local"
    property var days: []
    property double hourKey: 0

    readonly property string icon: getWeatherIcon(code, isNight(new Date(hourKey).getHours()))
    readonly property var later: upcoming(days, hourKey, Settings.tempF, Settings.clock24)
    readonly property var forecast: later

    function isNight(h) {
        return h < 6 || h >= 19
    }

    function getWeatherIcon(code, night) {
        switch (parseInt(code)) {
            case 113: return night ? "󰖔" : "󰖙"
            case 116: return night ? "󰼱" : "󰖕"
            case 119: case 122: return "󰖐"
            case 143: case 248: case 260: return "󰖑"
            case 176: case 263: case 266: case 281: case 284: case 293: case 296: case 353: return "󰖗"
            case 299: case 302: case 305: case 308: case 311: case 314: case 356: case 359: return "󰖖"
            case 179: case 227: case 230: case 323: case 326: case 329: case 332: case 335: case 338: case 368: case 371: return "󰖘"
            case 182: case 185: case 317: case 320: case 350: case 362: case 365: case 374: case 377: return "󰙿"
            case 200: case 386: case 389: case 392: case 395: return "󰙾"
            default: return "󰖐"
        }
    }

    function upcoming(list, key, fahrenheit, h24) {
        var out = []
        for (var i = 0; list && i < list.length; i++) {
            var p = list[i].date.split("-")
            var slots = list[i].hourly || []
            for (var j = 0; j < slots.length && out.length < 5; j++) {
                var h = Math.floor(parseInt(slots[j].time) / 100)
                var at = new Date(p[0], p[1] - 1, p[2], h)
                if (at.getTime() <= key) continue
                out.push({
                    label: h24 ? (h < 10 ? "0" : "") + h + ":00" : (h % 12 || 12) + (h < 12 ? " AM" : " PM"),
                    icon: getWeatherIcon(slots[j].weatherCode, isNight(h)),
                    temp: (fahrenheit ? slots[j].tempF : slots[j].tempC) + "°"
                })
            }
        }
        return out
    }

    Timer {
        interval: 900000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: weatherProc.running = true
    }

    Process {
        id: weatherProc
        command: ["sh", "-c", "curl -sf 'https://wttr.in/?format=j1' -o $HOME/.cache/quickshell-weather.tmp && mv $HOME/.cache/quickshell-weather.tmp $HOME/.cache/quickshell-weather.json"]
        running: false
    }

    KeycapShadow {
        offset: 4
        radius: Theme.rCard
        z: -2
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.lineOuter
        border.width: 2.0
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spMd
            anchors.bottomMargin: Theme.spMd + 2
            spacing: Theme.spSm

            // Now
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: weatherCard.icon
                    font.family: Theme.font
                    font.pixelSize: 28
                    color: Theme.ink
                }

                Column {
                    spacing: 0

                    Text {
                        text: weatherCard.temp
                        font.family: Theme.fontBold; font.weight: Font.ExtraBold
                        font.pixelSize: 26
                        color: Theme.ink
                    }

                    Text {
                        width: Math.min(implicitWidth, 130)
                        text: weatherCard.condition
                        font.family: Theme.fontMedium; font.weight: Font.Medium
                        font.pixelSize: Theme.fsSmall
                        color: Theme.ink
                        opacity: 0.8
                        elide: Text.ElideRight
                    }
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 6

                    Row {
                        anchors.right: parent.right
                        spacing: Theme.spXs
                        Text {
                            text: "󰍎"
                            font.family: Theme.font
                            font.pixelSize: 11
                            color: Theme.ink
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            width: Math.min(implicitWidth, 100)
                            text: weatherCard.location
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsBody
                            color: Theme.ink
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        text: "󰖎 " + weatherCard.humidity + "    󰖝 " + weatherCard.wind
                        font.family: Theme.fontMedium; font.weight: Font.Medium
                        font.pixelSize: Theme.fsSmall
                        color: Theme.ink
                        opacity: Theme.muted
                    }
                }
            }

            // Forecast
            Rectangle {
                visible: weatherCard.forecast.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.rCard
                color: Theme.container
                border.color: Theme.line
                border.width: 1.5

                Row {
                    id: strip
                    anchors.fill: parent
                    anchors.margins: 5

                    Repeater {
                        model: weatherCard.forecast
                        delegate: Item {
                            id: slot
                            required property var modelData
                            required property int index
                            readonly property bool current: false
                            readonly property color tint: Theme.textOn(current ? Theme.lavender : Theme.container)
                            width: strip.width / Math.max(1, weatherCard.forecast.length)
                            height: strip.height

                            Item {
                                anchors.fill: parent
                                anchors.rightMargin: 2
                                anchors.bottomMargin: 2
                                visible: slot.current

                                KeycapShadow {
                                    offset: 2
                                    radius: Theme.rChip
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.rChip
                                    color: Theme.lavender
                                    border.color: Theme.line
                                    border.width: 1.5
                                }
                            }

                            Column {
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: slot.current ? -1 : 0
                                spacing: 2

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: slot.modelData.label
                                    font.family: Theme.fontBold; font.weight: Font.Bold
                                    font.pixelSize: Theme.fsCaption
                                    color: slot.tint
                                    opacity: slot.current ? 1 : Theme.muted
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: slot.modelData.icon
                                    font.family: Theme.font
                                    font.pixelSize: 15
                                    color: slot.tint
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: slot.modelData.temp
                                    font.family: Theme.fontBold; font.weight: Font.Bold
                                    font.pixelSize: Theme.fsBody
                                    color: slot.tint
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
