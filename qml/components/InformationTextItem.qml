//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0

import "../js/twemoji.js" as Emoji
import "../js/functions.js" as Functions

Column {
    id: textItem
    property alias headerText: headerItem.text
    property string text
    property bool isLinkedLabel // for phone number (although without emojis)
    property bool highlight: true

    x: Theme.horizontalPageMargin
    width: parent.width - 2*x
    visible: !!text

    SectionHeader {
        id: headerItem
        visible: text && labelLoader.status === Loader.Ready
        height: visible ? Theme.itemSizeSmall : 0
        x: 0
    }

    Loader {
        id: labelLoader
        active: !!textItem.text
        asynchronous: true
        sourceComponent: textItem.isLinkedLabel ? linkedLabelComponent : labelComponent
        width: textItem.width
    }

    Component {
        id: labelComponent
        Label {
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeMedium
            textFormat: Text.StyledText
            color: highlight && highlighted ? palette.highlightColor : palette.primaryColor
            text: Emoji.emojify(Functions.replaceUrlsWithLinks(textItem.text).replace(/\n/g, "<br>"), Theme.fontSizeExtraSmall)
            linkColor: highlighted ? palette.primaryColor : palette.highlightColor
            onLinkActivated: utilities.handleLink(link)
        }
    }
    Component {
        id: linkedLabelComponent
        LinkedLabel {
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeSmall
            textFormat: Text.StyledText
            color: palette.highlightColor
            plainText: textItem.text
            onLinkActivated: utilities.handleLink(link)
        }
    }
}
