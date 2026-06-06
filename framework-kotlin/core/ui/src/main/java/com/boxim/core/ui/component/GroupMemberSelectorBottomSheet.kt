package com.boxim.core.ui.component

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CheckboxDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.unit.dp
import com.boxim.core.ui.R
import com.boxim.core.ui.theme.BoxImColors
import com.boxim.core.ui.theme.BoxImDimens

enum class MemberSelectorMode {
    AT, SHARE_GROUP, VIEW_ALL, INVITE, REMOVE, MUTE, UNMUTE, GROUP_CALL
}

enum class MemberSelectorSelection {
    SINGLE, MULTIPLE
}

data class MemberSelectorConfig(
    val mode: MemberSelectorMode = MemberSelectorMode.VIEW_ALL,
    val selection: MemberSelectorSelection = MemberSelectorSelection.MULTIPLE,
    val showSearch: Boolean = true,
    val showSelectedPreview: Boolean = true,
    val maxSelect: Int = 50,
    val title: String? = null,
    val confirmText: String? = null
)

fun interface MemberSelectionPolicy {
    fun resolveSelection(
        currentSelection: Set<Long>,
        member: SelectableMemberItem,
        willSelect: Boolean
    ): Set<Long>
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun GroupMemberSelectorBottomSheet(
    visible: Boolean,
    members: List<SelectableMemberItem>,
    config: MemberSelectorConfig = MemberSelectorConfig(),
    onDismiss: () -> Unit,
    onConfirm: (List<Long>) -> Unit,
    selectionPolicy: MemberSelectionPolicy? = null
) {
    if (!visible) return

    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = BoxImColors.Background.white
    ) {
        MemberSelectorContent(
            members = members,
            config = config,
            onConfirm = onConfirm,
            selectionPolicy = selectionPolicy
        )
    }
}

@Composable
fun MemberSelectorContent(
    members: List<SelectableMemberItem>,
    config: MemberSelectorConfig = MemberSelectorConfig(),
    onConfirm: (List<Long>) -> Unit,
    selectionPolicy: MemberSelectionPolicy? = null,
    modifier: Modifier = Modifier
) {
    var searchText by remember { mutableStateOf("") }
    val visibleMembers = remember(members) { members.filter { !it.hide } }
    val defaultSelectedIds = remember(visibleMembers) {
        visibleMembers.filter { it.checked }.map { it.userId }.toSet()
    }
    var selectedMemberIds by remember(visibleMembers) { mutableStateOf(defaultSelectedIds) }

    val checkedMembers = remember(visibleMembers, selectedMemberIds) {
        visibleMembers.filter { it.userId in selectedMemberIds }
    }
    val filteredMembers = remember(visibleMembers, searchText, config.showSearch) {
        if (!config.showSearch || searchText.isBlank()) {
            visibleMembers
        } else {
            visibleMembers.filter { member ->
                member.showNickName.contains(searchText, ignoreCase = true)
            }
        }
    }
    val lockedIds = remember(visibleMembers) {
        visibleMembers.filter { it.locked }.map { it.userId }.toSet()
    }
    val titleText = config.title ?: stringResource(R.string.group_select_member)
    val confirmText = config.confirmText ?: stringResource(R.string.confirm_count, checkedMembers.size)

    fun toggleMember(member: SelectableMemberItem) {
        if (member.locked) return
        val isSelected = member.userId in selectedMemberIds
        val willSelect = !isSelected
        val resolvedByPolicy = selectionPolicy?.resolveSelection(selectedMemberIds, member, willSelect)
        if (resolvedByPolicy != null) {
            selectedMemberIds = resolvedByPolicy
            return
        }

        if (config.selection == MemberSelectorSelection.SINGLE) {
            selectedMemberIds = if (willSelect) setOf(member.userId) else emptySet()
            return
        }

        val nextSelection = selectedMemberIds.toMutableSet()
        if (willSelect) {
            if (config.maxSelect <= 0 || nextSelection.size < config.maxSelect) {
                nextSelection.add(member.userId)
            }
        } else {
            nextSelection.remove(member.userId)
        }
        selectedMemberIds = nextSelection
    }

    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = BoxImDimens.Content.padding)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = titleText,
                style = MaterialTheme.typography.titleMedium,
                color = BoxImColors.Text.primary,
                modifier = Modifier.weight(1f)
            )
            Row(
                horizontalArrangement = Arrangement.spacedBy(BoxImDimens.Spacing.sm),
                verticalAlignment = Alignment.CenterVertically
            ) {
                OutlinedButton(
                    onClick = { selectedMemberIds = selectedMemberIds.intersect(lockedIds) },
                    modifier = Modifier
                        .defaultMinSize(minHeight = BoxImDimens.Button.heightMd)
                        .heightIn(min = BoxImDimens.Button.heightMd)
                ) {
                    Text(
                        text = stringResource(R.string.clear_btn),
                        style = MaterialTheme.typography.labelMedium.copy(
                            fontSize = BoxImDimens.TextSize.xs,
                            lineHeight = BoxImDimens.TextSize.sm,
                            platformStyle = PlatformTextStyle(includeFontPadding = true)
                        )
                    )
                }
                Button(
                    onClick = { onConfirm(checkedMembers.map { it.userId }) },
                    enabled = checkedMembers.isNotEmpty(),
                    modifier = Modifier
                        .defaultMinSize(minHeight = BoxImDimens.Button.heightMd)
                        .heightIn(min = BoxImDimens.Button.heightMd),
                    colors = ButtonDefaults.buttonColors(containerColor = BoxImColors.Primary.main)
                ) {
                    Text(
                        text = confirmText,
                        style = MaterialTheme.typography.labelMedium.copy(
                            fontSize = BoxImDimens.TextSize.xs,
                            lineHeight = BoxImDimens.TextSize.sm,
                            platformStyle = PlatformTextStyle(includeFontPadding = true)
                        )
                    )
                }
            }
        }

        Spacer(modifier = Modifier.height(BoxImDimens.Spacing.md))

        if (config.showSelectedPreview && checkedMembers.isNotEmpty()) {
            LazyRow(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(BoxImDimens.Avatar.lg + BoxImDimens.Spacing.md),
                horizontalArrangement = Arrangement.spacedBy(BoxImDimens.Spacing.sm)
            ) {
                items(items = checkedMembers, key = { it.userId }) { member ->
                    Avatar(
                        url = member.headImage,
                        name = member.showNickName,
                        size = BoxImDimens.Avatar.md,
                        modifier = Modifier.padding(BoxImDimens.Spacing.xxs)
                    )
                }
            }
            Spacer(modifier = Modifier.height(BoxImDimens.Spacing.md))
            HorizontalDivider(color = BoxImColors.Background.surfaceVariant)
            Spacer(modifier = Modifier.height(BoxImDimens.Spacing.md))
        }

        if (config.showSearch) {
            BoxImSearchBar(
                value = searchText,
                onValueChange = { searchText = it },
                placeholder = stringResource(R.string.search_member_hint),
                prominent = true,
                modifier = Modifier.fillMaxWidth()
            )
            Spacer(modifier = Modifier.height(BoxImDimens.Spacing.md))
        }

        LazyColumn(
            modifier = Modifier
                .fillMaxWidth()
                .heightIn(min = 220.dp, max = 420.dp)
                .clip(RoundedCornerShape(BoxImDimens.Radius.card))
                .background(BoxImColors.Background.surface)
        ) {
            items(items = filteredMembers, key = { it.userId }) { member ->
                val isSelected = member.userId in selectedMemberIds
                val tags = buildList {
                    if (!member.companyName.isNullOrEmpty()) {
                        add("@${member.companyName}" to BoxImColors.Text.secondary)
                    }
                    if (member.isOwner) add(stringResource(R.string.group_owner_tag) to BoxImColors.Status.error)
                    if (member.isMe) add(stringResource(R.string.me_tag) to BoxImColors.Primary.main)
                    if (member.isManager) add(stringResource(R.string.manager_tag) to BoxImColors.Primary.main)
                    if (member.isMuted) add(stringResource(R.string.muted_tag) to BoxImColors.Status.warning)
                }
                MemberListRow(
                    headImage = member.headImage,
                    displayName = member.showNickName,
                    avatarSize = BoxImDimens.Avatar.md,
                    showOnline = true,
                    online = member.online,
                    tags = tags,
                    showDivider = true,
                    trailingContent = {
                        Checkbox(
                            checked = isSelected,
                            onCheckedChange = { toggleMember(member) },
                            enabled = !member.locked,
                            colors = CheckboxDefaults.colors(
                                checkedColor = BoxImColors.Primary.main
                            )
                        )
                    },
                    onClick = { toggleMember(member) }
                )
            }
        }

    }
}

data class SelectableMemberItem(
    val userId: Long,
    val showNickName: String,
    val headImage: String?,
    val online: Boolean = false,
    val companyName: String? = null,
    val isOwner: Boolean = false,
    val isMe: Boolean = false,
    val isManager: Boolean = false,
    val isMuted: Boolean = false,
    val checked: Boolean = false,
    val locked: Boolean = false,
    val hide: Boolean = false
)
