interface EmojiPickerModalProps {
  visible: boolean;
  onSelect: (code: string) => void;
  onClose: () => void;
}

const COLUMNS = 8;
const H_PADDING = 16;
const CELL_SIZE = (Dimensions.get('window').width - H_PADDING) / COLUMNS;

export function EmojiPickerModal({ visible, onSelect, onClose }: EmojiPickerModalProps) {
  const insets = useSafeAreaInsets();

  const renderItem = ({ item }: { item: string }) => (
    <TouchableOpacity
      style={[styles.emojiItem, { width: CELL_SIZE, height: CELL_SIZE }]}
      activeOpacity={0.6}
      onPress={() => {
        onSelect(toEmojiCode(item));
      }}
    >
      <Text style={styles.emojiText} numberOfLines={1}>
        {toUnicode(item)}
      </Text>
    </TouchableOpacity>
  );

  return (
    <Modal
      visible={visible}
      transparent
      animationType="slide"
      onRequestClose={onClose}
    >
      <Pressable style={styles.mask} onPress={onClose}>
        <Pressable
          style={[styles.panel, { paddingBottom: insets.bottom + 8 }]}
          onPress={(e) => e.stopPropagation()}
        >
          <View style={styles.handle} />
          <FlatList
            data={EMOJI_TEXT_LIST}
            keyExtractor={(item) => item}
            renderItem={renderItem}
            numColumns={COLUMNS}
            contentContainerStyle={styles.grid}
            showsVerticalScrollIndicator={false}
          />
        </Pressable>
      </Pressable>
    </Modal>
  );
}

const styles = StyleSheet.create({
  mask: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.35)',
    justifyContent: 'flex-end',
  },
  panel: {
    backgroundColor: colors.background,
    borderTopLeftRadius: 16,
    borderTopRightRadius: 16,
    maxHeight: '45%',
    paddingTop: 8,
  },
  handle: {
    width: 36,
    height: 4,
    borderRadius: 2,
    backgroundColor: colors.border,
    alignSelf: 'center',
    marginBottom: 8,
  },
  grid: {
    paddingHorizontal: 8,
    paddingBottom: 8,
  },
  emojiItem: {
    justifyContent: 'center',
    alignItems: 'center',
    borderRadius: 8,
  },
  emojiText: {
    fontSize: 28,
    textAlign: 'center',
  },
});
