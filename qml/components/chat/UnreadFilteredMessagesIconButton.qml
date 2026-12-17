//@ SPDX-FileCopyrightText: 2026-present roundedrectangle
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.0
import Yaqt 1.0

UnreadMessagesIconButton {
    id: root
    property int filter
    property int count
    property bool reversed // old to new

    visible: count > 0
    enabled: !!(messageIds && messageIds.length)

    property var messageIds

    function search(force) {
        if (!count || (!force && messageIds && messageIds.length)) return
        var fromMessageId = messagesView.getBottomMessageId()
        if (!fromMessageId) return
        tdLibWrapper.searchChatMessages(chatId, '', -1, fromMessageId, filter, 10, -9)
    }
    function removeMessage(messageId) {
        if (!messageIds || !messageIds.length) return
        var i = messageIds.indexOf(messageId)
        if (i !== -1)
            messageIds.splice(i, 1)
    }

    Component.onCompleted: search()
    Connections {
        target: tdLibWrapper
        onFoundChatMessagesReceived:
            if (chatId === chatPage.chatId && filter == root.filter && extra === -1) {
                Debug.log("[UnreadFilteredMessagesIconButton] Messages received", filter, messages.length, "total count:", totalCount)
                var ids = messages.map(function (m) { return m.id })
                messageIds = ids
            }
    }
    Connections { // whole unread buttons column is reloaded when messagesView.loading changes
        target: messagesView
        onBottomIndexChanged: search()
    }
    onCountChanged: search()

    onClicked: messagesView.showMessage(messageIds[reversed ? 0 : (messageIds.length - 1)])
}
