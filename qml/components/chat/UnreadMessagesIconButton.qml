//@ SPDX-FileCopyrightText: 2026-present roundedrectangle
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.0
import Sailfish.Silica 1.0
import "../../js/functions.js" as Functions

Rectangle {
    id: root
    width: Theme.fontSizeHuge
    height: Theme.fontSizeHuge
    
    signal clicked
    property bool highlighted: mouseArea.containsPress
    property alias icon: icon

    // not ideal:
    color: Theme.rgba(Theme.highlightBackgroundColor, highlighted ? 1.0 : Theme.highlightBackgroundOpacity)
    opacity: enabled ? 1.0 : Theme.opacityFaint
    radius: width / 2

    Icon {
        id: icon
        anchors.centerIn: parent
        highlighted: parent.highlighted
        sourceSize {
            width: Theme.iconSizeMedium
            height: Theme.iconSizeMedium
        }
    }

    MouseArea {
        id: mouseArea
        enabled: visible // not sure if it's really needed
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
