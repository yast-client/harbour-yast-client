//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.0
import Yaqt 1.0

TDLibMessageSenderBase {
    function open(chatOptions, replace) {
        if (isChat) {
            var options = chatOptions || {}
            options.chatId = chatId

            var f = replace ? pageStack.replace : pageStack.push // FIXME: why is this needed?
            f(Qt.resolvedUrl("../../pages/ChatPage.qml"), options)
        } else if (isUser)
            tdLibWrapper.createPrivateChat(userId, 'openDirectly')
    }
}