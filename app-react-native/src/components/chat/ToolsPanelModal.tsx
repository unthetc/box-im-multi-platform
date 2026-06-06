export type ChatType = 'PRIVATE' | 'GROUP' | 'SYSTEM';

interface ToolsPanelModalProps {
  visible: boolean;
  chatType: ChatType;
  onClose: () => void;
  onFile: () => void;
  onAlbum: () => void;
  onCamera: () => void;
  onVideo: () => void;
  onVoiceMessage: () => void;
  onReceipt?: () => void;
  onVideoCall?: () => void;
  onVoiceCall?: () => void;
  onGroupVideo?: () => void;
  isReceipt?: boolean;
}

const TOOL_SIZE = 54;

export function ToolsPanelModal({
  visible,
  chatType,
  onClose,
  onFile,
  onAlbum,
  onCamera,
  onVideo,
  onVoiceMessage,
  onReceipt,
  onVideoCall,
  onVoiceCall,
  onGroupVideo,
  isReceipt,
}: ToolsPanelModalProps) {
  const insets = useSafeAreaInsets();
  const slideAnim = useRef(new Animated.Value(300)).current;

  useEffect(() => {
    if (visible) {
      Animated.spring(slideAnim, {
        toValue: 0,
        useNativeDriver: true,
        tension: 65,
        friction: 11,
      }).start();
    } else {
      slideAnim.setValue(300);
    }
  }, [visible, slideAnim]);

  const { t } = useTranslation();
  const iconColor = 'rgba(0,0,0,0.8)';

  const tools: { icon: IconFontName; label: string; onPress: () => void }[] = [
    { icon: 'folder', label: t('chat.box.tools.file'), onPress: onFile },
    { icon: 'picture', label: t('chat.box.tools.album'), onPress: onAlbum },
    { icon: 'camera', label: t('chat.box.tools.camera'), onPress: onCamera },
    { icon: 'film', label: t('chat.box.tools.video'), onPress: onVideo },
    {
      icon: 'microphone',
      label: t('chat.box.tools.voiceMessage'),
      onPress: onVoiceMessage,
    },
  ];
  if (chatType === 'GROUP' && onReceipt) {
    tools.push({
      icon: 'receipt',
      label: t('chat.box.tools.receipt'),
      onPress: onReceipt,
    });
  }
  if (chatType === 'PRIVATE' && onVideoCall) {
    tools.push({
      icon: 'video',
      label: t('chat.box.tools.videoCall'),
      onPress: onVideoCall,
    });
  }
  if (chatType === 'PRIVATE' && onVoiceCall) {
    tools.push({
      icon: 'call',
      label: t('chat.box.tools.voiceCall'),
      onPress: onVoiceCall,
    });
  }
  if (chatType === 'GROUP' && onGroupVideo) {
    tools.push({
      icon: 'video',
      label: t('chat.box.tools.groupCall'),
      onPress: onGroupVideo,
    });
  }

  const runAndClose = (fn: () => void) => {
    onClose();
    fn();
  };

  return (
    <Modal
      visible={visible}
      transparent
      animationType="none"
      onRequestClose={onClose}
    >
      <Pressable style={styles.mask} onPress={onClose}>
        <Animated.View
          style={[
            styles.panel,
            {
              paddingBottom: insets.bottom + 24,
            },
            { transform: [{ translateY: slideAnim }] },
          ]}
          onStartShouldSetResponder={() => true}
        >
          <View style={styles.handle} />
          <View style={styles.toolsList}>
            {tools.map(t => (
              <TouchableOpacity
                key={t.label}
                style={styles.toolItem}
                activeOpacity={0.7}
                onPress={() => runAndClose(t.onPress)}
              >
                <View
                  style={[
                    styles.toolIconWrap,
                    t.icon === 'receipt' && isReceipt && styles.toolIconActive,
                  ]}
                >
                  <IconFontFallback name={t.icon} size={28} color={iconColor} />
                </View>
                <Text style={styles.toolName} numberOfLines={2}>
                  {t.label}
                </Text>
              </TouchableOpacity>
            ))}
          </View>
        </Animated.View>
      </Pressable>
    </Modal>
  );
}

const styles = StyleSheet.create({
  mask: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.4)',
    justifyContent: 'flex-end',
  },
  panel: {
    backgroundColor: colors.background,
    borderTopLeftRadius: 16,
    borderTopRightRadius: 16,
    paddingTop: 12,
    paddingHorizontal: 16,
  },
  handle: {
    width: 36,
    height: 4,
    borderRadius: 2,
    backgroundColor: colors.border,
    alignSelf: 'center',
    marginBottom: 16,
  },
  toolsList: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    alignContent: 'flex-start',
  },
  toolItem: {
    width: '25%',
    alignItems: 'center',
    paddingVertical: 12,
    marginBottom: 8,
  },
  toolIconWrap: {
    width: TOOL_SIZE,
    height: TOOL_SIZE,
    borderRadius: 10,
    backgroundColor: colors.card,
    justifyContent: 'center',
    alignItems: 'center',
    marginBottom: 6,
  },
  toolIconActive: {
    backgroundColor: colors.background,
  },
  toolName: {
    fontSize: 12,
    color: colors.textSecondary,
    textAlign: 'center',
    lineHeight: 16,
    minHeight: 36,
    marginTop: 2,
  },
});
