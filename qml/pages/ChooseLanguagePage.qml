//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.0
import Sailfish.Silica 1.0
import Opal.SortFilterProxyModel 1.0

Page {
    property alias model: sortFilterProxyModel
    property alias sourceModel: sortFilterProxyModel.sourceModel
    property alias modelFilters: allOfFilters
    property string currentLanguage
    property bool showLanguageName: true
    property string deviceLanguage
    property bool showDeviceLanguage: true

    signal languageChosen(string language)

    SilicaListView {
        id: listView
        anchors.fill: parent

        property string searchQuery: headerItem ? headerItem.query : ''

        currentIndex: -1 // don't steal focus from search field

        model: SortFilterProxyModel {
            id: sortFilterProxyModel

            filters: AllOf {
                id: allOfFilters
                AnyOf {
                    enabled: !!listView.searchQuery
                    RegExpFilter {
                        roleName: 'lang'
                        pattern: listView.searchQuery
                    }
                    RegExpFilter {
                        roleName: 'name'
                        pattern: listView.searchQuery
                    }
                }
            }

            sorters: FilterSorter {
                enabled: showDeviceLanguage
                ValueFilter {
                    enabled: showDeviceLanguage
                    roleName: 'lang'
                    value: deviceLanguage
                }
            }
        }

        header: Column {
            width: parent.width
            property alias query: languageSearchField.text

            PageHeader { title: qsTr("Language") }
            SearchField { id: languageSearchField }
        }

        delegate: BackgroundItem {
            id: languageItem
            height: Math.max(Theme.itemSizeSmall, languageColumn.height)

            onClicked: {
                languageChosen(lang)
                pageStack.pop()
            }

            property bool isDeviceLanguage: showDeviceLanguage && lang === deviceLanguage

            Column {
                id: languageColumn
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                anchors.verticalCenter: parent.verticalCenter

                Label {
                    id: mainLabel
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: name || lang
                    highlighted: languageItem.highlighted || lang === currentLanguage
                }

                Label {
                    width: parent.width
                    visible: showLanguageName && (!!name || isDeviceLanguage)
                    height: visible ? implicitHeight : 0
                    font.pixelSize: Theme.fontSizeExtraSmall
                    wrapMode: Text.Wrap
                    text: isDeviceLanguage ?
                                (name
                                ? qsTr("%2Device Language%3 (%1)", "Indicator in language selection page for translation that a certain language is currently set as the device language").arg(lang)
                                : '%1'+qsTr("Device Language")+'%2')
                                .arg(highlighted ? '' : '<font color="'+Theme.secondaryHighlightColor+'">').arg(highlighted ? '' : '</font>')
                            : lang
                    highlighted: mainLabel.highlighted
                    color: highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
                }
            }
        }

        VerticalScrollDecorator {}
    }
}
