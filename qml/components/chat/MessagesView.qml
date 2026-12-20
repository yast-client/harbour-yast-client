//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.0
import Sailfish.Silica 1.0
import QtGraphicalEffects 1.0
import io.yaqtlib 1.0
import Yaqt 1.0
import ".."
import "../../js/twemoji.js" as Emoji
import "../../js/functions.js" as Functions

Column {
    id: messagesView

    property var messagesModel: chatManager.model
    property var topicId
    readonly property bool isForumTopic: !!topicId && topicId['@type'] === 'messageTopicForum'
    property string forumTopicName
    property var messageableInformation: chatInformation
    property int messageSource: TDLibAPI.MessageSourceAuto
    property var draftMessage: messageableInformation.draft_message
    property bool readable: true
    property bool showPinnedMessage: !experimentalSettings.disablePinnedMessages && readable
    property bool preloaded: !readable
    property bool canJumpToMessage: !readable

    property bool forceViewPlaceholder

    property var selectedMessages: []
    readonly property bool isSelecting: selectedMessages.length > 0
    readonly property bool containsSponsoredMessages: !!(messagesModel && messagesModel.containsSponsoredMessages)
    property var messageIdToScrollTo
    property int unreadCount: readable ? messageableInformation.unread_count : 0
    property int unreadMentionCount: readable ? messageableInformation.unread_mention_count : 0
    property int unreadReactionCount: readable ? messageableInformation.unread_reaction_count : 0
    property int unreadPollVoteCount: readable ? messageableInformation.unread_poll_vote_count : 0
    property bool isPrepared
    property bool isActive: true // FIXME: (maybe) see if this can be done better

    property alias chatView: chatView
    property alias newMessageColumn: newMessageColumn
    property alias newMessageInReplyToRow: newMessageColumn.newMessageInReplyToRow
    property alias knownUsersRepeater: newMessageColumn.knownUsersRepeater
    property alias attachmentPreviewRow: newMessageColumn.attachmentPreviewRow
    property alias newMessageTextField: newMessageColumn.newMessageTextField
    property alias attachmentOptionsFlickable: newMessageColumn.attachmentOptionsFlickable
    property alias stickerPickerLoader: stickerPickerLoader
    property alias allowedOrientations: newMessageColumn.allowedOrientations
    property alias viewPlaceholder: viewPlaceholder
    property alias chatProxyModel: chatProxyModel

    property bool overlayActive: stickerPickerLoader.active || voiceNoteOverlayLoader.active || stickerSetOverlayLoader.active
    property bool loading: !messagesModel || messagesModel.loading
    property int topIndex: -1
    property int bottomIndex: -1

    signal navigatedTo(int targetIndex)

    signal jumpedTo(int index, var messageId)

    function log() {
        var a = Array.prototype.slice.call(arguments)
        a.splice(0,0,'[MessagesView] '+chatId)
        Debug.log.apply(console, a)
    }

    function sendMessage() {
        // TODO: in other places where we use TDLibWrapper send message functions, correctly specify topic ID

        newMessageTextField.commitIfNeeded()

        if (newMessageColumn.editMessageId !== "0")
            (newMessageColumn.editIsCaption ? tdLibWrapper.editMessageCaption : tdLibWrapper.editMessageText)
                    (chatId, newMessageColumn.editMessageId, newMessageTextField.text)
        else {
            if (attachmentPreviewRow.visible) {
                function sendFile(contentType, content) {
                    content['@type'] = contentType
                    content.caption = {text: newMessageTextField.text}

                    tdLibWrapper.sendMessage(chatId, newMessageColumn.replyToMessageId, topicId, content)
                }

                if (attachmentPreviewRow.isLocation)
                    tdLibWrapper.sendLocationMessage(chatId, attachmentPreviewRow.locationData.latitude, attachmentPreviewRow.locationData.longitude, attachmentPreviewRow.locationData.horizontalAccuracy, newMessageColumn.replyToMessageId, topicId)
                else if (attachmentPreviewRow.isVoiceNote)
                    sendFile('inputMessageVoiceNote', {voice_note: {
                        voice_note: tdLibWrapper.getInputFileLocal(voiceNoteRecorder.voiceNotePath),
                        duration: voiceNoteRecorder.voiceNoteDuration
                    }})
                else {
                    var inputFile = tdLibWrapper.getInputFileLocal(attachmentPreviewRow.fileProperties.filePath)

                    if (attachmentPreviewRow.isPicture)
                        sendFile('inputMessagePhoto', {
                            photo: {'@type': 'inputPhoto', photo: inputFile}
                        })
                    else if (attachmentPreviewRow.isVideo)
                        sendFile('inputMessageVideo', {
                            video: {'@type': 'inputVideo', video: inputFile}
                        })
                    else if (attachmentPreviewRow.isDocument)
                        sendFile('inputMessageDocument', {
                            document: {'@type': 'inputDocument', document: inputFile}
                        })
                }

                messagesView.clearAttachmentPreviewRow()
            } else if (chatPage.hasSendPrivilege('can_send_other_messages') && tdData.isDiceEmoji(newMessageTextField.text))
                tdLibWrapper.sendDiceMessage(chatId, newMessageTextField.text, newMessageColumn.replyToMessageId, topicId, true)
            else
                tdLibWrapper.sendTextMessage(chatId, newMessageTextField.text, newMessageColumn.replyToMessageId, topicId, true)

            if (appSettings.focusTextAreaAfterSend)
                lostFocusTimer.start()
        }
        newMessageInReplyToRow.inReplyToMessage = null
        newMessageColumn.editMessageId = "0"
        newMessageColumn.editIsCaption = false
        utilities.stopGeoLocationUpdates()
    }

    function setMessageText(text, doSend) {
        if(doSend)
            tdLibWrapper.sendTextMessage(chatId, text, 0, topicId)
        else {
            newMessageTextField.text = text
            newMessageTextField.cursorPosition = text.length
            lostFocusTimer.start()
        }
    }

    function getInternalLinkType(url, skipConfirmation) {
        tdLibWrapper.getInternalLinkType(url, skipConfirmation, chatPage.useLinkPreviews)
    }
    function handleLink(url, skipConfirmation) {
        // unlike getInternalLinkType, handles custom links from utilities.enhanceMessageText (like userId://)
        utilities.handleLink(url, chatId, topicId, skipConfirmation, chatPage.useLinkPreviews)
    }

    function tryShowMessageToScrollTo() {
        var index = messagesModel.getMessageIndex(messageIdToScrollTo)
        var proxyIndex = chatProxyModel.mapRowFromSource(index, -1)
        log("Trying to show message ID to scroll to", messageIdToScrollTo, index, proxyIndex)
        if (proxyIndex === -1)
            return false

        messageIdToScrollTo = 0
        chatView.scrollToIndex(proxyIndex)
        navigatedTo(proxyIndex)
        return true
    }

    function showMessage(messageId) {
        // Means we tapped a quoted message and had to load it.
        messageIdToScrollTo = messageId
        if (messageIdToScrollTo && !tryShowMessageToScrollTo())
            messagesModel.loadHistoryForMessage(messageIdToScrollTo)
    }

    function clearAttachmentPreviewRow() {
        attachmentPreviewRow.isPicture = false
        attachmentPreviewRow.isVideo = false
        attachmentPreviewRow.isDocument = false
        attachmentPreviewRow.isVoiceNote = false
        attachmentPreviewRow.isLocation = false
        attachmentPreviewRow.fileProperties = null
        attachmentPreviewRow.locationData = null
        attachmentPreviewRow.attachmentDescription = ""
        utilities.stopGeoLocationUpdates()
    }

    function prepareView() {
        if (isPrepared) return
        isPrepared = true

        log("Preparing view")
        if (draftMessage) {
            if (draftMessage.content && draftMessage.content['@type'] === 'draftMessageContentText')
                newMessageTextField.text = tdLibWrapper.getMarkdownText(draftMessage.content.text).text
            if (draftMessage.reply_to_message_id)
                tdLibWrapper.getMessage(chatId, draftMessage.reply_to_message_id)
        }
    }

    onIsActiveChanged: {
        log("Active changed", isActive)
        if (isActive) {
            notificationManager.activeChatId = chatId
            notificationManager.activeTopicId = topicId || {}
        } else {
            if (notificationManager.activeChatId === chatId
                    && JSON.stringify(notificationManager.activeTopicId) == JSON.stringify(topicId || {}))
                notificationManager.activeChatId = 0
        }
    }

    states: [
        State {
            name: "selectMessages"
            when: isSelecting
            PropertyChanges {
                target: chatNameText
                text: qsTr("Select Messages")
            }
            PropertyChanges {
                target: chatStatusText
                text: qsTr("%Ln messages selected", "number of messages selected", messagesView.selectedMessages.length)
            }
            PropertyChanges {
                target: newMessageTextField
                focus: false
            }
        }
    ]

    function deselectMessage(message) {
        for (var i = 0; i < selectedMessages.length; i++) {
            if(selectedMessages[i].id === message.id) {
                delete selectedMessages[i].properties
                selectedMessages.splice(i, 1)
                return true
            }
        }
        return false
    }
    function selectMessage(message) {
        message.properties = {}
        selectedMessages.push(message)
        tdLibWrapper.getMessageProperties(message.chat_id, message.id)
    }

    function toggleSingleMessageSelection(message) {
        if (deselectMessage(message)) {
            selectedMessagesChanged()
            return
        }

        selectMessage(message)
        selectedMessagesChanged()
    }
    function toggleMultipleMessagesSelection(messages) {
        var i;
        if (messages.every(function(m) {
            return selectedMessages.some(function(selectedMessage) {
                return selectedMessage.id === m.id
            })
        })) {
            for (i=0; i < messages.length; i++)
                deselectMessage(messages[i])
            selectedMessagesChanged()
            return
        }

        for (i=0; i < messages.length; i++)
            selectMessage(messages[i]);
        selectedMessagesChanged()
    }

    function toggleMessageSelection(message, albumMessageIds) {
        if (!albumMessageIds || message.media_album_id === '0' || albumMessageIds.length <= 1)
            toggleSingleMessageSelection(message)
        else {
            var albumMessages = [message]
            messagesModel.getMessagesForAlbum(message.media_album_id, 1).forEach(function(m) { albumMessages.push(m) })
            toggleMultipleMessagesSelection(albumMessages)
        }
    }

    function forwardMessages(fromChatId, messageIds, sendCopy, removeCaption) {
        forwardMessagesTimer.fromChatId = fromChatId
        forwardMessagesTimer.messageIds = messageIds
        forwardMessagesTimer.sendCopy = sendCopy
        forwardMessagesTimer.removeCaption = removeCaption
        forwardMessagesTimer.start()
    }

    function sendMessageContent(inputContent) {
        sendMessageContentTimer.content = inputContent
        sendMessageContentTimer.start()
    }

    function getBottomMessageId() {
        // Use a function instead of a binding so this wouldn't be calculated when not needed
        if (loading) return 0
        return messagesModel.getMessageId(chatProxyModel.mapRowFromSource(messagesView.bottomIndex, -1)) || 0
    }

    Connections {
        target: tdLibWrapper
        onMessagePropertiesReceived: {
            for (var i = 0; i < selectedMessages.length; i++) {
                if (selectedMessages[i].id === messageId) {
                    selectedMessages[i].properties = messageProperties
                    selectedMessagesChanged()
                    break
                }
            }
        }
    }

    Connections {
        target: messagesModel
        ignoreUnknownSignals: true
        onMessagesReceived: {
            var originalScrollPosition = messagesModel.calculateScrollPosition()
            var scrollPosition = chatProxyModel.mapRowFromSource(originalScrollPosition, -1)
            log("Messages received, from incremental update:", fromIncrementalUpdate, ", view has", chatView.count, "messages, possibly need to scroll to", scrollPosition, "("+originalScrollPosition+")")

            if (!fromIncrementalUpdate || (!chatPage.isInitialized && scrollPosition > -1))
                chatView.scrollToIndex(scrollPosition)

            if (!fromIncrementalUpdate && chatHeader.visible && scrollPosition >= (chatView.count - 10)) {
                log("Not far from the end, loading more future...")
                chatView.inCooldown = true
                messagesModel.loadMoreFuture()
            }

            if (chatView.height > chatView.contentHeight) {
                log("Chat content quite small, viewing all messages")
                tdLibWrapper.viewMessages(chatId, messagesModel.getAllMessageIds(), false, messageSource)
            } else if (fromIncrementalUpdate && messagesView.messageIdToScrollTo)
                tryShowMessageToScrollTo()

            chatViewCooldownTimer.restart()
            delayedScrollPositionTimer.restart()

            /*
            // Double-tap for reactions is currently disabled, let's see if we'll ever need it again
            if (!fromIncrementalUpdate) {
                var remainingDoubleTapHints = hintsConfig.remainingDoubleTapHints;
                log("Remaining double tap hints: " + remainingDoubleTapHints);
                if (remainingDoubleTapHints > 0) {
                    doubleTapHintTimer.start();
                    tapHint.visible = true;
                    tapHintLabel.visible = true;
                    hintsConfig.remainingDoubleTapHints = remainingDoubleTapHints - 1;
                }
            }
             */

        }
        onNewMessageReceived:
            if ((chatView.manuallyScrolledToBottom && Qt.application.state === Qt.ApplicationActive) || (message.is_outgoing && !message.is_channel_post)) {
                log("Own message received or was scrolled to bottom, scrolling down to see it...")
                chatView.scrollToIndex(chatView.count - 1)
            }
    }

    Connections {
        target: tdLibWrapper
        onMessageReceived: {
            if (draftMessage && chatId === chatPage.chatId && messageId === draftMessage.reply_to_message_id)
                newMessageInReplyToRow.inReplyToMessage = message
            log("Received message ID:", messageId)
        }
    }

    Component.onCompleted: {
        log("Initializing")
        chatView.currentIndex = -1

        if (preloaded) {
            var originalScrollPosition = messagesModel.calculateScrollPosition()
            var scrollPosition = chatProxyModel.mapRowFromSource(originalScrollPosition, -1)
            log("Preloaded model, scrolling to", scrollPosition, "("+originalScrollPosition+")")

            if (scrollPosition > -1)
                chatView.scrollToIndex(scrollPosition)
        }
    }

    Component.onDestruction: {
        if (chatPage.canSendMessages && !chatPage.isDeletedUser)
            tdLibWrapper.setChatDraftMessage(chatId, messagesView.newMessageColumn.replyToMessageId, newMessageTextField.text, topicId)
        chatActionTimer.stop()
        utilities.stopGeoLocationUpdates()

        notificationManager.activeChatId = 0
    }

    onLoadingChanged: if (!loading) delayedScrollPositionTimer.restart()

    onUnreadCountChanged: chatView.handleScrollPositionChanged()
    onUnreadMentionCountChanged: chatView.handleScrollPositionChanged()
    onUnreadReactionCountChanged: chatView.handleScrollPositionChanged()
    onUnreadPollVoteCountChanged: chatView.handleScrollPositionChanged()

    Timer {
        id: forwardMessagesTimer
        interval: 200

        property string fromChatId
        property var messageIds
        property bool sendCopy
        property bool removeCaption

        onTriggered:
            if (loading) restart()
            else
                tdLibWrapper.forwardMessages(chatId, fromChatId, messageIds, topicId, sendCopy, removeCaption)
    }

    Timer {
        id: sendMessageContentTimer
        interval: 200
        property var content
        onTriggered:
            if (loading) restart()
            else tdLibWrapper.sendMessage(chatId, 0, topicId, content)
    }

    Timer {
        id: lostFocusTimer
        interval: 200
        running: false
        repeat: false
        onTriggered:
            newMessageTextField.forceActiveFocus()
    }

    Timer {
        id: viewMessageTimer
        // Use a 0 interval timer instead of a regular function so that it will get triggered once everything is initialized
        interval: 0

        onTriggered: {
            if (!readable || loading) return
            log("Viewing messages, last read inbox message ID", messagesModel.lastReadInboxMessageId, "unread count", unreadCount, "from index", topIndex, "to", bottomIndex)
            var messageIds = []
            for (var i = topIndex; i <= bottomIndex; i++) {
                var modelIndex = chatProxyModel.mapRowToSource(i)
                if (modelIndex < 0) continue

                var message = messagesModel.getMessage(modelIndex)
                var albumId = message.media_album_id
                if (albumId !== '0')
                    messageIds = messageIds.concat(messagesModel.getMessageIdsForAlbum(albumId))
                else
                    messageIds.push(message.id)
            }

            log("Messages to view", JSON.stringify(messageIds))
            tdLibWrapper.viewMessages(chatId, messageIds, false, messageSource)
        }
    }

    Loader {
        id: pinnedMessageLoader
        width: parent.width
        active: showPinnedMessage
        source: Qt.resolvedUrl('PinnedMessageItem.qml')

        Connections {
            target: item
            ignoreUnknownSignals: true
            onHide: pinnedMessageLoader.active = false
        }
    }

    Item {
        id: chatViewItem
        width: parent.width
        height: parent.height - pinnedMessageLoader.height - newMessageColumn.height - selectedMessagesActions.height

        property int previousHeight

        Component.onCompleted: previousHeight = height

        onHeightChanged: {
            if (previousHeight > height) {
                var deltaHeight = previousHeight - height
                chatView.contentY = chatView.contentY + deltaHeight
            } else
                chatView.handleScrollPositionChanged()
            previousHeight = height
        }

        Timer {
            id: chatViewCooldownTimer
            interval: 2000
            onTriggered: {
                log("Cooldown completed...")
                chatView.inCooldown = false

                chatView.handleScrollPositionChanged()
            }
        }

        Timer {
            id: delayedScrollPositionTimer
            interval: 200
            onTriggered: chatView.handleScrollPositionChanged()
        }

        Loader {
            asynchronous: true
            active: chatView.blurred
            anchors.fill: chatView
            sourceComponent: Component {
                FastBlur {
                    source: chatView
                    radius: Theme.paddingLarge
                }
            }
        }

        SilicaListView {
            id: chatView

            visible: !blurred
            property bool blurred: stickerPickerLoader.item || voiceNoteOverlayLoader.item || inlineQuery.hasOverlay || stickerSetOverlayLoader.item

            anchors.fill: parent
            opacity: loading ? 0 : 1
            Behavior on opacity { FadeAnimator {} }
            clip: true
            highlightMoveDuration: 0
            highlightResizeDuration: 0
            property int lastReadSentIndex: -1
            property bool inCooldown: false
            property bool manuallyScrolledToBottom
            property QtObject precalculatedValues: QtObject {
                readonly property var page: chatPage
                readonly property bool showUserInfo: page.isBasicGroup || (page.isSupergroup && (!page.isChannel || chatGroupInformation.show_message_sender))
                readonly property real profileThumbnailDimensions: showUserInfo ? Theme.itemSizeSmall : 0
                readonly property real pageMarginDouble: 2 * Theme.horizontalPageMargin
                readonly property real paddingMediumDouble: 2 * Theme.paddingMedium
                readonly property real entryWidth: chatView.width - pageMarginDouble
                readonly property real textItemWidthBase: entryWidth - Theme.paddingSmall
                readonly property real backgroundWidthDifference: page.isChannel ? 0 : -pageMarginDouble
                readonly property real textColumnWidthDifference: backgroundWidthDifference - Theme.horizontalPageMargin
                readonly property real messageInReplyToHeight: Theme.fontSizeExtraSmall * 2.571428571 + Theme.paddingSmall
                readonly property real webPagePreviewHeight: 5*Theme.fontSizeExtraSmall + 6*Theme.paddingSmall
                readonly property real webPagePreviewHeightLarge: 9*Theme.fontSizeExtraSmall + 10*Theme.paddingSmall
                readonly property bool pageIsSelecting: messagesView.isSelecting
            }

            function updateTopBottomIndex() {
                var prevTop = topIndex, prevBottom = bottomIndex
                topIndex = indexAt(contentX, contentY)
                // TODO/TBD: should we use the last message if the chat content is too small?
                bottomIndex = indexAt(contentX, contentY + height - Theme.horizontalPageMargin)
                return prevTop != topIndex || prevBottom != bottomIndex
            }

            function handleScrollPositionChanged(unforce) {
                var updated = updateTopBottomIndex()
                manuallyScrolledToBottom = chatView.atYEnd
                if (!unforce || updated) {
                    log("Current position: ", chatView.contentY)
                    log("Contains sponsored messages?", containsSponsoredMessages)
                    //                      FIXME this is kinda wrong
                    if (bottomIndex >= 0 && (unreadCount || unreadMentionCount || unreadReactionCount || unreadPollVoteCount || containsSponsoredMessages))
                        viewMessageTimer.restart()
                }
            }

            function scrollToIndex(index, mode) {
                log("Scrolling to index", index, "with mode", mode)
                if (index > 0 && index < chatView.count) {
                    positionViewAtIndex(index, (mode === undefined) ? ListView.Contain : mode)
                    if (index === chatView.count - 1) {
                        manuallyScrolledToBottom = true
                        if (!chatView.atYEnd)
                            chatView.positionViewAtEnd()
                    }
                }
            }

            onContentYChanged:
                if (!loading && !chatView.inCooldown) {
                    handleScrollPositionChanged(true)

                    // check for startReached/endReached here so inCooldown won't be true forever
                    if (!messagesModel.startReached && chatView.indexAt(chatView.contentX, chatView.contentY) < 10) {
                        log("Trying to get older history items...")
                        chatView.inCooldown = true
                        messagesModel.loadMoreHistory()
                    } else if (!messagesModel.endReached && chatHeader.visible && chatView.indexAt(chatView.contentX, chatView.contentY) > ( count - 10)) {
                        log("Trying to get newer history items...")
                        chatView.inCooldown = true
                        messagesModel.loadMoreFuture()
                        // NOTE: it might be needed to call loadMoreFuture() but without the check for endReached inside it
                        // (so, forcefully, and without checking for endReached here in JS),
                        // because sometimes tdlib might not return complete end
                        // this was the previous behavior before endReached and startReached values were introduced
                    }
                }

            onMovementEnded: handleScrollPositionChanged()

            onQuickScrollAnimatingChanged:
                if (!quickScrollAnimating) {
                    handleScrollPositionChanged()
                    if(atYEnd) { // handle some false guesses from quick scroll
                        chatView.scrollToIndex(chatView.count - 2)
                        chatView.scrollToIndex(chatView.count - 1)
                    }
                }

            BoolFilterModel {
                id: chatProxyModel
                sourceModel: messagesModel
                filterRoleName: "album_entry_filter"
                filterValue: false
            }
            model: chatProxyModel

            header: Component {
                Loader {
                    active: !!chatPage.botInformation && chatPage.botInformation.description.length > 0
                    asynchronous: true
                    width: chatView.width
                    sourceComponent: Component {
                        Label {
                            id: botInfoLabel
                            topPadding: Theme.paddingLarge
                            bottomPadding: Theme.paddingLarge
                            leftPadding: Theme.horizontalPageMargin
                            rightPadding: Theme.horizontalPageMargin
                            text: Emoji.emojify(chatPage.botInformation.description, font.pixelSize)
                            font.pixelSize: Theme.fontSizeSmall
                            color: palette.highlightColor
                            wrapMode: Text.Wrap
                            textFormat: Text.StyledText
                            horizontalAlignment: Text.AlignHCenter
                            onLinkActivated: handleLink(link)
                            linkColor: palette.primaryColor
                            visible: (text !== "")
                        }
                    }
                }
            }

            function getContentComponentHeight(contentType, content, parentWidth, albumEntries) {
                var unit
                switch(contentType) {
                case "messageAnimation":
                    return Functions.getVideoHeight(parentWidth, content.animation)
                case "messageAudio":
                case "messageVoiceNote":
                case "messageDocument":
                    return Theme.itemSizeLarge * (albumEntries + 1)
                case "messageGame":
                    return parentWidth * 0.66666666 + Theme.itemSizeLarge // 2 / 3;
                case "messageLocation":
                case "messageVenue":
                    return parentWidth * 0.66666666 // 2 / 3;
                case "messagePhoto":
                    if(albumEntries > 0) {
                        unit = (parentWidth * 0.66666666)
                        return (albumEntries % 2 !== 0 ? unit * 0.75 : 0) + unit * albumEntries * 0.25
                    }
                    var biggest = utilities.findBiggestPhotoSize(content.photo.sizes)
                    var aspectRatio = biggest.width/biggest.height
                    return Math.max(Theme.itemSizeExtraSmall, Math.min(parentWidth * 0.66666666, parentWidth / aspectRatio))
                case "messagePoll":
                    return Theme.itemSizeSmall * (4 + content.poll.options)
                case "messageSticker":
                    return Theme.itemSizeLarge*3 * (content.sticker.height / content.sticker.width)
                case "messageAnimatedEmoji":
                    return Theme.itemSizeExtraLarge * (content.animated_emoji.sticker.height / content.animated_emoji.sticker.width)
                case "messageDice":
                case "messageStakeDice":
                    var diceStickers = content.final_state || content.initial_state
                    var sticker = diceStickers['@type'] === 'diceStickersSlotMachine'
                            ? diceStickers.background
                            : diceStickers.sticker

                    return Theme.itemSizeExtraLarge * (sticker.height / sticker.width)
                case "messageVideo":
                    if(albumEntries > 0) {
                        unit = (parentWidth * 0.66666666)
                        return (albumEntries % 2 !== 0 ? unit * 0.75 : 0) + unit * albumEntries * 0.25
                    }
                    return Functions.getVideoHeight(parentWidth, content.video)
                case "messageVideoNote":
                    return parentWidth
                case 'messageCall':
                case 'messageGroupCall':
                    return Theme.itemSizeMedium
                case 'messageContact':
                    return Theme.itemSizeMedium
                }
            }

            readonly property var fullWidthWidescreenContentMessages: [
                "messageDocument",
                "messageAudio",
                "messagePoll",
                "messageVoiceNote",
            ]
            readonly property var albumMessages: [
                'messagePhoto',
                'messageVideo',
                'messageDocument',
                'messageAudio',
            ]
            readonly property var contentAboveMediaByDefaultMessages: [
                'messagePoll',
                'messageVenue'
            ]

            delegate: Loader {
                id: messageLoader
                width: chatView.width
                sourceComponent: utilities.messageContentIsService(model.content_type)
                                    ? messageListViewItemSimpleComponent
                                    : messageListViewItemComponent

                function replyToMessage() {
                    newMessageInReplyToRow.inReplyToMessage = model.display
                    newMessageTextField.focus = true
                }
                function editMessage() {
                    newMessageColumn.editMessageId = model.message_id
                    newMessageColumn.editIsCaption = !!model.display && !!model.display.content && !!model.display.content.caption
                    newMessageTextField.text = tdLibWrapper.getMarkdownText(utilities.getMessageContentFormattedText(model.display.content)).text
                    newMessageTextField.cursorPosition = newMessageTextField.text.length
                    newMessageTextField.focus = true
                }

                property MessageData messageData: MessageData {
                    message: model.display
                    messageId: model.message_id
                    isSponsored: model.is_sponsored
                    messageIndex: chatProxyModel.mapRowToSource(originalIndex)
                    messageAlbumMessageIds: model.album_message_ids
                    messageAlbumMessages: model.album_messages
                    messageViewCount: model.view_count
                    reactions: model.reactions
                    generatedContentUnread: model.generated_content_unread
                    isFirstInSequence: model.is_first_in_sequence
                    isLastInSequence: model.is_last_in_sequence

                    readonly property int originalIndex: model.index
                    onOriginalIndexChanged: messageIndexTimer.start()
                    readonly property var _messageIndexTimer: Timer {
                        // FIXME: find a better way to fix this
                        id: messageIndexTimer
                        interval: 0
                        onTriggered: messageData.messageIndex = Qt.binding(function() { return chatProxyModel.mapRowToSource(messageData.originalIndex) })
                    }

                    onReplyToMessage: messageLoader.replyToMessage()
                    onEditMessage: messageLoader.editMessage()
                    onForwardMessage: startForwardingMessages([message], canForward, canCopy, canCopyToSecretChat)
                }

                Component {
                    id: messageListViewItemComponent
                    MessageListViewItem {
                        precalculatedValues: chatView.precalculatedValues
                        messageData: messageLoader.messageData
                        hasContentComponent: !!myMessage.content && model.content_type !== 'messageText' && !utilities.messageContentIsService(model.content_type)
                        fullWidthWidescreenContent: !!myMessage.content && chatView.fullWidthWidescreenContentMessages.indexOf(model.content_type) > -1
                        contentAboveMedia: !!myMessage.content && chatView.contentAboveMediaByDefaultMessages.indexOf(model.content_type) > -1

                        // TODO: when a delegate's height changes, the view should be moved up
                        // this can be achieved by setting verticalLayoutDirection to ListView.BottomToTop (not feasible here) or by using some hack
                        // perhaps monitor contentHeight change of each delegate and reflect its changes on the view's contentY?
                    }
                }
                Component {
                    id: messageListViewItemSimpleComponent
                    MessageListViewItemSimple {
                        precalculatedValues: chatView.precalculatedValues
                        messageData: messageLoader.messageData
                    }
                }
            }

            VerticalScrollDecorator { flickable: chatView }

            ViewPlaceholder {
                id: viewPlaceholder
                enabled: forceViewPlaceholder || (chatView.count === 0 && !(chatPage.botInformation && chatPage.botInformation.description.length > 0))
                text: (chatPage.isSecretChat && !chatPage.isSecretChatReady) ? qsTr("Waiting for %1 to come online…").arg(chatPage.getChatTitle(Theme.fontSizeExtraLarge))
                                                                             : searchInChatItem.visible ? qsTr("No results", "No messages search results found") : qsTr("This chat is empty")
                hintText: (chatPage.isSecretChat && !chatPage.isSecretChatReady) ? qsTr("The other user must come online for the secret chat to be created.") : ''
            }
        }

        BusyLabel {
            Behavior on opacity { FadeAnimator {} }
            anchors.centerIn: parent
            text: qsTr("Loading messages")
            running: loading
        }

        // TODO: ideally this (or, probably, only the button for going to bottom without any unread messages) should integrate with quick scroll somehow
        Loader {
            id: unreadButtonsLoader
            anchors {
                right: parent.right
                rightMargin: Theme.paddingMedium
                bottom: parent.bottom
                bottomMargin: Theme.paddingMedium
            }

            property bool haveUnreadMessages: !loading && (unreadCount > 0 || (!messagesModel.endReached && chatView.count > 0))
            active: readable && !loading && chatHeader.visible && !messagesModel.searchQuery
                        && !!(haveUnreadMessages || unreadMentionCount || unreadReactionCount || unreadPollVoteCount)

            sourceComponent: Component {
                Column {
                    spacing: Theme.paddingMedium

                    UnreadFilteredMessagesIconButton {
                        id: unreadPollVotesButton
                        icon.source: "image://theme/icon-m-question"
                        filter: TDLibAPI.SearchMessagesFilterUnreadPollVote
                        count: unreadPollVoteCount
                        Connections {
                            target: tdLibWrapper
                            onMessageContainsUnreadPollVotesUpdated:
                                if (chatId === chatPage.chatId)
                                    unreadPollVotesButton.removeMessage(messageId)
                        }
                    }

                    UnreadFilteredMessagesIconButton {
                        id: unreadReactionsButton
                        icon.source: "image://theme/icon-m-favorite"
                        filter: TDLibAPI.SearchMessagesFilterUnreadReaction
                        count: unreadReactionCount
                        Connections {
                            target: tdLibWrapper
                            onMessageUnreadReactionsUpdated:
                                if (chatId === chatPage.chatId && !unreadReactions.length)
                                    unreadPollVotesButton.removeMessage(messageId)
                        }
                    }

                    UnreadFilteredMessagesIconButton {
                        id: unreadMentionsButton
                        icon.source: Qt.resolvedUrl("../../../images/icon-m-mention.svg")
                        filter: TDLibAPI.SearchMessagesFilterUnreadMention
                        count: unreadMentionCount
                        reversed: true
                        Connections {
                            target: tdLibWrapper
                            onMessageMentionRead:
                                if (chatId === chatPage.chatId)
                                    unreadPollVotesButton.removeMessage(messageId)
                        }
                    }

                    UnreadMessagesIconButton {
                        visible: unreadButtonsLoader.haveUnreadMessages

                        Text {
                            visible: unreadCount > 0
                            font.pixelSize: Theme.fontSizeMedium
                            font.bold: true
                            color: parent.highlighted ? palette.highlightColor : palette.primaryColor
                            anchors.centerIn: parent
                            text: Functions.formatUnreadCount(unreadCount)
                        }
                        icon {
                            visible: !unreadCount
                            source: "image://theme/icon-m-page-down"
                        }

                        onClicked: {
                            // probably not ideal
                            var lastReadIndex = chatProxyModel.mapRowFromSource(messagesModel.lastReadInboxMessageIndex, -1)
                            log("Scrolling to the bottom lastReadIndex:", lastReadIndex)
                            if (lastReadIndex > -1) {
                                if (chatView.indexAt(chatView.contentX, chatView.contentY) >= lastReadIndex - 2
                                        || chatView.indexAt(chatView.contentX + chatView.contentWidth, chatView.contentY + chatView.contentHeight) >= lastReadIndex - 2)
                                    if (messagesModel.endReached) chatView.scrollToBottom()
                                    else messagesModel.loadEnd(true)
                                else chatView.scrollToIndex(Math.min(lastReadIndex + 1, chatView.count))
                            } else
                                messagesModel.loadEnd()
                        }
                    }
                }
            }
        }

        Timer {
            id: chatActionTimer
            property int action
            triggeredOnStart: true
            interval: 5000 // from https://core.telegram.org/constructor/updateChatUserTyping: chat action update is valid for 6 seconds
            repeat: true
            onTriggered: if (Qt.application.state === Qt.ApplicationActive)
                             tdLibWrapper.sendChatAction(chatId, action, topicId)
            onRunningChanged: if (!running)
                                  tdLibWrapper.sendChatAction(chatId, TDLibAPI.Cancel, topicId)
            function run(action) {
                this.action = action
                restart()
            }
        }

        Loader {
            id: stickerPickerLoader
            active: false
            asynchronous: true
            width: parent.width
            height: active ? parent.height : 0
            source: "StickerPicker.qml"
            onStatusChanged: if (status == Loader.Ready)
                                 chatActionTimer.run(TDLibAPI.ChoosingSticker)
                             else chatActionTimer.stop()
        }

        Connections {
            target: stickerPickerLoader.item
            onStickerPicked: {
                log("Sticker picked: " + stickerId)
                tdLibWrapper.sendStickerMessage(chatId, stickerId, newMessageColumn.replyToMessageId)
                stickerPickerLoader.active = false
                attachmentOptionsFlickable.show = false
                newMessageInReplyToRow.inReplyToMessage = null
                newMessageColumn.editMessageId = "0"
                newMessageColumn.editIsCaption = false
            }
        }

        Loader {
            id: voiceNoteOverlayLoader
            active: false
            asynchronous: true
            width: parent.width
            height: active ? parent.height : 0
            source: "VoiceNoteOverlay.qml"
            onActiveChanged: if (!active)
                voiceNoteRecorder.stopRecordingVoiceNote()
        }

        Loader {
            id: stickerSetOverlayLoader

            property string stickerSetId

            active: false
            asynchronous: true
            width: parent.width
            height: active ? parent.height : 0
            sourceComponent: Component {
                StickerSetOverlay {
                    stickerSetId: stickerSetOverlayLoader.stickerSetId
                    onRequestClose:
                        stickerSetOverlayLoader.active = false
                    onStickerPicked: {
                        log("Sticker from set picked:", stickerId)
                        tdLibWrapper.sendStickerMessage(chatId, stickerId, newMessageColumn.replyToMessageId)
                        newMessageInReplyToRow.inReplyToMessage = null
                        newMessageColumn.editMessageId = "0"
                        newMessageColumn.editIsCaption = false
                    }
                }
            }

            onActiveChanged: if (active)
                attachmentOptionsFlickable.show = false
        }

        InlineQuery {
            id: inlineQuery
            textField: newMessageTextField
            chatId: chatPage.chatId
            topicId: messagesView.topicId
            replyToMessageId: newMessageColumn.replyToMessageId
        }
    }

    NewMessageColumn {
        id: newMessageColumn
        show: !messagesView.isSelecting && chatPage.canSendMessages
        allowedOrientations: chatPage.allowedOrientations
    }

    Loader {
        id: selectedMessagesActions
        asynchronous: true
        readonly property bool show: messagesView.isSelecting
        active: height > 0
        width: parent.width
        height: show ? Theme.itemSizeMedium : 0
        Behavior on height { SmoothedAnimation { duration: 200 } }
        sourceComponent: Component {
            Item {
                clip: true

                IconButton {
                    anchors {
                        left: parent.left
                        leftMargin: Theme.horizontalPageMargin
                        verticalCenter: parent.verticalCenter
                    }
                    icon.source: "image://theme/icon-m-cancel"
                    onClicked:
                        messagesView.selectedMessages = []
                }

                Row {
                    spacing: Theme.paddingSmall
                    anchors {
                        right: parent.right
                        rightMargin: Theme.horizontalPageMargin
                        verticalCenter: parent.verticalCenter
                    }

                    IconButton {
                        icon.source: "../../../images/icon-m-copy.svg"
                        icon.sourceSize: Qt.size(Theme.iconSizeMedium, Theme.iconSizeMedium)
                        onClicked: {
                            Clipboard.text = Functions.getMessagesArrayText(messagesView.selectedMessages)
                            appNotification.show(qsTr("%Ln messages have been copied", "", selectedMessages.length))
                            messagesView.selectedMessages = []
                        }
                    }

                    IconButton {
                        property var forwardProperties: {
                            var canForward = true, canCopy = true, canCopyToSecretChat = true
                            for (var i = 0; i < selectedMessages.length; i++) {
                                var props = selectedMessages[i].properties
                                if (!props.can_be_forwarded) canForward = false
                                if (!props.can_be_copied) canCopy = false
                                if (!props.can_be_copied_to_secret_chat) canCopyToSecretChat = false

                                if (!canForward && !canCopy && !canCopyToSecretChat) break
                            }

                            return {canForward: canForward, canCopy: canCopy, canCopyToSecretChat: canCopyToSecretChat}
                        }

                        visible: forwardProperties.canForward || forwardProperties.canCopy || forwardProperties.canCopyToSecretChat
                        icon.sourceSize: Qt.size(Theme.iconSizeMedium, Theme.iconSizeMedium)
                        icon.source: "image://theme/icon-m-forward"
                        onClicked:
                            startForwardingMessages(messagesView.selectedMessages, forwardProperties.canForward, forwardProperties.canCopy, forwardProperties.canCopyToSecretChat)
                    }
                    IconButton {
                        icon.source: "image://theme/icon-m-delete"
                        visible: isSavedMessages || selectedMessages.every(function(message) {
                            return message.properties.can_be_deleted_for_all_users
                        })
                        icon.sourceSize: Qt.size(Theme.iconSizeMedium, Theme.iconSizeMedium)
                        onClicked: {
                            var ids = Functions.getMessagesArrayIds(selectedMessages)
                            var chatId = chatPage.chatId
                            var wrapper = tdLibWrapper
                            Remorse.popupAction(chatPage, qsTr("%Ln Messages deleted", "", ids.length), function() {
                                wrapper.deleteMessages(chatId, ids)
                            })
                            messagesView.selectedMessages = []
                        }
                    }
                }
            }
        }
    }
}
