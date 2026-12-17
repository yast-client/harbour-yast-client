//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2020 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import QtMultimedia 5.6
import "../"
import "../../js/twemoji.js" as Emoji
import "../../js/functions.js" as Functions

MessageContentFileInfoBase {
    id: contentItem

    fileInformation: rawMessage.content.audio.audio
    thumbnail: rawMessage.content.audio.album_cover_thumbnail
    minithumbnail: rawMessage.content.audio.album_cover_minithumbnail

    property bool isPlayingOrStarted: audioPlayer.position > 0 || audioPlayer.playbackState === Audio.PlayingState
    property string durationText: (isPlayingOrStarted ? (Format.formatDuration(audioPlayer.position/1000, Formatter.DurationShort)+" / ") : "") + Format.formatDuration(contentItem.duration > 0 ? contentItem.duration : (audioPlayer.duration/1000), Formatter.DurationShort)
    property string performer: rawMessage.content.audio.performer
    property string title: rawMessage.content.audio.title
    property string fileName: rawMessage.content.audio.file_name

    primaryText: Emoji.emojify(performer || title || fileName, primaryLabel.font.pixelSize)
    // Don't show the info twice
    secondaryText: Emoji.emojify(performer ? (title || fileName) : (title ? fileName : ''), secondaryLabel.font.pixelSize)
    tertiaryLabel.visible: (duration || (audioPlayer.duration/1000)) > 0
    tertiaryText: durationText

    property alias slider: slider
    property alias audioPlayer: audioPlayer

    leftButton {
        icon.source: audioPlayer.playbackState === Audio.PlayingState || (file.isDownloadingActive && audioPlayer.autoPlay) ? "image://theme/icon-m-pause": "image://theme/icon-m-play"
        onClicked: {
            if(!file.isDownloadingCompleted && !file.isDownloadingActive) {
                file.load();
                audioPlayer.autoPlay = true;
            } else if(file.isDownloadingActive) {
                audioPlayer.autoPlay = false;
                file.cancel();
            } else if(file.isDownloadingCompleted) {
                //playPause
                if(audioPlayer.playbackState === Audio.PlayingState) {
                    audioPlayer.pause();
                } else {
                    audioPlayer.play();
                }
            }
        }

    }

    property int duration: rawMessage.content.audio.duration

    Audio {
        id: audioPlayer
        source: file.isDownloadingCompleted ? file.path : ""
        autoPlay: false
        onPositionChanged: if (!slider.pressed) slider.value = audioPlayer.position
    }

    Slider {
        id: slider
        width: parent.width
        anchors {
            left: parent.left
            leftMargin: -Screen.width/16
            right: parent.right
            rightMargin: -Screen.width/16
            top: primaryItem.bottom
            topMargin: -height/3
        }
        minimumValue: 0
        maximumValue: audioPlayer.duration ? audioPlayer.duration : 0.1
        stepSize: 1
        enabled: audioPlayer.seekable
        visible: file.isDownloadingCompleted && (audioPlayer.playbackState === Audio.PlayingState || audioPlayer.playbackState === Audio.PausedState)
        opacity: visible ? 1.0 : 0.0
        Behavior on opacity { FadeAnimator {} }
        height: visible ? implicitHeight : 0
        Behavior on height { NumberAnimation { duration: 200 } }

        highlighted: contentItem.highlighted || down
        onReleased: {
            audioPlayer.seek(Math.floor(sliderValue))
            audioPlayer.play()
        }
    }
}
