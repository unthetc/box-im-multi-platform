import React, { useEffect } from 'react';
import {
  FlatList,
  Modal,
  Pressable,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import { useTranslation } from 'react-i18next';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { MemberListRow } from '../common/MemberListRow';
import { ThemedTextInput } from '../common/ThemedTextInput';
import { colors } from '../../theme/colors';
import {
  type MemberSelectorItem,
  type MemberSelectorMode,
  useMemberSelector,
} from './useMemberSelector';

interface BaseMemberSelectorModalProps {
  visible: boolean;
  title: string;
  mode: MemberSelectorMode;
  items: MemberSelectorItem[];
  initialSelected?: number[];
  multiple?: boolean;
  showSearch?: boolean;
  showSelectedPreview?: boolean;
  maxSelect?: number;
  confirmText?: string;
  searchPlaceholder?: string;
  atAllId?: number;
  onConfirm: (userIds: number[]) => void;
  onClose: () => void;
}

export function BaseMemberSelectorModal({
  visible,
  title,
  mode,
  items,
  initialSelected = [],
  multiple = true,
  showSearch = true,
  showSelectedPreview = true,
  maxSelect = 0,
  confirmText,
  searchPlaceholder,
  atAllId = -1,
  onConfirm,
  onClose,
}: BaseMemberSelectorModalProps) {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const {
    searchText,
    setSearchText,
    selectedIds,
    selectedCount,
    filteredItems,
    selectedItems,
    toggleSelect,
    clearSelection,
  } = useMemberSelector({
    items,
    mode,
    multiple,
    maxSelect,
    initialSelected,
    atAllId,
  });

  useEffect(() => {
    if (!visible) {
      return;
    }
    setSearchText('');
  }, [visible, setSearchText]);

  if (!visible) {
    return null;
  }

  return (
    <Modal
      visible={visible}
      transparent
      animationType="slide"
      onRequestClose={onClose}
    >
      <View
        style={[styles.mask, { paddingTop: insets.top }]}
      >
        <Pressable style={styles.maskPressArea} onPress={onClose} />
        <View style={styles.sheet}>
          <View style={styles.header}>
            <Text style={styles.title}>{title}</Text>
            <View style={styles.headerActions}>
              <TouchableOpacity
                style={styles.cleanBtn}
                onPress={clearSelection}
              >
                <Text style={styles.cleanBtnText}>{t('common.clear')}</Text>
              </TouchableOpacity>
              <TouchableOpacity
                style={[
                  styles.confirmBtn,
                  selectedCount === 0 && styles.confirmBtnDisabled,
                ]}
                onPress={() => {
                  onConfirm(Array.from(selectedIds));
                  onClose();
                }}
                disabled={selectedCount === 0}
              >
                <Text style={styles.confirmBtnText}>
                  {confirmText ??
                    t('common.confirmWithCount', { count: selectedCount })}
                </Text>
              </TouchableOpacity>
            </View>
          </View>

          {mode === 'GROUP_CALL' && maxSelect > 0 ? (
            <Text style={styles.limitHint}>
              {t('call.groupMaxReached', { max: maxSelect + 1 })}
            </Text>
          ) : null}

          {showSelectedPreview && selectedItems.length > 0 ? (
            <FlatList
              horizontal
              data={selectedItems}
              keyExtractor={item => `selected-${item.id}`}
              contentContainerStyle={styles.previewList}
              renderItem={({ item }) => (
                <View style={styles.previewItem}>
                  <Text style={styles.previewText} numberOfLines={1}>
                    {item.displayName}
                  </Text>
                </View>
              )}
            />
          ) : null}

          {showSearch ? (
            <View style={styles.searchWrap}>
              <ThemedTextInput
                variant="plain"
                value={searchText}
                onChangeText={setSearchText}
                style={styles.searchInput}
                placeholder={searchPlaceholder ?? t('group.members.search')}
              />
            </View>
          ) : null}

          <FlatList
            data={filteredItems}
            keyExtractor={item => String(item.id)}
            renderItem={({ item }) => (
              <MemberListRow
                item={{
                  id: item.id,
                  displayName: item.displayName,
                  avatarUrl: item.avatarUrl ?? null,
                  disabled: item.disabled || item.locked,
                  selected: selectedIds.has(item.id),
                  isOwner: item.isOwner,
                  isManager: item.isManager,
                  isMuted: item.isMuted,
                  showOnline: mode === 'GROUP_CALL',
                  online: item.online ?? false,
                }}
                showCheckbox
                onPress={() => toggleSelect(item.id)}
              />
            )}
            ListEmptyComponent={
              <Text style={styles.emptyText}>{t('group.members.empty')}</Text>
            }
            style={styles.list}
          />

          <TouchableOpacity
            style={[styles.cancelBar, { paddingBottom: 12 + insets.bottom }]}
            onPress={onClose}
          >
            <Text style={styles.cancelText}>{t('common.cancel')}</Text>
          </TouchableOpacity>
        </View>
      </View>
    </Modal>
  );
}

const styles = StyleSheet.create({
  mask: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.45)',
    justifyContent: 'flex-end',
  },
  maskPressArea: {
    ...StyleSheet.absoluteFillObject,
  },
  sheet: {
    backgroundColor: colors.card,
    borderTopLeftRadius: 16,
    borderTopRightRadius: 16,
    maxHeight: '88%',
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 16,
    paddingVertical: 12,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.border,
  },
  title: { fontSize: 17, fontWeight: '600', color: colors.text },
  limitHint: {
    marginTop: 4,
    marginHorizontal: 16,
    fontSize: 12,
    color: colors.textSecondary,
  },
  headerActions: { flexDirection: 'row', alignItems: 'center', gap: 8 },
  cleanBtn: {
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: colors.border,
    borderRadius: 6,
    paddingHorizontal: 10,
    paddingVertical: 6,
  },
  cleanBtnText: { color: colors.textSecondary, fontSize: 13 },
  confirmBtn: {
    backgroundColor: colors.primary,
    borderRadius: 6,
    paddingHorizontal: 10,
    paddingVertical: 6,
  },
  confirmBtnDisabled: { opacity: 0.5 },
  confirmBtnText: { color: colors.card, fontSize: 13, fontWeight: '500' },
  previewList: { paddingHorizontal: 12, paddingVertical: 8, gap: 8 },
  previewItem: {
    backgroundColor: colors.border,
    borderRadius: 14,
    paddingHorizontal: 10,
    paddingVertical: 4,
  },
  previewText: { fontSize: 12, color: colors.textSecondary, maxWidth: 72 },
  searchWrap: {
    flexDirection: 'row',
    alignItems: 'center',
    marginHorizontal: 12,
    marginBottom: 8,
    marginTop: 4,
    backgroundColor: colors.border,
    borderRadius: 18,
    paddingHorizontal: 12,
    height: 36,
  },
  searchInput: {
    flex: 1,
    fontSize: 14,
    color: colors.text,
    paddingVertical: 0,
    height: 36,
  },
  list: { maxHeight: 420 },
  emptyText: {
    textAlign: 'center',
    color: colors.textSecondary,
    marginTop: 20,
  },
  cancelBar: {
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: colors.border,
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 12,
  },
  cancelText: { color: colors.textSecondary, fontSize: 15 },
});
