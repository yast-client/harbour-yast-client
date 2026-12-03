//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.0
import Sailfish.Silica 1.0
import io.yaqtlib 1.0
import Opal.SortFilterProxyModel 1.0
import "../js/twemoji.js" as Emoji
import "../js/functions.js" as Functions

Page {
    id: page
    property var message
    property var chatId: message ? message.chat_id : null
    property var messageId: message ? message.id : null
    property bool summaryAvailable: message && (appSettings.forceAllowAISummary || message.summary_language_code)

    readonly property var supportedLanguages: ["af", "sq", "am", "ar", "hy", "az", "eu", "be", "bn", "bs", "bg", "ca", "ceb", "zh-CN", "zh", "zh-Hans", "zh-TW", "zh-Hant", "co", "hr", "cs", "da", "nl", "en", "eo", "et", "fi", "fr", "fy", "gl", "ka", "de", "el", "gu", "ht", "ha", "haw", "he", "iw", "hi", "hmn", "hu", "is", "ig", "id", "in", "ga", "it", "ja", "jv", "kn", "kk", "km", "rw", "ko", "ku", "ky", "lo", "la", "lv", "lt", "lb", "mk", "mg", "ms", "ml", "mt", "mi", "mr", "mn", "my", "ne", "no", "ny", "or", "ps", "fa", "pl", "pt", "pt-BR", "pa", "ro", "ru", "sm", "gd", "sr", "st", "sn", "sd", "si", "sk", "sl", "so", "es", "su", "sw", "sv", "tl", "tg", "ta", "tt", "te", "th", "tr", "tk", "uk", "ur", "ug", "uz", "vi", "cy", "xh", "yi", "ji", "yo", "zu"]

    property var sourceText: appSettings.formattedTranslate ? ({text: utilities.getMessageText(message)}) : null
    property bool translating
    property string translated
    property string plainTranslated

    property string deviceLanguage: Qt.locale().name.split('_')[0] // for locales like ru_RU and en_US
    property bool deviceLanguageSupported: supportedLanguages.indexOf(deviceLanguage) >= 0

    property string language: deviceLanguageSupported ? deviceLanguage : 'en'
    property bool summary

    property bool translateDisabled

    property string extra
    property var getExtra: function() {
        if (page.extra) return page.extra
        return (summary ? 'summarizeMessage' : 'msgtr') + chatId + ':' + messageId + language
    }

    /*
        How appSettings.formattedTranslate works:
        1. Instead of using translateMessageText, putting formatted text with entities, we put HTML text to translateText function
        2. When receiving translated version, we don't escape HTML tag characters when running utilities.enhanceMessageText().
    */

    function translate() {
        if (translateDisabled) return
        translating = true
        translated = ""
        if (message && summary)
            tdLibWrapper.summarizeMessage(chatId, messageId, language)
        else if (sourceText)
            tdLibWrapper.translateText(sourceText, language, getExtra())
        else if (message)
            tdLibWrapper.translateMessageText(chatId, messageId, language)
    }

    onSourceTextChanged: translate()
    onLanguageChanged: translate()
    onMessageChanged: translate()
    onSummaryChanged: translate()
    //Component.onCompleted: translate()

    Connections {
        target: tdLibWrapper
        onFormattedTextReceived:
            if (extra === getExtra()) {
                plainTranslated = utilities.enhanceMessageText(formattedText, true)
                translated = Emoji.emojify(utilities.enhanceMessageText(formattedText, false, !appSettings.formattedTranslate))
                translating = false
            }
    }

    Component {
        id: languageSelectionPageComponent
        ChooseLanguagePage {
            sourceModel: ListModel {
                id: languagesModel
                function addSummaryDefault() {
                    insert(0, {lang: '', name: qsTr("Default", "Default language for AI summary")})
                }
                Component.onCompleted: {
                    if (summary) addSummaryDefault()
                    supportedLanguages.forEach(function(lang) {
                        append({
                            lang: lang,
                            name: Qt.locale(lang).nativeLanguageName,
                            //isDevice: deviceLanguageSupported && lang === deviceLanguage
                        })
                    })
                }
            }
            Connections {
                target: page
                onSummaryChanged:
                    if (summary)
                        languagesModel.addSummaryDefault()
                    else if (languagesModel.get(0).lang == '')
                        languagesModel.remove(0)
            }
            deviceLanguage: page.deviceLanguage
            showDeviceLanguage: deviceLanguageSupported
            currentLanguage: page.language
            onLanguageChosen: page.language = language
        }
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height

        PullDownMenu {
            MenuItem {
                visible: summaryAvailable
                text: summary ? qsTr("Translate") : qsTr("Summarize")
                onClicked: {
                    translateDisabled = true
                    if (summary)
                        language = deviceLanguageSupported ? deviceLanguage : 'en'
                    else
                        language = ''
                    translateDisabled = false
                    summary = !summary
                }
            }
            MenuItem {
                text: qsTr("Change language")
                onClicked: pageStack.push(languageSelectionPageComponent)
            }
            MenuItem {
                text: qsTr("Copy")
                visible: !translating && !!plainTranslated // FIXME: should we use enabled or visible here?
                onClicked: Clipboard.text = plainTranslated
            }
        }

        Column {
            id: column
            width: parent.width

            PageHeader {
                property string readableLanguageName: {
                    if (!language) return ''
                    var name = Qt.locale(language).nativeLanguageName
                    if (!name) return ''
                    return name.slice(0, 1).toUpperCase() + name.slice(1)
                }
                title: summary
                        ? (readableLanguageName ? qsTr("AI Summary (%1)").arg(readableLanguageName) : qsTr("AI Summary"))
                        : (readableLanguageName ? readableLanguageName : qsTr("Translation"))
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                color: palette.highlightColor
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeMedium
                textFormat: Text.StyledText
                linkColor: palette.highlightColor
                text: translated
                onLinkActivated: utilities.handleLink(link)
            }
        }
    }

    PageBusyIndicator {
        running: translating
    }
}
