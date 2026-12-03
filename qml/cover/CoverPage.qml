//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import io.yaqtlib 1.0
import "../components"
import "../js/functions.js" as Functions

CoverBackground {
    id: coverPage

    readonly property bool authenticated: tdLibWrapper.authorizationState === TDLibAPI.AuthorizationReady

    // additionally cache for performance
    readonly property int unreadMessageCount: chatListModel.unreadMessageCount
    readonly property int unreadChatCount: chatListModel.unreadChatCount

    CoverBackgroundImage {}

    Column {
        anchors.fill: parent
        anchors.margins: Theme.paddingLarge
        spacing: Theme.paddingMedium
        visible: coverPage.authenticated
        Row {
            width: parent.width
            spacing: Theme.paddingMedium
            Text {
                id: unreadMessagesCountText
                font.pixelSize: Theme.fontSizeHuge
                color: Theme.primaryColor
                text: Functions.getShortenedCount(unreadMessageCount)
            }
            Label {
                text: qsTr("unread messages", "Keep short if possible", unreadMessageCount)
                font.pixelSize: Theme.fontSizeExtraSmall
                width: parent.width - unreadMessagesCountText.width - Theme.paddingMedium
                wrapMode: Text.Wrap
                anchors.verticalCenter: unreadMessagesCountText.verticalCenter
                maximumLineCount: 2
                truncationMode: TruncationMode.Fade
            }
        }

        Row {
            width: parent.width
            spacing: Theme.paddingMedium
            visible: unreadMessageCount > 1 || unreadChatCount > 1 || (unreadChatCount == 1 && unreadMessageCount == 0)
            Text {
                id: inText
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.primaryColor
                text: qsTr("in")
                anchors.verticalCenter: unreadChatsCountText.verticalCenter
            }
            Text {
                id: unreadChatsCountText
                font.pixelSize: Theme.fontSizeHuge
                color: Theme.primaryColor
                text: Functions.getShortenedCount(unreadChatCount)
            }
            Text {
                text: qsTr("chats", "", unreadChatCount)
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.primaryColor
                width: parent.width - unreadChatsCountText.width - inText.width - ( 2 * Theme.paddingMedium )
                wrapMode: Text.Wrap
                anchors.verticalCenter: unreadChatsCountText.verticalCenter
            }
        }

        Text {
            id: connectionStateText
            text: tdLibWrapper.connectionStateText || qsTr("Connected")
            font.pixelSize: Theme.fontSizeLarge
            color: Theme.highlightColor
            width: parent.width
            maximumLineCount: 3
            wrapMode: Text.Wrap
        }
    }

    CoverActionList {
        enabled: authenticated
        iconBackground: true
        actions: {
            var result = []
            //if (unreadMessageCount > 0) result.push(readAction)
            result.push(searchAction)
            if (DebugLog.enabled) result.push(debugAction)
            return result
        }
        // TODO: perhaps add search here too (or instead of contacts)
    }

    /*CoverAction {
        id: readAction
        // TODO: draw an icon for this
        iconSource: Qt.resolvedUrl("../images/icon-cover-read-all.svg")
        onTriggered: tdLibWrapper.readChatList()
    }*/
    CoverAction {
        id: searchAction
        iconSource: "image://theme/icon-cover-search"
        onTriggered: {
            if (!pageStack.currentPage || pageStack.currentPage.objectName !== 'searchChatsPage')
                pageStack.push(Qt.resolvedUrl("../pages/SearchChatsPage.qml"))
            appWindow.activate()
        }
    }
    CoverAction {
        id: debugAction
        iconSource: "image://theme/icon-s-developer"
        onTriggered: {
            pageStack.push(Qt.resolvedUrl("../pages/DebugPage.qml"))
            appWindow.activate()
        }
    }
}
