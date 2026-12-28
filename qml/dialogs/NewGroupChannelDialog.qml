//@ SPDX-FileCopyrightText: 2026-present roundedrectangle
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.0
import Sailfish.Silica 1.0

Dialog {
    orientation: Orientation.All

    property bool channel

    acceptDestination: appWindow.overviewPage
    acceptDestinationAction: PageStackAction.Pop

    canAccept: nameField.acceptableInput && descriptionField.acceptableInput
    onAccepted:
        if (channel || forumSwitch.checked)
            tdLibWrapper.createNewSupergroupChat(nameField.text, "openDirectly", forumSwitch.checked, channel, descriptionField.text)
        else
            tdLibWrapper.createNewBasicGroupChat(nameField.text)

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height

        Column {
            id: column
            width: parent.width

            DialogHeader {
                title: channel ? qsTr("New Channel") : qsTr("New Group")
                acceptText: qsTr("Create", "Create a group or a channel")
            }

            TextField {
                id: nameField
                placeholderText: channel ? qsTr("Channel name") : qsTr("Group name")
                description: channel ? qsTr("Channels are a one-to-many tool for broadcasting your messages to unlimited audiences.") : ''
                acceptableInput: !!text && text.length <= 128
                focus: true

                EnterKey.iconSource: channel ? "image://theme/icon-m-enter-next" : "image://theme/icon-m-enter-accept"
                EnterKey.enabled: acceptableInput
                EnterKey.onClicked:
                    if (channel) descriptionField.focus = true
                    else accept()
            }

            TextSwitch {
                id: forumSwitch
                visible: !channel
                text: qsTr("Topics")
                description: qsTr("The group chat will be divided into topics created by admins and users.")
            }

            TextField {
                id: descriptionField
                visible: channel
                placeholderText: qsTr("Description")
                acceptableInput: text.length <= 255

                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.enabled: canAccept
                EnterKey.onClicked: accept()
            }
        }
    }
}
