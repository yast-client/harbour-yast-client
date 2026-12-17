//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import io.yaqtlib 1.0
import "../tdlib"

Row {
    width: parent.width
    height: replyColumn.height
    spacing: Theme.paddingSmall

    property var inReplyToMessage
    property bool editable
    property bool inReplyToMessageDeleted // TODO: update the value of this (create TDLibMessage or something with updates handling)
    property real extraColumnPadding

    Rectangle {
        height: parent.height
        width: Theme.paddingSmall
        color: Theme.secondaryHighlightColor
    }

    Column {
        id: replyColumn
        spacing: Theme.paddingSmall
        width: parent.width - Theme.paddingSmall*2 - extraColumnPadding

        Label {
            id: inReplyToUserText

            width: parent.width
            font.pixelSize: Theme.fontSizeExtraSmall
            font.weight: Font.ExtraBold
            maximumLineCount: 1
            truncationMode: TruncationMode.Fade
            textFormat: Text.StyledText
            horizontalAlignment: Text.AlignLeft

            text: !inReplyToMessage || inReplyToMessageDeleted ? qsTr("Unknown") : (inReplyToMessage.sender_id.user_id === tdData.myUserId ? qsTr("You") : utilities.formatMessageSender(inReplyToMessage.sender_id))
        }

        Label {
            id: inReplyToMessageText
            font.pixelSize: Theme.fontSizeExtraSmall
            width: parent.width
            truncationMode: TruncationMode.Fade
            maximumLineCount: 1

            TDLibFormattedText {
                id: contentText
                messageData: inReplyToMessageDeleted ? null : inReplyToMessage
                messageType: Utilities.MessageTextSimple
                emojiSize: inReplyToMessageText.font.pixelSize
            }
            text: inReplyToMessageDeleted ? ('<i>' + qsTr("This message was deleted") + '</i>') : contentText.text
            textFormat: contentText.textFormat
            linkColor: palette.highlightColor
            onLinkActivated: if (!contentText.openTextUrl(link)) messagesView.handleLink(link)
        }
    }
}
