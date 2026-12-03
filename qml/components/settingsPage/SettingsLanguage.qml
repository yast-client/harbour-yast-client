//@ SPDX-FileCopyrightText: 2026-present roundedrectangle
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import Qt.labs.folderlistmodel 2.1
import Opal.SortFilterProxyModel 1.0
import "../../pages"

AccordionItem {
    name: "language"
    title: qsTr("Language")
    Component {
        Column {
            width: parent.width

            SectionHeader { text: qsTr("Translate Messages") }
            TextSwitch {
                text: qsTr("Show translate button")
                //description: qsTr("For messages and ...")
                checked: appSettings.showTranslateOption
                automaticCheck: false
                onClicked: appSettings.showTranslateOption = !checked
            }

            property var systemLocale: Qt.locale()
            property var appLocale: yaqtSettings.appLanguage ? Qt.locale(yaqtSettings.appLanguage) : systemLocale

            SectionHeader { text: qsTr("Language") }
            TextSwitch {
                id: systemLanguageSwitch
                text: qsTr("Use system language")
                checked: !yaqtSettings.appLanguage
                automaticCheck: false
                onClicked: yaqtSettings.appLanguage = checked ? systemLocale.name : ''
            }
            ValueButton {
                enabled: !systemLanguageSwitch.checked
                label: qsTr("Language")
                description: qsTr("Restart the app to apply")
                value: appLocale.nativeLanguageName
                onClicked: pageStack.push(languageSelectionPageComponent)
            }

            Component {
                id: languageSelectionPageComponent
                ChooseLanguagePage {
                    sourceModel: FolderListModel {
                        folder: Qt.resolvedUrl("../../../translations")
                        nameFilters: 'harbour-yast-client-*.qm'
                    }
                    model.proxyRoles: [
                        RegExpRole {
                            roleName: 'fileBaseName'
                            pattern: "-(?<lang>[a-zA-Z_]+)$"
                        },
                        ExpressionRole {
                            name: 'name'
                            expression: Qt.locale(model.lang).nativeLanguageName
                        }
                    ]

                    showLanguageName: false
                    showDeviceLanguage: false
                    currentLanguage: yaqtSettings.appLanguage
                    onLanguageChosen: yaqtSettings.appLanguage = language
                }
            }
        }
    }
}
