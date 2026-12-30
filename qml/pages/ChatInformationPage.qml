//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import io.yaqtlib 1.0
import Yaqt 1.0
import "../components"
import "../components/tdlib"
import "../components/chatInformationPage"
import "../components/chat"
import "../js/twemoji.js" as Emoji
import "../js/functions.js" as Functions

Page {
    id: chatInformationPage
    property bool isChatInformationPage: true

    allowedOrientations: Orientation.All
    property string searchString

    property int chatOnlineMemberCount: 0

    readonly property bool isPrivateChat: chatManager.chatType === TDLibAPI.ChatTypePrivate
    readonly property bool isSecretChat: chatManager.chatType === TDLibAPI.ChatTypeSecret
    readonly property bool isBasicGroup: chatManager.chatType === TDLibAPI.ChatTypeBasicGroup
    readonly property bool isSupergroup: chatManager.chatType === TDLibAPI.ChatTypeSupergroup
    readonly property bool isChannel: chatManager.isChannel

    property alias chatId: chatManagerLoader.chatId
    property var chatUserOrGroupId: isPrivateOrSecretChat ? userInformation.id : groupInformation.id

    property bool isInitialized: false

    readonly property bool isPrivateOrSecretChat: isPrivateChat || isSecretChat
    readonly property bool isGroup: isBasicGroup || isSupergroup

    readonly property bool isSavedMessages: isPrivateOrSecretChat && chatUserOrGroupId === tdData.myUserId
    readonly property bool isBot: isPrivateOrSecretChat && userInformation.type['@type'] === 'userTypeBot'

    readonly property bool canGetMembers: !!(groupFullInformation && groupFullInformation.can_get_members)
    readonly property bool userIsMember: (isPrivateOrSecretChat && chatInformation["@type"]) || // should be optimized
                                isGroup && (
                                    (groupInformation.status["@type"] === "chatMemberStatusMember")
                                    || (groupInformation.status["@type"] === "chatMemberStatusAdministrator")
                                    || (groupInformation.status["@type"] === "chatMemberStatusRestricted" && groupInformation.status.is_member)
                                    || (groupInformation.status["@type"] === "chatMemberStatusCreator" && groupInformation.status.is_member)
                                    )
    readonly property bool isGroupCreator: isGroup && groupInformation.status["@type"] === "chatMemberStatusCreator"
    readonly property bool canChangeGroupInfo: isGroup && Functions.hasGroupPermission('can_change_info', 'can_change_info', chatManager.permissions, groupInformation)

    property alias chatManager: chatManagerLoader.chatManager
    readonly property var chatInformation: chatManager.chatInformation
    readonly property var userInformation: chatManager.userInfo
    property var userFullInformation:({})
    property var groupInformation: chatManager.groupInfo
    property var groupFullInformation: ({})

    property bool fullInfoReady: false
    readonly property var usernames: isPrivateOrSecretChat ? userInformation.usernames : groupInformation.usernames
    readonly property string username: usernames && usernames.active_usernames && usernames.active_usernames.length
                                       ? (usernames.active_usernames[0] || '') : ''

    readonly property double communityId: (isPrivateOrSecretChat ? userFullInformation : groupFullInformation).community_id || 0
    property var communityInfo

    property var upgradeToSupergroupInfo: ({})

    ChatManagerLoader {
        id: chatManagerLoader
    }

    TDLibAccentColor {
        id: profileAccentColor
        colorId: chatInformation.profile_accent_color_id
    }
    palette {
        highlightColor: profileAccentColor.invalid ? Theme.highlightColor : profileAccentColor.colors[0]
        // TODO: utilize profile colors somewhere else too (where 2 or 3 different colors could fit together)
        //secondaryHighlightColor: profileAccentColor.invalid ? Theme.secondaryHighlightColor : profileAccentColor.colors[1]
    }

    onStatusChanged: {
        switch (status) {
        case PageStatus.Activating:
            Debug.log("[ChatInformationPage] activating Loader")
            mainContentLoader.active = true
            break
        case PageStatus.Inactive:
            if (upgradeToSupergroupInfo && upgradeToSupergroupInfo.slowModeDelay) {
                Debug.log("[ChatInformationPage] Upgrading basic group to supergroup", chatId, JSON.stringify(upgradeToSupergroupInfo))
                upgradeToSupergroupInfo.supergroupUpgradedFromChatId = chatId
                tdLibWrapper.upgradeBasicGroupChatToSupergroupChat(chatId, upgradeToSupergroupInfo)
                upgradeToSupergroupInfo = {}
            }
            break
        }
    }

    Loader {
        id: mainContentLoader
        active: false
        asynchronous: true
        anchors.fill: parent
        source: Qt.resolvedUrl("../components/chatInformationPage/ChatInformationPageContent.qml")
    }
}
