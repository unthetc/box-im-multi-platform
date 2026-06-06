// Core/UI/Component/TabNavigationBar.swift

import SwiftUI

/// Tab 页面导航栏组件

// - Chat List Navigation Bar

struct ChatListNavigationBar: View {
    @Binding var showSearch: Bool
    @Binding var searchText: String
    var onStartChat: () -> Void
    var onCreateGroup: () -> Void
    var onScan: () -> Void
    
    var body: some View {
        HStack(spacing: BoxImDimens.Spacing.lg) {
            // 搜索按钮
            Button(action: {
                showSearch.toggle()
                if !showSearch {
                    searchText = ""
                }
            }) {
                Image(systemName: showSearch ? BoxImIcons.Navigation.close : BoxImIcons.Navigation.search)
                    .foregroundColor(BoxImColors.Text.primary)
            }
            
            Menu {
                Button(BoxImStrings.Menu.startChat, action: onStartChat)
                Button(BoxImStrings.Menu.createGroup, action: onCreateGroup)
                Button(BoxImStrings.Menu.scan, action: onScan)
            } label: {
                Image(systemName: BoxImIcons.Navigation.add)
                    .foregroundColor(BoxImColors.Text.primary)
            }
        }
    }
}

// - Friend List Navigation Bar

struct FriendListNavigationBar: View {
    @Binding var showSearch: Bool
    @Binding var searchText: String
    var onAddFriend: () -> Void
    
    var body: some View {
        HStack(spacing: BoxImDimens.Spacing.lg) {
            // 搜索按钮
            Button(action: {
                showSearch.toggle()
                if !showSearch {
                    searchText = ""
                }
            }) {
                Image(systemName: showSearch ? BoxImIcons.Navigation.close : BoxImIcons.Navigation.search)
                    .foregroundColor(BoxImColors.Text.primary)
            }
            
            // 添加好友按钮
            Button(action: onAddFriend) {
                Image(systemName: BoxImIcons.Navigation.add)
                    .foregroundColor(BoxImColors.Text.primary)
            }
        }
    }
}

// - Group List Navigation Bar

struct GroupListNavigationBar: View {
    @Binding var showSearch: Bool
    @Binding var searchText: String
    var onCreateGroup: () -> Void
    
    var body: some View {
        HStack(spacing: BoxImDimens.Spacing.lg) {
            // 搜索按钮
            Button(action: {
                showSearch.toggle()
                if !showSearch {
                    searchText = ""
                }
            }) {
                Image(systemName: showSearch ? BoxImIcons.Navigation.close : BoxImIcons.Navigation.search)
                    .foregroundColor(BoxImColors.Text.primary)
            }
            
            // 创建群聊按钮
            Button(action: onCreateGroup) {
                Image(systemName: BoxImIcons.Navigation.add)
                    .foregroundColor(BoxImColors.Text.primary)
            }
        }
    }
}
