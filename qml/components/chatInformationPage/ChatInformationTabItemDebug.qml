//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import QtQml.Models 2.3

import "../"
import "../../pages"
import "../../js/twemoji.js" as Emoji
import "../../js/functions.js" as Functions

ChatInformationTabItemBase {
    id: tabBase

    SilicaFlickable {
        height: tabBase.height
        width: tabBase.width
        contentHeight: contentColumn.height
        Column {
            id: contentColumn
            width: tabBase.width - Theme.horizontalPageMargin * 2
            x: Theme.horizontalPageMargin

            Repeater {
                model: ['chatInformation', 'userInformation', 'groupInformation', 'userFullInformation', 'groupFullInformation', 'communityInfo']
                InformationTextItem {
                    headerText: modelData
                    text: chatInformationPage[modelData] ? JSON.stringify(chatInformationPage[modelData], null, 2) : ''
                    isLinkedLabel: true
                }
            }
        }

        VerticalScrollDecorator {}
    }
}
