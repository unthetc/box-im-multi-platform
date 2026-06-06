import React, { useEffect, useMemo, useState } from 'react';
import { Dimensions, Modal, Pressable, StyleSheet, Text, View } from 'react-native';
import type { ActionSheetOption } from '../../components/common/ActionSheet';
import { colors } from '../../theme/colors';
import { spacing, borderRadius } from '../../theme/spacing';
import { IconFontFallback, type IconFontName } from '../../components/common/IconFont';

const SCREEN_SAFE_INSET = 60
const MENU_ROW_HEIGHT = 44;
const MENU_PADDING_V = 8;
const MENU_PADDING_H = 8;

export interface MessageContextMenuAnchor {
  x: number;
  y: number;
  messageLayout?: { left: number; top: number; width: number; height: number };
}

interface Props {
  anchor: MessageContextMenuAnchor;
  options: ActionSheetOption[];
  onClose: () => void;
}

function chunkOptions<T>(arr: T[], size: number): T[][] {
  const out: T[][] = [];
  for (let i = 0; i < arr.length; i += size) {
    out.push(arr.slice(i, i + size));
  }
  return out;
}

export function MessageContextMenu({ anchor, options, onClose }: Props) {
    const t = setTimeout(() => setOverlayDismissEnabled(true), 320);
    return () => clearTimeout(t);
  }, [anchor.x, anchor.y, anchor.messageLayout?.left, anchor.messageLayout?.top]);

  const { width: screenW, height: screenH } = Dimensions.get('window');

  const rows = useMemo(
    () => chunkOptions(options, MAX_COLS),
    [options],
  );

  const layout = useMemo(() => {
    const count = options.length;
    if (count === 0) return null;

    const menuWidth = Math.min(
      innerWidth + MENU_PADDING_H * 2,
      screenW - SCREEN_SAFE_INSET * 2,
    );
    const menuHeight =
      rows.length * MENU_ROW_HEIGHT + MENU_PADDING_V * 2;

      const { left: bubbleLeft, top: bubbleTop, width: bubbleW, height: bubbleH } =
        anchor.messageLayout;
      const spaceAbove = bubbleTop;
      const spaceBelow = screenH - (bubbleTop + bubbleH);
      const showBelow = spaceBelow >= spaceAbove;

      let top: number;
      if (showBelow) {
        top = bubbleTop + bubbleH + 8;
      } else {
        top = bubbleTop - menuHeight - 8;
      }
      if (top < spacing.sm) top = spacing.sm;
      if (top + menuHeight > screenH - spacing.sm)
        top = screenH - menuHeight - spacing.sm;

      let left = bubbleLeft + (bubbleW - menuWidth) / 2;
      if (left < safeLeft) left = safeLeft;
      if (left + menuWidth > safeRight) left = safeRight - menuWidth;

      return { top, left, width: menuWidth, height: menuHeight };
    }

    const spaceAbove = anchor.y;
    const spaceBelow = screenH - anchor.y;
    const showBelow = spaceBelow >= spaceAbove;

    let top = showBelow ? anchor.y + 8 : anchor.y - menuHeight - 8;
    if (top < spacing.sm) top = spacing.sm;
    if (top + menuHeight > screenH - spacing.sm)
      top = screenH - menuHeight - spacing.sm;

    let left = anchor.x - menuWidth / 2;
    if (left < safeLeft) left = safeLeft;
    if (left + menuWidth > safeRight) left = safeRight - menuWidth;

    return { top, left, width: menuWidth, height: menuHeight };
  }, [
    anchor.x,
    anchor.y,
    anchor.messageLayout,
    options.length,
    rows.length,
    screenH,
    screenW,
  ]);

  if (options.length === 0 || !layout) return null;

  return (
    <Modal transparent visible animationType="fade" onRequestClose={onClose}>
      <Pressable
        style={styles.overlay}
        onPress={overlayDismissEnabled ? onClose : undefined}
      >
        <View
          style={[
            styles.menu,
            {
              top: layout.top,
              left: layout.left,
              width: layout.width,
              minHeight: layout.height,
            },
          ]}
        >
          {rows.map((row, rowIndex) => (
            <View key={rowIndex} style={styles.menuRow}>
              {row.map((opt, colIndex) => (
                <Pressable
                  key={`${rowIndex}-${colIndex}`}
                  style={styles.itemCell}
                  onPress={() => {
                    onClose();
                    opt.onPress();
                  }}
                >
                  <IconFontFallback
                    name={(opt.menuIcon ?? mapLabelToIcon(opt.label)) as IconFontName}
                    size={16}
                    color={opt.destructive ? colors.danger : colors.card}
                  />
                  <Text
                    style={[
                      styles.textHorizontal,
                      opt.destructive && { color: colors.danger },
                    ]}
                    numberOfLines={1}
                  >
                    {opt.label}
                  </Text>
                </Pressable>
              ))}
            </View>
          ))}
        </View>
      </Pressable>
    </Modal>
  );
}

const styles = StyleSheet.create({
  overlay: {
    flex: 1,
  },
  menu: {
    position: 'absolute',
    flexDirection: 'column',
    alignItems: 'stretch',
    borderRadius: borderRadius.lg,
    backgroundColor: 'rgba(0,0,0,0.92)',
    paddingHorizontal: MENU_PADDING_H,
    paddingVertical: MENU_PADDING_V,
  },
  menuRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'flex-start',
    height: MENU_ROW_HEIGHT,
  },
  itemCell: {
    width: ITEM_WIDTH,
    alignItems: 'center',
    justifyContent: 'center',
  },
  textHorizontal: {
    marginTop: 2,
    fontSize: 10,
    color: colors.card,
    maxWidth: ITEM_WIDTH - 4,
  },
});
