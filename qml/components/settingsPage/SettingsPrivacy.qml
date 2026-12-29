//@ SPDX-FileCopyrightText: 2024-present roundedrectangle
//@ SPDX-FileCopyrightText: 2021 Sebastian J. Wolf and other contributors
//@ SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.6
import Sailfish.Silica 1.0
import io.yaqtlib 1.0
import Yaqt 1.0

AccordionItem {
    name: "privacy"
    title: qsTr("Privacy")
    // TODO: this needs to be reworked
    Component {
        Column {
            bottomPadding: Theme.paddingMedium
            Connections {
                target: tdData
                onUserPrivacySettingUpdated: {
                    Debug.log("Received updated privacy setting: " + setting + ":" + rule);
                    switch (setting) {
                    case TDLibAPI.SettingAllowChatInvites:
                        allowChatInvitesComboBox.currentIndex = rule;
                        break;
                    case TDLibAPI.SettingAllowFindingByPhoneNumber:
                        allowFindingByPhoneNumberComboBox.currentIndex = rule;
                        break;
                    case TDLibAPI.SettingShowLinkInForwardedMessages:
                        showLinkInForwardedMessagesComboBox.currentIndex = rule;
                        break;
                    case TDLibAPI.SettingShowPhoneNumber:
                        showPhoneNumberComboBox.currentIndex = rule;
                        break;
                    case TDLibAPI.SettingShowProfilePhoto:
                        showProfilePhotoComboBox.currentIndex = rule;
                        break;
                    case TDLibAPI.SettingShowStatus:
                        showStatusComboBox.currentIndex = rule;
                        break;
                    }
                }
            }
            ResponsiveGrid {
                ComboBox {
                    id: allowChatInvitesComboBox
                    width: parent.columnWidth
                    label: qsTr("Allow chat invites")
                    description: qsTr("Privacy setting for managing whether you can be invited to chats.")
                    menu: ContextMenu {
                        x: 0
                        width: allowChatInvitesComboBox.width

                        MenuItem {
                            text: qsTr("Yes")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingAllowChatInvites, TDLibAPI.RuleAllowAll);
                            }
                        }
                        MenuItem {
                            text: qsTr("Your contacts only")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingAllowChatInvites, TDLibAPI.RuleAllowContacts);
                            }
                        }
                        MenuItem {
                            text: qsTr("No")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingAllowChatInvites, TDLibAPI.RuleRestrictAll);
                            }
                        }
                    }

                    Component.onCompleted: {
                        currentIndex = tdData.getUserPrivacySettingRule(TDLibAPI.SettingAllowChatInvites);
                    }
                }

                ComboBox {
                    id: allowFindingByPhoneNumberComboBox
                    width: parent.columnWidth
                    label: qsTr("Allow finding by phone number")
                    description: qsTr("Privacy setting for managing whether you can be found by your phone number.")
                    menu: ContextMenu {
                        x: 0
                        width: allowFindingByPhoneNumberComboBox.width

                        MenuItem {
                            text: qsTr("Yes")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingAllowFindingByPhoneNumber, TDLibAPI.RuleAllowAll);
                            }
                        }
                        MenuItem {
                            text: qsTr("Your contacts only")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingAllowFindingByPhoneNumber, TDLibAPI.RuleAllowContacts);
                            }
                        }
                    }

                    Component.onCompleted: {
                        currentIndex = tdData.getUserPrivacySettingRule(TDLibAPI.SettingAllowFindingByPhoneNumber);
                    }
                }

                ComboBox {
                    id: showLinkInForwardedMessagesComboBox
                    width: parent.columnWidth
                    label: qsTr("Show link in forwarded messages")
                    description: qsTr("Privacy setting for managing whether a link to your account is included in forwarded messages.")
                    menu: ContextMenu {
                        x: 0
                        width: showLinkInForwardedMessagesComboBox.width

                        MenuItem {
                            text: qsTr("Yes")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowLinkInForwardedMessages, TDLibAPI.RuleAllowAll);
                            }
                        }
                        MenuItem {
                            text: qsTr("Your contacts only")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowLinkInForwardedMessages, TDLibAPI.RuleAllowContacts);
                            }
                        }
                        MenuItem {
                            text: qsTr("No")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowLinkInForwardedMessages, TDLibAPI.RuleRestrictAll);
                            }
                        }
                    }

                    Component.onCompleted: {
                        currentIndex = tdData.getUserPrivacySettingRule(TDLibAPI.SettingShowLinkInForwardedMessages);
                    }
                }

                ComboBox {
                    id: showPhoneNumberComboBox
                    width: parent.columnWidth
                    label: qsTr("Show phone number")
                    description: qsTr("Privacy setting for managing whether your phone number is visible.")
                    menu: ContextMenu {
                        x: 0
                        width: showPhoneNumberComboBox.width

                        MenuItem {
                            text: qsTr("Yes")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowPhoneNumber, TDLibAPI.RuleAllowAll);
                            }
                        }
                        MenuItem {
                            text: qsTr("Your contacts only")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowPhoneNumber, TDLibAPI.RuleAllowContacts);
                            }
                        }
                        MenuItem {
                            text: qsTr("No")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowPhoneNumber, TDLibAPI.RuleRestrictAll);
                            }
                        }
                    }

                    Component.onCompleted: {
                        currentIndex = tdData.getUserPrivacySettingRule(TDLibAPI.SettingShowPhoneNumber);
                    }
                }

                ComboBox {
                    id: showProfilePhotoComboBox
                    width: parent.columnWidth
                    label: qsTr("Show profile photo")
                    description: qsTr("Privacy setting for managing whether your profile photo is visible.")
                    menu: ContextMenu {
                        x: 0
                        width: showProfilePhotoComboBox.width

                        MenuItem {
                            text: qsTr("Yes")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowProfilePhoto, TDLibAPI.RuleAllowAll);
                            }
                        }
                        MenuItem {
                            text: qsTr("Your contacts only")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowProfilePhoto, TDLibAPI.RuleAllowContacts);
                            }
                        }
                        MenuItem {
                            text: qsTr("No")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowProfilePhoto, TDLibAPI.RuleRestrictAll);
                            }
                        }
                    }

                    Component.onCompleted: {
                        currentIndex = tdData.getUserPrivacySettingRule(TDLibAPI.SettingShowProfilePhoto);
                    }
                }

                ComboBox {
                    id: showStatusComboBox
                    width: parent.columnWidth
                    label: qsTr("Show status")
                    description: qsTr("Privacy setting for managing whether your online status is visible.")
                    menu: ContextMenu {
                        x: 0
                        width: showStatusComboBox.width

                        MenuItem {
                            text: qsTr("Yes")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowStatus, TDLibAPI.RuleAllowAll);
                            }
                        }
                        MenuItem {
                            text: qsTr("Your contacts only")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowStatus, TDLibAPI.RuleAllowContacts);
                            }
                        }
                        MenuItem {
                            text: qsTr("No")
                            onClicked: {
                                tdLibWrapper.setUserPrivacySettingRule(TDLibAPI.SettingShowStatus, TDLibAPI.RuleRestrictAll);
                            }
                        }
                    }

                    Component.onCompleted: {
                        currentIndex = tdData.getUserPrivacySettingRule(TDLibAPI.SettingShowStatus);
                    }
                }
            }

            SectionHeader { text: qsTr("Bots and websites") }

            TextSwitch {
                text: qsTr("Allow inline bots to access your location")
                description: qsTr("Prevent bots from showing you location-based results. This may break some bots")
                checked: appSettings.sendInlineLocation
                automaticCheck: false
                onClicked: appSettings.sendInlineLocation = !checked
            }

            Button {
                anchors {
                    topMargin: Theme.paddingMedium
                    bottomMargin: Theme.paddingMedium
                    horizontalCenter: parent.horizontalCenter
                }
                text: qsTr("Clear payment and shipping info")
                onClicked: pageStack.push(Qt.resolvedUrl("../../dialogs/ClearPaymentInfoDialog.qml"))
            }

            SectionHeader { text: qsTr("Links") }

            TextSwitch {
                text: qsTr("Ping proxies from links automatically")
                checked: appSettings.autoCheckProxyPing
                automaticCheck: false
                onClicked: appSettings.autoCheckProxyPing = !checked
            }

            SectionHeader { text: qsTr("Secret chats"); visible: false }

            TextSwitch {
                visible: false // TODO
                text: qsTr("Link Previews")
                description: qsTr("Link previews will be generated on Telegram servers. We do not store any data about the links you send.")
                checked: appSettings.secretLinkPreviews
                automaticCheck: false
                onClicked: appSettings.secretLinkPreviews = !checked
            }

            SectionHeader { text: qsTr("Delete my account") }

            ComboBox {
                id: accountTtlComboBox
                label: qsTr("If away for", "Delete my account")
                description: qsTr("If you don't come online at least once within this period, your account will be deleted along with all groups, messages and contacts.")
                property int days
                readonly property int monthCount: Math.floor(days / 30)

                value: days ? qsTr("%Ln month(s)", '', monthCount) : qsTr("Loading…")
                onMonthCountChanged: // For some reason, a binding doesn't work here
                    currentIndex = accountTtlRepeater.model.indexOf(monthCount)
                menu: ContextMenu {
                    Repeater {
                        id: accountTtlRepeater
                        model: [1, 3, 6, 12, 18, 24] // months
                        MenuItem {
                            text: qsTr("%Ln month(s)", '', modelData)
                            onClicked: {
                                accountTtlComboBox.days = modelData * 30
                                tdLibWrapper.setAccountTtl(accountTtlComboBox.days)
                            }
                        }
                    }
                }

                Connections {
                    target: tdLibWrapper
                    onAccountTtlReceived: accountTtlComboBox.days = days
                }
                Component.onCompleted: tdLibWrapper.getAccountTtl()
            }
        }
    }
}
