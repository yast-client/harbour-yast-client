//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0

Column {
    id: editAreaColumn
    x: Theme.horizontalPageMargin
    width: parent.width - 2*x
    visible: show

    property bool canEdit: true
    property bool hideEditButton
    property alias headerText: editAreaHeader.text
    property string emptyPlaceholderText
    property var formattedText
    property string text: formattedText ? utilities.enhanceMessageText(formattedText) : ''
    property bool multiLine
    property bool headerLeftAligned
    property bool show: canEdit || !!text

    property bool isEditing
    property string editText: formattedText ? formattedText.text : text
    property alias textItem: editAreaTextItem
    property Item editItem: multiLine ? editAreaTextArea : editAreaTextField

    signal saveButtonClicked(string textValue)
    signal editButtonClicked
    signal textEdited(string textValue)

    function edit() {
        isEditing = true
        editItem.text = editText
        editItem.forceActiveFocus()
        editItem.cursorPosition = editAreaColumn.editItem.text.length
        editButtonClicked()
    }
    function save() {
        isEditing = false
        saveButtonClicked(editItem.text)
    }

    SectionHeader {
        id: editAreaHeader
        height: parent.visible && text ? Theme.itemSizeExtraSmall : 0
        x: 0
        horizontalAlignment: headerLeftAligned ? Text.AlignLeft : Text.AlignRight
    }
    Row {
        id: editAreaTextRow
        width: parent.width

        TextArea {
            id: editAreaTextArea
            width: parent.width - editAreaButton.width
            anchors.verticalCenter: parent.verticalCenter
            visible: isEditing && multiLine
            textLeftMargin: 0
            font.pixelSize: Theme.fontSizeMedium
        }
        TextField {
            id: editAreaTextField
            width: parent.width - editAreaButton.width
            anchors.verticalCenter: parent.verticalCenter
            visible: isEditing && !multiLine
            textLeftMargin: 0
            font.pixelSize: Theme.fontSizeMedium
            EnterKey.onClicked: save()
            EnterKey.iconSource: editAreaButton.icon.source
        }
        InformationTextItem {
            id: editAreaTextItem
            visible: !isEditing
            anchors.verticalCenter: parent.verticalCenter
            text: editAreaColumn.text || emptyPlaceholderText
            x: 0
            width: parent.width - editAreaButton.width
        }
        IconButton {
            id: editAreaButton
            visible: canEdit && (!hideEditButton || isEditing)
            width: visible ? Theme.itemSizeSmall : 0
            icon.source: isEditing ? "image://theme/icon-m-accept" : "image://theme/icon-m-edit"
            anchors.verticalCenter: parent.verticalCenter
            onClicked:
                if (isEditing) save()
                else edit()
        }
    }
    Connections {
        target: editItem
        onTextChanged: if (editItem.focus) textEdited(editItem.text)
    }
}
