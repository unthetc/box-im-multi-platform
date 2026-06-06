import { useEffect, useMemo, useState } from 'react';

export type MemberSelectorMode =
  | 'AT'
  | 'SHARE_GROUP'
  | 'VIEW_ALL'
  | 'INVITE'
  | 'REMOVE'
  | 'MUTE'
  | 'UNMUTE'
  | 'GROUP_CALL';

export interface MemberSelectorItem {
  id: number;
  displayName: string;
  avatarUrl?: string | null;
  disabled?: boolean;
  selected?: boolean;
  locked?: boolean;
  hidden?: boolean;
  isOwner?: boolean;
  isManager?: boolean;
  isMuted?: boolean;
interface UseMemberSelectorOptions {
  items: MemberSelectorItem[];
  mode: MemberSelectorMode;
  multiple?: boolean;
  maxSelect?: number;
  initialSelected?: number[];
  atAllId?: number;
}

interface UseMemberSelectorResult {
  searchText: string;
  setSearchText: (text: string) => void;
  selectedIds: Set<number>;
  selectedCount: number;
  filteredItems: MemberSelectorItem[];
  selectedItems: MemberSelectorItem[];
  toggleSelect: (id: number) => void;
  clearSelection: () => void;
}

export function useMemberSelector({
  items,
  mode,
  multiple = true,
  maxSelect = 0,
  initialSelected = [],
  atAllId = -1,
}: UseMemberSelectorOptions): UseMemberSelectorResult {
  const [searchText, setSearchText] = useState('');
  const [selectedIds, setSelectedIds] = useState<Set<number>>(new Set(initialSelected));
  const initialSelectedKey = useMemo(() => {
    return [...initialSelected].sort((a, b) => a - b).join(',');
  }, [initialSelected]);

  useEffect(() => {
    const nextSet = new Set(initialSelected);
    setSelectedIds((prev) => {
      if (prev.size !== nextSet.size) return nextSet;
      for (const id of nextSet) {
        if (!prev.has(id)) return nextSet;
      }
      return prev;
    });
  }, [initialSelectedKey]);

  const visibleItems = useMemo(
    () => items.filter((item) => !item.hidden),
    [items]
  );

  const filteredItems = useMemo(() => {
    if (!searchText.trim()) return visibleItems;
    const keyword = searchText.trim().toLowerCase();
    return visibleItems.filter((item) => item.displayName.toLowerCase().includes(keyword));
  }, [searchText, visibleItems]);

  const selectedItems = useMemo(
    () => visibleItems.filter((item) => selectedIds.has(item.id)),
    [visibleItems, selectedIds]
  );

  const toggleSelect = (id: number) => {
    const target = visibleItems.find((item) => item.id === id);
    if (!target || target.disabled || target.locked) return;

    setSelectedIds((prev) => {
      const next = new Set(prev);
      const willSelect = !next.has(id);

      if (mode === 'AT') {
        if (id === atAllId) {
          if (willSelect) return new Set([atAllId]);
          next.delete(atAllId);
          return next;
        }
        next.delete(atAllId);
      }

      if (!multiple) {
        if (willSelect) return new Set([id]);
        return new Set();
      }

      if (willSelect) {
        if (maxSelect > 0 && next.size >= maxSelect) return next;
        next.add(id);
      } else {
        next.delete(id);
      }
      return next;
    });
  };

  const clearSelection = () => {
    const lockedSelected = visibleItems
      .filter((item) => item.locked && selectedIds.has(item.id))
      .map((item) => item.id);
    setSelectedIds(new Set(lockedSelected));
  };

  return {
    searchText,
    setSearchText,
    selectedIds,
    selectedCount: selectedIds.size,
    filteredItems,
    selectedItems,
    toggleSelect,
    clearSelection,
  };
}
