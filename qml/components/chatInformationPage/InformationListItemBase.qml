//@ SPDX-FileCopyrightText: 2026-present roundedrectangle
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.0
import Sailfish.Silica 1.0

ListItem {
    id: listItem

    property var innerItem
    property bool copyOnClick: true
    property string copiedText: qsTr("Copied")
    property bool showTranslate

    contentHeight: innerItem.height
    visible: typeof innerItem.show !== 'undefined' ? innerItem.show : !!innerItem.text
    contentItem.color: 'transparent'

    function copy(text) {
        Clipboard.text = text || innerItem.editText || innerItem.text
        appNotification.show(copiedText)
    }

    onClicked: if (copyOnClick) copy()

    // Default menu (can be overriden)
    menu: Component {
        ContextMenu {
            MenuItem {
                text: qsTr("Copy")
                onClicked: copy()
            }
            MenuItem {
                visible: showTranslate && appSettings.showTranslateOption
                text: qsTr("Translate")
                onClicked: pageStack.push(Qt.resolvedUrl("../../pages/TranslatePage.qml"), {
                    sourceText: innerItem.formattedText || {text: innerItem.editText || innerItem.text},
                    extra: 'infoListItem'
                })
            }
        }
    }
}
