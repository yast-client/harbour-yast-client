//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0

Column {
    SectionHeader {
        text: qsTr("Slow Mode")
    }

    Slider {
        x: -Theme.horizontalPageMargin
        width: parent.width - 2*x
        property var presetValues: [0, 5, 10, 30, 60, 300, 900, 3600]
        property int realValue: isBasicGroup ? 0 : groupFullInformation.slow_mode_delay
        property int realValueIndex: presetValues.indexOf(realValue) > -1 ? presetValues.indexOf(realValue) : 0
        value: realValueIndex
        onRealValueIndexChanged: if (!pressed) value = realValueIndex
        minimumValue: 0
        maximumValue: presetValues.length - 1
        stepSize: 1
        valueText: value === 0 ? qsTr("Off") : Format.formatDuration(presetValues[value], presetValues[value] < 3600 ? Formatter.DurationShort : Formatter.DurationLong)
        onPressedChanged:
            if (!pressed) {
                if (isBasicGroup)
                    upgradeToSupergroupInfo.slowModeDelay = presetValues[value]
                else if (value !== realValueIndex)
                    tdLibWrapper.setChatSlowModeDelay(chatInformationPage.chatInformation.id, presetValues[value])
            }
    }
    Label {
        text: qsTr("Choose how long each member must wait before sending their next message.")
        width: parent.width - Theme.horizontalPageMargin * 2
        x: Theme.horizontalPageMargin
        font.pixelSize: Theme.fontSizeSmall
        color: palette.secondaryHighlightColor
        wrapMode: Text.Wrap
    }
}
