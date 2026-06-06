import SwiftUI

struct BaseMemberSelectorItem: Identifiable, Equatable {
    let id: Int64
    let displayName: String
    let headImage: String?
    var online: Bool? = nil
    var disabled: Bool = false
    var locked: Bool = false
    var hidden: Bool = false
    var isOwner: Bool = false
    var isManager: Bool = false
    var isMuted: Bool = false
}

struct BaseMemberSelectorView: View {
    let title: String
    let items: [BaseMemberSelectorItem]
    let initialSelected: Set<Int64>
    var showSearch: Bool = true
    var showSelectedPreview: Bool = true
    var allowsMultiple: Bool = true
    var embedInNavigation: Bool = true
    var confirmButtonText: (Int) -> String = { String(format: L("member_selector_confirm"), $0) }
    var onResolveSelection: ((Set<Int64>, Int64, Bool) -> Set<Int64>?)? = nil
    let onCancel: () -> Void
    let onConfirm: ([Int64]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var searchText: String = ""
    @State private var selectedIds: Set<Int64>

    init(
        title: String,
        items: [BaseMemberSelectorItem],
        initialSelected: Set<Int64> = [],
        showSearch: Bool = true,
        showSelectedPreview: Bool = true,
        allowsMultiple: Bool = true,
        embedInNavigation: Bool = true,
        confirmButtonText: @escaping (Int) -> String = { String(format: L("member_selector_confirm"), $0) },
        onResolveSelection: ((Set<Int64>, Int64, Bool) -> Set<Int64>?)? = nil,
        onCancel: @escaping () -> Void,
        onConfirm: @escaping ([Int64]) -> Void
    ) {
        self.title = title
        self.items = items
        self.initialSelected = initialSelected
        self.showSearch = showSearch
        self.showSelectedPreview = showSelectedPreview
        self.allowsMultiple = allowsMultiple
        self.embedInNavigation = embedInNavigation
        self.confirmButtonText = confirmButtonText
        self.onResolveSelection = onResolveSelection
        self.onCancel = onCancel
        self.onConfirm = onConfirm
        _selectedIds = State(initialValue: initialSelected)
    }

    private var visibleItems: [BaseMemberSelectorItem] {
        items.filter { !$0.hidden }
    }

    private var filteredItems: [BaseMemberSelectorItem] {
        if searchText.isEmpty {
            return visibleItems
        }
        return visibleItems.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var selectedItems: [BaseMemberSelectorItem] {
        visibleItems.filter { selectedIds.contains($0.id) }
    }

    var body: some View {
        Group {
            if embedInNavigation {
                NavigationView {
                    contentView
                }
            } else {
                contentView
            }
        }
    }

    private var contentView: some View {
        VStack(spacing: 0) {
                if showSelectedPreview && !selectedItems.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: BoxImDimens.Spacing.sm) {
                            ForEach(selectedItems) { item in
                                VStack(spacing: 4) {
                                    AvatarView(url: item.headImage, size: 40, cornerRadius: 6, placeholder: .text(item.displayName))
                                    Text(item.displayName)
                                        .font(.system(size: BoxImDimens.TextSize.xs))
                                        .foregroundColor(BoxImColors.Text.secondary)
                                        .lineLimit(1)
                                        .frame(width: 56)
                                }
                            }
                        }
                        .padding(.horizontal, BoxImDimens.Content.paddingLg)
                        .padding(.vertical, BoxImDimens.Spacing.sm)
                    }
                    Divider()
                }

                if showSearch {
                    SearchBar(
                        text: $searchText,
                        placeholder: L("placeholder_search_member")
                    )
                    .padding(.horizontal, BoxImDimens.Content.paddingLg)
                    .padding(.vertical, BoxImDimens.Spacing.md)
                }

                List(filteredItems) { item in
                    let isSelected = selectedIds.contains(item.id)
                    let tags: [(String, Color)] = {
                        var result: [(String, Color)] = []
                        if item.isOwner { result.append((L("group_owner"), BoxImColors.Status.error)) }
                        if item.isManager { result.append((L("group_manager"), BoxImColors.Primary.main)) }
                        if item.isMuted { result.append((L("group_mute"), BoxImColors.Status.warning)) }
                        return result
                    }()
                    Button {
                        toggleSelection(item)
                    } label: {
                        MemberListRow(
                            headImage: item.headImage,
                            displayName: item.displayName,
                            nameColor: (item.disabled || item.locked) ? BoxImColors.Text.hint : BoxImColors.Text.primary,
                            tags: tags,
                            showOnline: item.online != nil,
                            online: item.online ?? false
                        ) {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(isSelected ? BoxImColors.Primary.main : BoxImColors.Text.hint)
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(item.disabled || item.locked)
                    .memberListRowInsets()
                }
                .listStyle(.plain)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(L("cancel")) {
                    onCancel()
                    dismiss()
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(confirmButtonText(selectedIds.count)) {
                    onConfirm(Array(selectedIds))
                    dismiss()
                }
                .disabled(selectedIds.isEmpty)
            }
        }
    }

    private func toggleSelection(_ item: BaseMemberSelectorItem) {
        if item.disabled || item.locked {
            return
        }
        let willSelect = !selectedIds.contains(item.id)
        if let resolved = onResolveSelection?(selectedIds, item.id, willSelect) {
            selectedIds = resolved
            return
        }
        if allowsMultiple {
            if willSelect {
                selectedIds.insert(item.id)
            } else {
                selectedIds.remove(item.id)
            }
        } else {
            selectedIds = willSelect ? [item.id] : []
        }
    }
}
