//@ SPDX-FileCopyrightText: 2026-present roundedrectangle
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.0
import Sailfish.Silica 1.0
import "../../js/functions.js" as Functions
import Yaqt 1.0

ContextMenu {
    id: menu
    property bool collectible
    property string item
    property bool isPhone
    property string infoTemplate
    property string prefix
    property string copyText
    property string copyLinkPrefix

    onItemChanged: {
        infoLabel.infoText = ''
        learnMoreMenuItem.url = ''
        if (collectible) tdLibWrapper.getCollectibleItemInfo(item, isPhone)
    }
    Connections {
        target: tdLibWrapper
        onCollectibleItemInfoReceived:
            if (isPhone == menu.isPhone && item == menu.item) {
                infoLabel.infoText = infoTemplate
                    .arg(prefix + item)
                    .arg('<font color="%1">Fragment</font>'.arg(palette.highlightColor))
                    .arg(Functions.getDateTimeTimepoint(info.purchase_date))
                    .arg(Currencies.formatCryptoAlsoRegularAmount(info, '<font color="%1">%2</font> (%3)'.arg(palette.highlightColor)))
                learnMoreMenuItem.url = info.url
            }
    }

    MenuLabel {
        id: infoLabel
        visible: collectible
        property string infoText
        text: infoText || qsTr("Loading…")
    }
    MenuItem {
        text: copyText
        onClicked: menu.parent.copy(prefix + item)
    }
    MenuItem {
        text: qsTr("Copy link")
        onClicked: {
            Clipboard.text = tdData.options.t_me_url + copyLinkPrefix + item
            appNotification.show(qsTr("Link copied to clipboard"))
        }
    }
    MenuItem {
        id: learnMoreMenuItem
        text: qsTr("Learn more")
        property string url
        visible: collectible
        enabled: !!url
        onClicked: tdLibWrapper.getLinkWebBrowserType(url, true)
    }
}
