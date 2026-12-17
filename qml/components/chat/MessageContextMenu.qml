//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.0
import Sailfish.Silica 1.0
import io.yaqtlib 1.0
import Yaqt 1.0
import Opal.FancyMenus 1.0
import '..'
import '../../js/functions.js' as Functions

Loader {
    id: contextMenuLoader
    active: false
    asynchronous: true

    property Item listItem
    property MessageData messageData
    property bool hideSelect
    property bool canCopy
    property bool hideTranslate
    property bool canTranslate
    property bool showMessageDate

    readonly property var messageId: messageData.messageId
    readonly property var message: messageData.message
    readonly property var reactions: messageData.reactions

    signal ready
    signal handleExtraContextMenuItems(var properties, var parent)

    function open() {
        contextMenuLoader.sourceComponent = mainContextMenuComponent
        contextMenuLoader.active = true
    }

    function togglePinned() {
        if (message.is_pinned)
            Remorse.popupAction(page, qsTr("Message unpinned"), function() {
                tdLibWrapper.unpinChatMessage(chatId, messageId)
            })
        else tdLibWrapper.pinChatMessage(chatId, messageId)
    }

    function deleteMessage(revoke) {
        Remorse.itemAction(listItem, (revoke || isSavedMessages) ? qsTr("Message deleted") : qsTr("Message deleted only for yourself"), function() {
            tdLibWrapper.deleteMessages(chatId, [messageId], revoke)
        })
    }

    function translate() {
        pageStack.push(Qt.resolvedUrl("../../pages/TranslatePage.qml"), {
                           messageId: messageId,
                           message: message,
                       })
    }

    MessagePropertiesLoader {
        id: propertiesLoader
        chatId: chatPage.chatId
        messageId: contextMenuLoader.messageId
        autoLoad: false

        onLoadedChanged:
            if (loaded) {
                if (properties.can_get_read_date && isOutgoingRead)
                    tdLibWrapper.getMessageReadDate(chatId, messageId)
            }
    }
    property alias messageProperties: propertiesLoader.properties
    readonly property bool canDeleteMessage: !!(messageProperties.can_be_deleted_for_all_users || messageProperties.can_be_deleted_only_for_self)

    property int messageReadDate

    property int reactionsRowSize: Math.min(25, Math.floor(width / Theme.itemSizeSmall))
    property var messageReactions
    property bool reactionsLoading

    readonly property var reactionsModel: messageReactions
                                          ? messageReactions.recent_reactions.concat(messageReactions.top_reactions).concat(messageReactions.popular_reactions)
                                          : []

    function getAvailableReactions() {
        if (reactionsLoading) return

        var rowSize = Math.max(5, reactionsRowSize)
        Debug.log("Obtaining message reactions, row size:", rowSize)
        reactionsLoading = true
        tdLibWrapper.getMessageAvailableReactions(chatId, messageId, rowSize)
    }
    onReactionsRowSizeChanged: // width changed
        if (status == Loader.Loading || status == Loader.Ready)
            getAvailableReactions()

    function loadData() {
        propertiesLoader.load()
        getAvailableReactions()
    }
    function reset() {
        propertiesLoader.reset()
        contextMenuLoader.messageReactions = null
        contextMenuLoader.reactionsLoading = false
        contextMenuLoader.messageReadDate = 0
    }

    Connections {
        target: tdLibWrapper
        onAvailableReactionsReceived:
            if (chatPage.chatId === chatId && contextMenuLoader.messageId === messageId) {
                Debug.log("Message reactions received")
                contextMenuLoader.reactionsLoading = false
                if (unavailabilityReason !== TDLibAPI.None) {
                    Debug.log("Reactions are unavailable", unavailabilityReason)
                    contextMenuLoader.messageReactions = null
                    return
                }
                if (reactions.are_tags) { // not supported yet (requires custom emoji reactions)
                    contextMenuLoader.messageReactions = null
                    return
                }

                contextMenuLoader.messageReactions = reactions
            }
        onMessageReadDateReceived:
            if (chatPage.chatId === chatId && contextMenuLoader.messageId === messageId) {
                Debug.log("Message read date received")
                contextMenuLoader.messageReadDate = typeof readDate == 'number' ? readDate : -1
            }
    }

    onStatusChanged: {
        if (status == Loader.Loading || status == Loader.Ready)
            loadData()

        if (status === Loader.Ready)
            ready()
        else if (status != Loader.Loading)
            reset()
    }

    sourceComponent: mainContextMenuComponent

    function toggleReaction(type) {
        if (type['@type'] === 'reactionTypePaid') {
            // TODO
            return
        }

        for (var i = 0; i < reactions.length; i++) {
            var reaction = reactions[i]
            if (JSON.stringify(reaction.type) === JSON.stringify(type)) {
                if (reaction.is_chosen) {
                    // Reaction is already selected
                    tdLibWrapper.removeMessageReaction(chatId, messageId, reaction.type)
                    return
                }
                break
            }
        }
        // Reaction is not yet selected
        tdLibWrapper.addMessageReaction(chatId, messageId, type, true)
    }

    Component {
        id: reactionMenuItemComponent
        BaseRowMenuItem {
            id: reactionMenuItem
            visible: reactionLoader.supported
            //highlight: false

            MessageReaction {
                id: reactionLoader
                anchors.centerIn: parent
                type: modelData.type
                highlighted: reactionMenuItem.down
            }

            onClicked: contextMenuLoader.toggleReaction(modelData.type)
        }
    }

    Component {
        id: mainContextMenuComponent
        FancyContextMenu {
            id: mainContextMenu
            listItem: contextMenuLoader.listItem

            readonly property bool isMessageListViewItemMainContextMenu: true

            onActiveChanged:
                if (active) contextMenuLoader.loadData()
            onClosed: // closed is called at end of animation, and active is set to false at the start
                contextMenuLoader.reset()

            MenuItem {
                visible: messagesView.canJumpToMessage
                text: qsTr("Jump to message")
                onClicked: jumpedTo(messageData.messageIndex, messageId)
            }

            MenuItemLoader {
                visible: !!reactionsModel.length
                sourceComponent: Component {
                    FancyMenuRow {
                        Repeater {
                            id: reactionsRepeater
                            model: reactionsModel.slice(0, reactionsRowSize - moreReactionsMenuItem.visible)
                            delegate: reactionMenuItemComponent
                        }

                        IconRowMenuItem {
                            id: moreReactionsMenuItem
                            visible: reactionsModel && reactionsRowSize < reactionsModel.length
                            icon.source: "image://theme/icon-m-down"
                            onClicked:
                                contextMenuLoader.sourceComponent = reactionsContextMenuComponent
                        }
                    }
                }
            }

            FancyMenuRow {
                // NOTE: In places like this we should generally use `enabled` instead of `visible` so people can rely on spatial memory.
                // NOTE2: When a user selects a message, the finger first goes to the (horizontal) center of the message, so the most used options should be there
                IconRowMenuItem {
                    icon.source: "image://theme/icon-m-select-all"
                    visible: !hideSelect
                    onClicked: messagesView.toggleMessageSelection(message, messageData.messageAlbumMessageIds)
                }
                IconRowMenuItem {
                    icon.source: "image://theme/icon-m-clipboard"
                    visible: canCopy
                    onClicked:
                        Clipboard.text = utilities.getMessageText(
                                            messageData.isAlbum ? utilities.getMainAlbumMessage(messageData.messageAlbumMessages, false) : message,
                                            Utilities.MessageTextDefault, true, false)
                }
                IconRowMenuItem {
                    visible: !!messageProperties.can_be_pinned // FIXME: should we use enabled or visible here? for spatial memory
                    icon.source: "../../../images/icon-m-" + (message.is_pinned ? 'un' : '') + "pin.svg"
                    onClicked: togglePinned()
                }
                IconRowMenuItem {
                    visible: !hideTranslate && appSettings.showTranslateOption
                    enabled: canTranslate
                    icon.source: "image://theme/icon-m-region"
                    onClicked: translate()
                }
            }
            FancyMenuRow {
                checkShort: function (ratio) { return Screen.sizeCategory <= Screen.Large && ratio > 1 }
                IconTextRowMenuItem {
                    visible: !!(messageProperties.can_be_forwarded || messageProperties.can_be_copied || messageProperties.can_be_copied_to_secret_chat)
                    icon.source: "image://theme/icon-m-message-forward"
                    shortText: qsTr("Forward", 'Short version for "Forward Message"')
                    longText: qsTr("Forward Message")
                    onClicked: messageData.forwardMessage(messageProperties.can_be_forwarded, messageProperties.can_be_copied, messageProperties.can_be_copied_to_secret_chat)
                }
                IconTextRowMenuItem {
                    visible: newMessageColumn.show && !!messageProperties.can_be_replied
                    icon.source: "image://theme/icon-m-message-reply"
                    shortText: qsTr("Reply", 'Short version for "Reply to Message"')
                    longText: qsTr("Reply to Message")
                    onClicked: messageData.replyToMessage()
                }
            }
            FancyMenuRow {
                checkShort: function (ratio, size) { return Screen.sizeCategory <= Screen.Large && ratio > 1 }
                IconTextRowMenuItem {
                    visible: canDeleteMessage
                    icon.source: "image://theme/icon-m-delete"
                    shortText: qsTr("Delete", 'Short version for "Delete Message"')
                    longText: qsTr("Delete Message")
                    onClicked:
                        if (messageProperties.can_be_deleted_only_for_self && messageProperties.can_be_deleted_for_all_users)
                            contextMenuLoader.sourceComponent = deleteContextMenuComponent
                        else
                            deleteMessage(!!messageProperties.can_be_deleted_for_all_users)
                }
                IconTextRowMenuItem {
                    visible: newMessageColumn.show && !!messageProperties.can_be_edited
                    icon.source: "image://theme/icon-m-edit"
                    shortText: qsTr("Edit", 'Short version for "Edit Message"')
                    longText: qsTr("Edit Message")
                    onClicked: messageData.editMessage()
                }
            }
            MenuItem {
                visible: !!messageProperties.can_set_fact_check
                text: message.fact_check ? qsTr("Edit fact check") : qsTr("Add fact check")
                onClicked: pageStack.push(editFactCheckDialog)

                Component {
                    id: editFactCheckDialog
                    Dialog {
                        canAccept: factCheckField.acceptableInput
                        onAccepted: tdLibWrapper.setMessageFactCheck(chatId, messageId, {text: factCheckField.text})

                        Column {
                            anchors.fill: parent
                            DialogHeader {}
                            TextField {
                                id: factCheckField
                                label: qsTr("Fact check")
                                acceptableInput: text.length <= tdData.options.fact_check_length_max
                                text: message.fact_check ? tdLibWrapper.getMarkdownText(message.fact_check.text).text : ''
                            }
                        }
                    }
                }
            }

            MenuLabel {
                visible: showMessageDate
                text: Functions.getDateTimeTranslated(message.date)
            }
            MenuLabel {
                property int forwardDate: message.forward_info.date || 0
                visible: !!forwardDate
                text: qsTr("Originally sent %1", "Forwarded message original date").arg(Functions.getDateTimeTimepointRelative(forwardDate))
            }
            MenuLabel {
                visible: !!messageProperties.can_get_read_date && messageData.isOutgoingRead && messageReadDate >= 0
                text: messageReadDate
                      ? qsTr("Read %1", "Message read date").arg(Functions.getDateTimeTimepointRelative(messageReadDate))
                      : qsTr("Loading", "Indicates that the message read date is being loaded")
            }
            MenuLabel {
                visible: !!message.edit_date
                text: qsTr("Edited %1", "Message edit date").arg(Functions.getDateTimeTimepointRelative(myMessage.edit_date))
            }

            FancyMenuItem {
                text: "Copy debug info"
                icon.source: "image://theme/icon-m-diagnostic"
                visible: DebugLog.enabled
                onClicked: Clipboard.text =
                           "Message ID: " + messageId
                           + "\nMessage object:\n" + JSON.stringify(message, null, 2)
                           + "\n\n\nMessage properties:\n" + JSON.stringify(messageProperties, null, 2)
            }

            Component.onCompleted: handleExtraContextMenuItems(messageProperties, _contentColumn)
            Component.onDestruction: handleExtraContextMenuItems({}, null)
        }
    }

    Component {
        id: reactionsContextMenuComponent

        ContextMenu {
            // HACK: disable animation when opening the menu
            height: _contentHeight
            on_DisplayHeightChanged:
                if (_contentHeight == _displayHeight)
                    height = Qt.binding(function() { return _displayHeight })

            SilicaFlickable {
                id: reactionsFlickable
                width: parent.width
                height: Math.min(contentHeight, Theme.itemSizeLarge*3)
                contentHeight: reactionsGrid.height

                Grid {
                    id: reactionsGrid
                    width: parent.width
                    columns: reactionsRowSize

                    Repeater {
                        model: reactionsModel
                        delegate: BackgroundItem {
                            visible: reactionLoader.supported
                            width: parent.width / parent.columns
                            height: Theme.itemSizeSmall

                            MessageReaction {
                                id: reactionLoader
                                anchors.centerIn: parent
                                type: modelData.type
                                highlighted: down
                            }

                            onClicked: {
                                contextMenuLoader.toggleReaction(modelData.type)
                                close()
                            }
                        }
                    }

                    VerticalScrollDecorator { flickable: reactionsFlickable }
                }
            }
        }
    }

    Component {
        id: deleteContextMenuComponent
        ContextMenu {
            MenuItem {
                text: (isPrivateChat || isSecretChat) ? qsTr("Delete for me and %1").arg(getChatTitle(font.pixelSize)) : qsTr("Delete for everyone")
                onClicked: deleteMessage(true)
            }
            MenuItem {
                text: qsTr("Delete just for me")
                onClicked: deleteMessage(false)
            }
        }
    }
}
