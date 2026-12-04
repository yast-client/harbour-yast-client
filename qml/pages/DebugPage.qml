//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import io.yaqtlib 1.0
import "../components"
import "../js/twemoji.js" as Emoji
import "../js/functions.js" as Functions
import "../js/debug.js" as Debug

Page {
    id: debugPage
    allowedOrientations: Orientation.All

    function showResult(res) {
        customDataLabel.text = res
    }
    function showJsonResult(res) {
        showResult(JSON.stringify(res, null, '\t'))
    }

    SilicaFlickable {
        id: aboutContainer
        contentHeight: column.height
        anchors.fill: parent

        PullDownMenu {
            MenuItem {
                text: "Destroy TDLib instance"
                onClicked: tdLibWrapper.destroyInstance()
            }
            MenuItem {
                text: "Reopen TDLib instance"
                onClicked: tdLibWrapper.reopenInstance()
            }
        }

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingLarge
            PageHeader {
                title: "Debug Page"
                description: tdLibWrapper.authorizationState == TDLibAPI.AuthorizationReady
                             ? "description"
                             : ('<font color="%1">Warning</color>: '.arg(Theme.highlightColor)
                                + "You are not currently unauthorized. Certain feautres, including but not limited to opening chats and translating, are unlikely to work in this state.")
                descriptionWrapMode: Text.Wrap
            }

            SectionHeader { text: "Settings" }

            ButtonLayout {
                Button {
                    text: "Reset hints"
                    onClicked: {
                        hintsConfig.clear()
                        appNotification.show("Reopen the app to view the hints")
                    }
                }
            }

            SectionHeader {
                text: "Chats"
            }

            Row {
                TextField {
                    id: chatId
                    anchors.bottom: parent.bottom
                    width: column.width - joinButton.width - Theme.horizontalPageMargin
                    placeholderText: "Chat id"
                    inputMethodHints: Qt.ImhDigitsOnly
                    labelVisible: false
                    EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                    EnterKey.enabled: text.length > 0
                    EnterKey.onClicked: tdLibWrapper.joinChat(text)
                }
                Button {
                    id: joinButton
                    text: "Join by id"
                    anchors.bottom: parent.bottom
                    enabled: chatId.text.length > 0
                    onClicked: tdLibWrapper.joinChat(chatId.text)
                }
            }

            Row {
                width: parent.width
                TextField {
                    id: chatIdWithMessage
                    anchors.bottom: parent.bottom
                    width: parent.width / 2
                    placeholderText: "Chat id"
                    inputMethodHints: Qt.ImhDigitsOnly
                    labelVisible: false
                    EnterKey.iconSource: "image://theme/icon-m-enter-next"
                    EnterKey.enabled: text.length > 0
                    EnterKey.onClicked: messageId.focus = true
                }
                TextField {
                    id: messageId
                    anchors.bottom: parent.bottom
                    width: parent.width / 2
                    placeholderText: "Message id"
                    inputMethodHints: Qt.ImhDigitsOnly
                    labelVisible: false
                    EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                    EnterKey.enabled: text.length > 0
                    EnterKey.onClicked: appWindow.overviewPage.openChat(chatIdWithMessage.text, {messageIdToShow: messageId.text}, popSwitch.checked)
                }
            }
            TextSwitch {
                id: popSwitch
                text: "Pop"
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Open"
                onClicked: appWindow.overviewPage.openChat(chatIdWithMessage.text, {messageIdToShow: messageId.text}, popSwitch.checked)
            }

            SectionHeader { text: "Translating" }
            function translate() {
                pageStack.push(Qt.resolvedUrl("TranslatePage.qml"), {
                                                              extra: 'debug',
                                                              sourceText: {text: translateArea.text}
                                                          })
            }
            TextArea {
                id: translateArea
                width: parent.width
                label: "Text to translate"
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.enabled: text.length > 0
                EnterKey.onClicked: column.translate()
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Translate"
                onClicked: column.translate()
            }


            SectionHeader { text: "Execute custom request" }
            function executeCustom() {
                try {
                    var encodedRequest = JSON.parse(customRequestArea.text)
                } catch(e) {
                    customRequestResponseLabel.text = "An error occured: " + e
                    return
                }
                tdLibWrapper.sendRequestWithId(encodedRequest).finished.connect(function(responseType, response) {
                    customRequestResponseLabel.text = JSON.stringify(response, null, '\t')
                })
            }
            TextArea {
                id: customRequestArea
                width: parent.width
                label: "JSON-encoded request"
                text: '{"@type": "testCallString", "x": "string"}'
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.enabled: text.length > 0
                EnterKey.onClicked: column.executeCustom()
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Execute"
                onClicked: column.executeCustom()
            }

            Label {
                id: customRequestResponseLabel
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                wrapMode: Text.Wrap
                text: "Response to your request will be here.\n\n@extra field is not supported here and will be overwritten, because it is used for request identification.\n\nClick on the text to copy"
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        Clipboard.text = parent.text
                        appNotification.show("Copied")
                    }
                }
            }


            function processInputJson(text, callback) {
                try {
                    var encodedRequest = JSON.parse(text)
                } catch(e) {
                    appNotification.show("Invalid JSON: " + e)
                    return
                }
                callback(encodedRequest)
            }

            SectionHeader { text: "Custom request (no response)" }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                wrapMode: Text.Wrap
                text: "You can still check the response in this mode by building the app in debug mode and checking the logs from the console"
                color: Theme.secondaryHighlightColor
            }

            function executeCustomNoResponse() {
                column.processInputJson(customRequestNoResponseArea.text, tdLibWrapper.sendRequest)
            }

            TextArea {
                id: customRequestNoResponseArea
                width: parent.width
                label: "JSON-encoded request"
                text: '{"@type": "testReturnError"}'
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.enabled: text.length > 0
                EnterKey.onClicked: column.executeCustomNoResponse()
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Execute"
                onClicked: column.executeCustomNoResponse()
            }


            SectionHeader { text: "Process a custom update" }
            function processCustomUpdate() {
                column.processInputJson(customUpdateArea.text, tdLibWrapper.processCustomUpdate)
            }
            TextArea {
                id: customUpdateArea
                width: parent.width
                label: "JSON-encoded update object"
                text: '{"@type": "updateX", "param": "value"}'
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.enabled: text.length > 0
                EnterKey.onClicked: column.processCustomUpdate()
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Process"
                onClicked: column.processCustomUpdate()
            }


            SectionHeader { text: "Execute JS" }
            function executeCustomJs() {
                try {
                    eval(jsArea.text)
                } catch(e) {
                    showResult("An error occured: " + e)
                }
            }
            TextArea {
                id: jsArea
                width: parent.width
                label: "Code"
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                text: 'showJsonResult("Hello from JS!")'
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.enabled: text.length > 0
                EnterKey.onClicked: column.executeCustomJs()
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Execute"
                onClicked: column.executeCustomJs()
            }
            Label {
                id: customDataLabel
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                wrapMode: Text.Wrap
                text: "Use `showResult(text)` from JS to show text here, or the showJsonResult shorthand to show it in JSON."
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        Clipboard.text = parent.text
                        appNotification.show("Copied")
                    }
                }
            }

            Column {
                width: parent.width

                SectionHeader { text: "Counters & misc info" }
                DetailItem {
                    label: "Chats in main list"
                    value: chatListModel.count
                }
                DetailItem {
                    label: "Archived chats"
                    value: archiveChatListModel.count
                }
                DetailItem {
                    label: "Owned stars"
                    value: tdData.ownedStars
                }
                DetailItem {
                    label: "Owned nanostars"
                    value: tdData.ownedNanostars
                }
                DetailItem {
                    label: "Owned grams"
                    value: tdData.ownedGrams
                }

                SectionHeader { text: "Options" }
                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2*x
                    wrapMode: Text.Wrap
                    text: JSON.stringify(tdData.options, null, '\t')
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            Clipboard.text = parent.text
                            appNotification.show("Copied")
                        }
                    }
                }
            }
        }

        VerticalScrollDecorator {}
    }

    Timer {
        id: profileTimer
        interval: 1000
        property bool hasRun
        property var cases: []
        onTriggered: {
            if (!cases.length)
                return

            if (!hasRun) {
                hasRun = true
                Debug.profile()
            }
            cases.pop()()

            if (cases.length)
                restart()
            else
                Debug.profileEnd()
        }
    }

    onStatusChanged: {
        if (status === PageStatus.Active) {
            // example runner for comparing function calls

//            profileTimer.cases.push(function(){
//                Debug.compareAndRepeat(
//                            "getUserName",
//                            utilities.getUserName,
//                            utilities.getUserName,
//                            [
//                                [{first_name: "Test", last_name: "User"}],
//                                [{first_name: "Test", last_name: ""}],
//                                [{first_name: "Test"}],
//                                [{first_name: "", last_name: "User"}],
//                                [{last_name: "User"}]
//                            ],
//                            800
//                            )
//            })
//            profileTimer.start()
        }
    }
}
