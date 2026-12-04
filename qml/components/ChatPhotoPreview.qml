//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import "../js/functions.js" as Functions

Item {
    id: pictureItem
    height: Theme.itemSizeLarge
    width: height

    property real iconSize: Theme.iconSizeExtraSmall
    property real backgroundSize: Theme.fontSizeLarge

    property bool highlighted
    property bool isSecret
    property bool isPinned
    property bool isOnline

    property alias pictureThumbnail: pictureThumbnail

    ProfileThumbnail {
        id: pictureThumbnail
        width: parent.width
        height: parent.width
    }

    Rectangle {
        color: Theme.rgba(Theme.overlayBackgroundColor, Theme.opacityFaint)
        width: backgroundSize
        height: backgroundSize
        anchors.top: parent.top
        radius: parent.width / 2
        visible: pictureItem.isPinned

        Icon {
            anchors.centerIn: parent
            height: iconSize
            width: iconSize
            sourceSize: Qt.size(width, height)
            source: "../../images/icon-s-pin.svg"
            highlighted: pictureItem.highlighted
        }
    }

    Rectangle {
        color: Theme.rgba(Theme.overlayBackgroundColor, Theme.opacityFaint)
        width: backgroundSize
        height: backgroundSize
        anchors.bottom: parent.bottom
        radius: parent.width / 2
        visible: pictureItem.isSecret

        Icon {
            anchors.centerIn: parent
            height: iconSize
            width: iconSize
            source: "image://theme/icon-s-secure"
            highlighted: pictureItem.highlighted
        }
    }

    Item {
        id: onlineItemContainer
        anchors {
            bottom: parent.bottom
            right: parent.right
        }
        width: backgroundSize
        height: backgroundSize

        GlassItem {
            anchors.centerIn: parent
            opacity: isOnline ? 1 : 0
            color: dimmed ? palette.primaryColor : Theme.lightPrimaryColor
            backgroundColor: isOnline ? palette.backgroundGlowColor : 'transparent'
            dimmed: !isOnline
            // * (chatUnreadMessagesCountBackground.visible ? 1.25 : 1)
            falloffRadius: isOnline ? defaultFalloffRadius : (palette.colorScheme === Theme.LightOnDark ? 0.075 : 0.1)
            Behavior on falloffRadius {
                NumberAnimation { duration: 50; easing.type: Easing.InOutQuad }
            }
            Behavior on brightness {
                NumberAnimation { duration: 50; easing.type: Easing.InOutQuad }
            }
            Behavior on opacity {
                NumberAnimation { duration: 50; easing.type: Easing.InOutQuad }
            }
        }
    }
}
