//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2021 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import io.yaqtlib 1.0

AccordionItem {
    name: "storage"
    title: qsTr("Data and Storage")
    Component {
        Column {
            spacing: Theme.paddingMedium
            bottomPadding: Theme.paddingMedium

            TextSwitch {
                checked: yaqtSettings.storageOptimizer
                text: qsTr("Enable storage optimizer")
                automaticCheck: false
                onClicked: yaqtSettings.storageOptimizer = !checked
            }

            Loader {
                id: statisticsLoader
                width: parent.width
                property var statistics
                sourceComponent: statistics ? loadedComponent : loadingComponent
                height: item ? item.height : 0

                Component {
                    id: loadedComponent
                    Column {
                        width: parent.width
                        height: childrenRect.height
                        spacing: Theme.paddingMedium

                        Label {
                            x: Theme.horizontalPageMargin
                            width: parent.width - 2*x
                            text: {
                                var percentage = utilities.getStorageUsagePercentage(statistics.files_size)
                                return percentage ? qsTr("Telegram uses %1 of your device storage.", "percentage").arg(percentage) : qsTr("Telegram uses less than 0.1% of your device storage.")
                            }
                            color: Theme.secondaryHighlightColor
                            font.pixelSize: Theme.fontSizeSmall
                            wrapMode: Text.Wrap
                        }

                        Column {
                            width: parent.width
                            DetailItem {
                                label: qsTr("Media & Files")
                                value: Format.formatFileSize(statistics.files_size)
                            }
                            DetailItem {
                                label: qsTr("Local database size")
                                value: Format.formatFileSize(statistics.database_size)
                            }
                            DetailItem {
                                label: qsTr("TDLib log size")
                                value: Format.formatFileSize(statistics.log_size)
                            }
                            DetailItem {
                                visible: false // TODO
                                label: qsTr("Language pack database size")
                                value: Format.formatFileSize(statistics.language_pack_database_size)
                            }
                        }

                        ButtonLayout {
                            Button {
                                text: qsTr("Optimize storage")
                                onClicked: tdLibWrapper.optimizeStorage()
                            }
                            Button {
                                text: qsTr("Clear all cache")
                                color: Theme.errorColor
                                onClicked: tdLibWrapper.optimizeStorage(true)
                            }
                        }
                        Label {
                            x: Theme.horizontalPageMargin
                            width: parent.width - 2*x
                            text: qsTr("Clearing all cache is not recommended, unless issues occur.")
                            color: Theme.secondaryHighlightColor
                            font.pixelSize: Theme.fontSizeSmall
                            wrapMode: Text.Wrap
                        }
                    }
                }

                Component {
                    id: loadingComponent
                    BusyIndicator {
                        height: implicitHeight
                        width: implicitWidth
                        running: true
                        size: BusyIndicatorSize.Medium
                        anchors.horizontalCenter: parent ? parent.horizontalCenter : null
                        Component.onCompleted: qsTr("Calculating cache size…") // just in case
                    }
                }

                Connections {
                    target: tdLibWrapper
                    onStorageStatisticsFastReceived: statisticsLoader.statistics = statistics
                    // After cache is cleared
                    onStorageStatisticsReceived: tdLibWrapper.getStorageStatisticsFast() //statisticsLoader.fullStatistics = statistics
                }
                Component.onCompleted: tdLibWrapper.getStorageStatisticsFast()
            }

            ButtonLayout {
                width: parent.columnWidth
                Button {
                    text: qsTr("Proxy settings")
                    onClicked: pageStack.push(Qt.resolvedUrl("../../pages/ProxiesPage.qml"))
                }
            }
        }
    }
}
