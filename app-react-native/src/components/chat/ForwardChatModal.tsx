interface ForwardChatModalProps {
  visible: boolean;
  chats: Chat[];
  currentChatId: string;
  onSelect: (chat: Chat) => void;
  onClose: () => void;
}

export function ForwardChatModal({
  visible,
  chats,
  currentChatId,
  onSelect,
  onClose,
}: ForwardChatModalProps) {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const list = chats.filter(c => c.id !== currentChatId);

  return (
    <Modal visible={visible} transparent animationType="slide">
      <TouchableOpacity style={styles.mask} activeOpacity={1} onPress={onClose}>
        <View style={[styles.box, { paddingBottom: insets.bottom }]}>
          <View style={styles.header}>
            <Text style={styles.title}>{t('chat.forward.title')}</Text>
            <TouchableOpacity onPress={onClose}>
              <Text style={styles.cancel}>{t('common.cancel')}</Text>
            </TouchableOpacity>
          </View>
          <FlatList
            data={list}
            keyExtractor={item => item.id}
            renderItem={({ item }) => (
              <TouchableOpacity
                style={styles.row}
                onPress={() => {
                  onSelect(item);
                  onClose();
                }}
              >
                <Avatar
                  size={44}
                  radius={8}
                  name={item.showName || '?'}
                  style={styles.avatar}
                  textColor={colors.card}
                  backgroundColor={colors.primary}
                />
                <Text style={styles.name}>{item.showName}</Text>
              </TouchableOpacity>
            )}
            ListEmptyComponent={
              <Text style={styles.empty}>{t('chat.forward.empty')}</Text>
            }
          />
        </View>
      </TouchableOpacity>
    </Modal>
  );
}

const styles = StyleSheet.create({
  mask: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.5)',
    justifyContent: 'flex-end',
  },
  box: {
    backgroundColor: colors.card,
    borderTopLeftRadius: 12,
    borderTopRightRadius: 12,
    maxHeight: '70%',
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    padding: 16,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  title: { fontSize: 18, fontWeight: '600', color: colors.text },
  cancel: { fontSize: 16, color: colors.textSecondary },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    padding: 16,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  avatar: {
    marginRight: 12,
  },
  name: { fontSize: 16, color: colors.text },
  empty: { textAlign: 'center', color: colors.textSecondary, padding: 24 },
});
