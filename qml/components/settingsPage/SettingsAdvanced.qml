//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import io.yaqtlib 1.0

AccordionItem {
    name: "advanced"
    title: qsTr("Advanced")
    Component {
        ResponsiveGrid {
            bottomPadding: Theme.paddingMedium

            TextSwitch {
                width: parent.columnWidth
                checked: yaqtSettings.onlineOnlyMode
                text: qsTr("Enable online-only mode")
                description: qsTr("Disables offline caching. Certain features may be limited or missing in this mode. Changes require a restart of the app to take effect.")
                automaticCheck: false
                onClicked: yaqtSettings.onlineOnlyMode = !checked
            }

            Slider {
                width: parent.columnWidth
                label: qsTr("TDLib log verbosity")
                value: yaqtSettings.tdLogVerbosity
                minimumValue: 0
                maximumValue: 5 // 6-1023 are unused by TDLib (and we don't use addLogMessage and others for now)
                stepSize: 1
                valueText: value
                onSliderValueChanged: yaqtSettings.tdLogVerbosity = sliderValue
            }

            ComboBox {
                width: parent.columnWidth
                label: qsTr("TDLib log stream")
                currentIndex: yaqtSettings.logStream
                menu: ContextMenu {
                    MenuItem { text: qsTr("Default") }
                    MenuItem { text: qsTr("None", "Empty log stream (logging disabled)") }
                    MenuItem { text: qsTr("File") }
                }
                onCurrentIndexChanged: yaqtSettings.logStream = currentIndex
            }

            /*Slider {
                width: parent.columnWidth
                label: qsTr("Voice note volume")
                minimumValue: 1
                maximumValue: 15.0
                stepSize: 1
                value: appSettings.voiceNoteVolume
                valueText: value
                onValueChanged: appSettings.voiceNoteVolume = sliderValue
            }*/

            TextField {
                width: parent.columnWidth
                label: qsTr("Voice messages volume")
                validator: RegExpValidator { regExp: /^((?:\d|[1-9]\d+)(?:\.\d+)?)$/ }
                text: appSettings.voiceNoteVolume
                onTextChanged: if (acceptableInput) appSettings.voiceNoteVolume = text
                onAcceptableInputChanged: if (acceptableInput) appSettings.voiceNoteVolume = text
            }

            TextSwitch {
                width: parent.columnWidth
                visible: appSettings.showTranslateOption
                checked: appSettings.formattedTranslate
                text: qsTr("Translate formatted text")
                automaticCheck: false
                onClicked: appSettings.formattedTranslate = !checked
            }

            TextSwitch {
                width: parent.columnWidth
                checked: appSettings.forceQtAudioRecorder
                text: qsTr("Force QtMultimedia-based audio recorder")
                automaticCheck: false
                onClicked: appSettings.forceQtAudioRecorder = !checked
                visible: voiceNoteRecorder.gstAudioRecorderSupported
            }

            TextSwitch {
                width: parent.columnWidth
                checked: appSettings.forceAllowAISummary
                text: qsTr("Forcefully allow AI summary")
                automaticCheck: false
                onClicked: appSettings.forceAllowAISummary = !checked
            }

            Column {
                width: parent.columnWidth
                visible: NO_HARBOUR_COMPLIANCE

                SectionHeader { text: qsTr("Calls") }

                TextSwitch {
                    text: qsTr("Save call logs")
                    description: qsTr("Save logs from tgcalls to Downloads")
                    checked: yaqtSettings.saveCallLogs
                    automaticCheck: false
                    onClicked: yaqtSettings.saveCallLogs = !checked
                }
            }

            Column {
                width: parent.columnWidth
                SectionHeader { text: qsTr("Experimental") }

                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2*x
                    text: qsTr("These settings may not work as expected, and can break the app. Any of them may disappear in a future update. Use at your own risk.", "Experimental settings")
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryHighlightColor
                    wrapMode: Text.Wrap
                }

                TextSwitch {
                    text: "Disable pinned messages"
                    checked: experimentalSettings.disablePinnedMessages
                    automaticCheck: false
                    onClicked: experimentalSettings.disablePinnedMessages = !checked
                }
            }
        }
    }
}
