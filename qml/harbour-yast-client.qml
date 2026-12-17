//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0
import QtMultimedia 5.6
import QtFeedback 5.0
import io.yaqtlib 1.0
import Yaqt 1.0
import "components"
import "./js/functions.js" as Functions

ApplicationWindow {
    id: appWindow

    initialPage: Qt.resolvedUrl("pages/OverviewPage.qml")
    cover: Qt.resolvedUrl("cover/CoverPage.qml")
    allowedOrientations: defaultAllowedOrientations

    property var overviewPage

    Connections {
        target: tdLibWrapper
        onErrorReceived: Functions.handleErrorMessage(code, message, extra)
        onServiceNotificationReceived: {
            var text = utilities.getMessageContentText(content, Utilities.MessageTextSimple)
            if (type.indexOf('AUTH_KEY_DROP_') === 0) {
                pageStack.completeAnimation()
                pageStack.push(Qt.resolvedUrl('dialogs/AuthKeyDropDialog.qml'), {text: text})
            } else
                appNotification.show(text)
        }
        onDeepLinkInfoReceived: appNotification.show(utilities.enhanceMessageText(text))
        onLinkUnsupportedByApp: appNotification.show(qsTr("Link unsupported: %1").arg(type))
        onOpenUrl: {
            Debug.log("Opening URL", url, "in app:", inApp, "skip confirmation:", skipConfirmation)
            // TODO: handle inApp and skipConfirmation
            if (url.indexOf('://') === -1)
                url = 'https://' + url
            Qt.openUrlExternally(url)
        }
    }

    Connections {
        target: Qt.application
        onStateChanged:
            tdData.options.online = Qt.application.state === Qt.ApplicationActive
    }

    Connections {
        target: dBusAdaptor
        onActivateWindow:
            appWindow.activate()
    }

    AppNotification {
        id: appNotification
        parent: contentItem
        layoutMaxWidth: orientation & Orientation.LandscapeMask ? parent.height : parent.width
        rotation: switch (appWindow.orientation) {
                      // 90 * (appWindow.orientation-1) would work, but it can break
                  case Orientation.Portrait: return 0
                  case Orientation.Landscape: return 90
                  case Orientation.PortraitInverted: return 180
                  case Orientation.LandscapeInverted: return 270
                  }
    }

    ConfigurationGroup {
        id: appConfig
        path: '/apps/yast-client'

        ConfigurationGroup {
            id: hintsConfig
            path: 'hints'

            property int remainingInteractionHints: 3
            property int remainingDoubleTapHints: 3
            property bool archiveChatListHintCompleted
            property bool welcomeTourCompleted // TBD: is it ok that right now WelcomeDialog doesn't open after logging out or reinstalling the app?
            property bool topicsBetaNoticeCompleted
        }

        property string resourcesUsername: 'yast_res'
        property real resourcesChatId: -1002167268767

        property bool sortProxiesByPing: true

        ConfigurationGroup {
            id: appSettings
            path: 'settings'

            // Behavior
            property bool sendByEnter
            property bool sendAttachmentByEnter
            property bool focusTextAreaAfterSend
            property bool focusTextAreaOnChatOpen
            property bool leftAttachButton

            property bool showTranslateOption: true
            property bool formattedTranslate
            property bool forceAllowAISummary

            property bool delayMessageRead: true
            property bool highlightUnreadConversations

            // Privacy
            property bool sendInlineLocation: true
            property bool secretLinkPreviews: true // TODO
            property bool autoCheckProxyPing

            // Appearance
            property bool showStickersAsEmojis
            property bool showStickersAsImages
            property bool animateStickers: true
            property bool videoStickers: true
            property bool downscaleAnimatedStickers

            property bool showFolderUnreadCount: true
            property bool chatFoldersTabBarOnBottom
            property bool chatFoldersTabBarShowIcons

            property bool compactChatList: true

            // Misc.
            property bool forceQtAudioRecorder
            property real voiceNoteVolume: 1

            property bool dnbCallRingtone: true
            property bool inAppChatMessagesNgf: true
        }

        ConfigurationGroup {
            id: experimentalSettings
            path: 'experimental'

            property bool disablePinnedMessages
        }
    }

    Binding {
        target: voiceNoteRecorder
        property: 'forceQtAudioRecorder'
        value: appSettings.forceQtAudioRecorder
    }
    Binding {
        target: voiceNoteRecorder
        property: 'volume'
        value: appSettings.voiceNoteVolume
    }


    QtObject {
        id: sharedStrings
        readonly property string featuresUsername: qsTr('TelegramTips', "Username of the localized Telegram Tips channel. Keep unfinished or as-is if not available for your language")
    }


    // Calls
    property var callWindowInstance

    Connections {
        target: NO_HARBOUR_COMPLIANCE ? callsManager : null
        ignoreUnknownSignals: true
        onCallStarted: {
            if (!callWindowInstance)
                callWindowInstance = Qt.createComponent(Qt.resolvedUrl("CallWindow.qml")).createObject()
            callWindowInstance.show()
        }
    }

    ConfigurationValue {
        id: doNotDisturbKey
        key: '/lipstick/do_not_disturb'
        defaultValue: false
    }
    Binding {
        target: notificationManager
        property: 'enableNgfCallsRingtone'
        value: appSettings.dnbCallRingtone || !doNotDisturbKey.value
    }


    Component.onCompleted: {
        Functions.setGlobals({
            tdLibWrapper: tdLibWrapper,
            appNotification: appNotification,
            utilities: utilities
        })
    }
}
