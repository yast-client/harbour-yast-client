//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import QtGraphicalEffects 1.0
import Sailfish.Silica 1.0
import "tdlib"
import "../js/functions.js" as Functions

ListItem {
    id: chatItem

    property bool compact

    property alias primaryText: primaryText //usually chat name
    property alias additionalPrimaryText: additionalPrimaryText
    property alias additionalPrimaryTextIcon: additionalPrimaryTextIcon
    property alias prologSecondaryText: prologSecondaryText //usually last sender name
    property alias secondaryText: secondaryText //usually last message
    property alias tertiaryText: tertiaryText //usually last message date
    property bool showSeparator: !compact

    property int unreadCount
    property int unreadMentionCount
    property int unreadReactionCount
    property int unreadPollVoteCount
    property bool isMarkedAsUnread
    property bool muted

    property alias isSecret: pictureItem.isSecret
    property alias isPinned: pictureItem.isPinned
    property alias isOnline: pictureItem.isOnline

    property alias verificationStatus: chatBadges.verificationStatus
    property alias ad: chatBadges.ad

    property alias pictureThumbnailItem: pictureItem
    property alias pictureThumbnail: pictureItem.pictureThumbnail
    property var minithumbnail
    property int minithumbnailRadius: Theme.paddingSmall / 2

    property alias chatActionIcon: chatActionIcon

    property real leftMargin: Theme.horizontalPageMargin
    property real rightMargin: Theme.horizontalPageMargin
    property real contentLeftMargin: Theme.paddingSmall
    // FIXME: this looks bad with non-compact UI
    property real unreadBackgroundSize: Theme.fontSizeLarge //compact ? Theme.fontSizeLarge : Theme.iconSizeSmallPlus
    property real unreadTextIconSize: Theme.iconSizeExtraSmall //compact ? Theme.iconSizeExtraSmall : Theme.fontSizeMedium

    contentHeight: compact ? Theme.itemSizeLarge + Theme.paddingMedium : Theme.itemSizeExtraLarge
    contentWidth: parent.width

    opacity: enabled ? 1 : Theme.opacityLow

    ChatPhotoPreview {
        id: pictureItem
        anchors {
            left: parent.left
            leftMargin: chatItem.leftMargin
            verticalCenter: parent.verticalCenter
        }
        height: compact ? Theme.iconSizeLarge : Theme.itemSizeLarge

        pictureThumbnail.replacementStringHint: primaryText.text
        highlighted: chatItem.highlighted
    }

    Column {
        id: contentColumn
        anchors {
            verticalCenter: parent.verticalCenter
            left: pictureItem.right
            leftMargin: contentLeftMargin
            right: parent.right
            rightMargin: chatItem.rightMargin
        }
        spacing: Theme.paddingSmall / 2

        Item {
            width: parent.width
            height: Math.max(primaryTextRow.height, additionalPrimaryText.height)

            Row {
                id: primaryTextRow
                spacing: Theme.paddingMedium
                width: parent.width - (additionalPrimaryText.visible ? additionalPrimaryText.width + Theme.paddingMedium : 0)
                anchors.verticalCenter: parent.verticalCenter

                Label {
                    id: primaryText
                    textFormat: Text.StyledText
                    font.pixelSize: Theme.fontSizeMedium
                    truncationMode: TruncationMode.Fade
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(contentColumn.width - chatBadges.width - parent.spacing - (additionalPrimaryText.visible ? additionalPrimaryText.width + parent.spacing : 0), implicitWidth)
                    font.bold: appSettings.highlightUnreadConversations && ( !chatItem.muted && (chatItem.unreadCount > 0 || chatItem.isMarkedAsUnread) )
                    font.italic: appSettings.highlightUnreadConversations  && (chatItem.unreadReactionCount > 0)
                    color: (appSettings.highlightUnreadConversations && (chatItem.unreadCount > 0)) || highlighted ? palette.highlightColor : palette.primaryColor
                }

                ChatBadges {
                    id: chatBadges
                    anchors.verticalCenter: parent.verticalCenter
                    muted: chatItem.muted
                }
            }

            Label {
                id: additionalPrimaryText
                visible: !!text
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                width: Math.min(implicitWidth, parent.width)
                font.pixelSize: Theme.fontSizeTiny
                color: palette.secondaryColor
                linkColor: palette.highlightColor
                truncationMode: TruncationMode.Fade

                Icon {
                    id: additionalPrimaryTextIcon
                    width: Theme.iconSizeSmall
                    height: Theme.iconSizeSmall
                    sourceSize {
                        width: width
                        height: height
                    }
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !!source
                }
                leftPadding: additionalPrimaryTextIcon.visible ? additionalPrimaryTextIcon.width + Theme.paddingSmall : 0
            }
        }

        Row {
            width: parent.width
            spacing: Theme.paddingSmall

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - (unreadCountsRow.visible ? unreadCountsRow.width + parent.spacing : 0)

                Row {
                    width: parent.width
                    spacing: Theme.paddingSmall

                    Label {
                        id: prologSecondaryText
                        font.pixelSize: Theme.fontSizeExtraSmall
                        width: Math.min(implicitWidth, parent.parent.width)
                        visible: !!text
                        anchors.verticalCenter: parent.verticalCenter
                        color: palette.highlightColor
                        textFormat: Text.StyledText
                        truncationMode: TruncationMode.Fade
                        maximumLineCount: 1
                    }
                    Loader {
                        id: minithumbnailLoader
                        active: !!minithumbnail
                        visible: active
                        width: active ? Theme.fontSizeExtraSmall : 0
                        height: width
                        anchors.verticalCenter: parent.verticalCenter

                        sourceComponent: Component {
                            OpacityMask {
                                anchors.fill: parent
                                source: minithumbnailItem.image
                                maskSource: minithumbnailMask

                                TDLibMinithumbnail {
                                    id: minithumbnailItem
                                    minithumbnail: chatItem.minithumbnail
                                    visible: false
                                }

                                Rectangle {
                                    id: minithumbnailMask
                                    color: palette.primaryColor
                                    width: parent.width - Theme.paddingSmall
                                    height: parent.height - Theme.paddingSmall
                                    radius: minithumbnailRadius
                                    visible: false
                                }
                            }
                        }
                    }
                    ChatActionIcon {
                        id: chatActionIcon
                    }
                    Label {
                        id: secondaryText
                        anchors.verticalCenter: parent.verticalCenter
                        font.pixelSize: Theme.fontSizeExtraSmall
                        width: parent.width - (prologSecondaryText.width + minithumbnailLoader.width + chatActionIcon.width
                                               + (prologSecondaryText.visible + minithumbnailLoader.visible + chatActionIcon.visible) * parent.spacing)
                        truncationMode: TruncationMode.Fade
                        maximumLineCount: 1
                        textFormat: Text.StyledText
                        linkColor: highlighted ? palette.primaryColor : palette.highlightColor
                        visible: prologSecondaryText.width < (parent.width - Theme.paddingLarge)
                    }
                }

                Label {
                    id: tertiaryText
                    visible: !!text
                    width: parent.width
                    font.pixelSize: Theme.fontSizeTiny
                    color: palette.secondaryColor
                    linkColor: palette.highlightColor
                    truncationMode: TruncationMode.Fade
                }
            }

            Row {
                id: unreadCountsRow
                anchors.verticalCenter: parent.verticalCenter
                visible: !!(unreadCount || unreadMentionCount || unreadReactionCount || unreadPollVoteCount)
                spacing: Theme.paddingSmall

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: unreadBackgroundSize
                    height: unreadBackgroundSize
                    visible: !!(unreadMentionCount || unreadReactionCount || unreadPollVoteCount)
                    radius: parent.width / 2
                    color: muted ? ((Theme.colorScheme === Theme.DarkOnLight) ? "lightgray" : "dimgray") : Theme.highlightBackgroundColor

                    Icon {
                        anchors.centerIn: parent
                        height: unreadTextIconSize
                        width: unreadTextIconSize
                        source: 'image://theme/icon-s-' + (unreadPollVoteCount > 0 ? 'maybe' : 'favorite')
                        visible: !!(unreadPollVoteCount || unreadReactionCount) && !unreadMentionCount
                    }

                    Text {
                        font {
                            pixelSize: unreadTextIconSize
                            bold: true
                        }
                        color: Theme.primaryColor
                        anchors.centerIn: parent
                        visible: unreadMentionCount > 0
                        opacity: muted ? Theme.opacityHigh : 1.0
                        text: '@'
                    }
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: unreadBackgroundSize
                    height: unreadBackgroundSize
                    visible: unreadCount > 0 || isMarkedAsUnread
                    radius: parent.width / 2
                    color: muted ? (Theme.colorScheme === Theme.DarkOnLight ? "lightgray" : "dimgray") : Theme.highlightBackgroundColor

                    Text {
                        anchors.centerIn: parent
                        font {
                            pixelSize: unreadTextIconSize
                            bold: true
                        }
                        color: Theme.primaryColor
                        visible: unreadCount > 0
                        opacity: muted ? Theme.opacityHigh : 1.0
                        text: Functions.formatUnreadCount(unreadCount)
                    }
                }
            }
        }
    }

    Separator {
        visible: showSeparator
        id: separator
        anchors {
            bottom: parent.bottom
            bottomMargin: -1
        }

        width: parent.width
        color: palette.primaryColor
        horizontalAlignment: Qt.AlignHCenter
    }
}
