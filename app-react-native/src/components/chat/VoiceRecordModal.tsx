const audioRecorderPlayer = new AudioRecorderPlayer();

export interface VoiceRecordResult {
  path: string;
  durationSec: number;
}

interface VoiceRecordModalProps {
  visible: boolean;
  onSend: (result: VoiceRecordResult) => void;
  onCancel: () => void;
}

export function VoiceRecordModal({
  visible,
  onSend,
  onCancel,
}: VoiceRecordModalProps) {
  const { t } = useTranslation();
  const [recordSecs, setRecordSecs] = useState(0);
  const [isRecording, setIsRecording] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const recordPathRef = useRef<string | null>(null);

  const startRecord = async () => {
    const ok = await requestRecordAudio();
    if (!ok) return;
    setIsLoading(true);
    try {
      recordPathRef.current = null;
      const path = await audioRecorderPlayer.startRecorder();
      recordPathRef.current = path;
      audioRecorderPlayer.addRecordBackListener(e => {
        setRecordSecs(Math.floor(e.currentPosition / 1000));
      });
      setIsRecording(true);
    } catch {
      setIsRecording(false);
    } finally {
      setIsLoading(false);
    }
  };

  const stopRecord = async (send: boolean) => {
    if (!isRecording) return;
    setIsLoading(true);
    try {
      const result = await audioRecorderPlayer.stopRecorder();
      audioRecorderPlayer.removeRecordBackListener();
      setIsRecording(false);
      const path =
        (typeof result === 'string' ? result : '') ||
        recordPathRef.current ||
        '';
      const durationSec = Math.max(1, recordSecs);
      if (send && path) {
        onSend({ path, durationSec });
      } else {
        onCancel();
      }
    } catch {
      setIsRecording(false);
      onCancel();
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    if (visible && !isRecording && !isLoading) {
      setRecordSecs(0);
      recordPathRef.current = null;
      startRecord();
    }
  }, [visible]);

  if (!visible) return null;

  return (
    <Modal
      transparent
      visible={visible}
      animationType="fade"
      onRequestClose={() => {
        if (isRecording) stopRecord(false);
        else onCancel();
      }}
    >
      <View style={styles.mask}>
        <View style={styles.box}>
          <Text style={styles.title}>{t('component.voiceRecord.title')}</Text>
          <Text style={styles.time}>
            {Math.floor(recordSecs / 60)}:
            {(recordSecs % 60).toString().padStart(2, '0')}
          </Text>
          <Text style={styles.hint}>
            {isRecording
              ? t('component.voiceRecord.recording')
              : t('component.voiceRecord.processing')}
          </Text>
          <View style={styles.buttons}>
            <TouchableOpacity
              style={[styles.btn, styles.cancelBtn]}
              onPress={() => stopRecord(false)}
              disabled={isLoading}
            >
              <Text style={styles.cancelBtnText}>{t('common.cancel')}</Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={[styles.btn, styles.sendBtn]}
              onPress={() => stopRecord(true)}
              disabled={isLoading}
            >
              <Text style={styles.sendBtnText}>{t('chat.box.send')}</Text>
            </TouchableOpacity>
          </View>
        </View>
      </View>
    </Modal>
  );
}

const styles = StyleSheet.create({
  mask: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.5)',
    justifyContent: 'center',
    alignItems: 'center',
  },
  box: {
    backgroundColor: colors.card,
    borderRadius: 12,
    padding: 24,
    minWidth: 260,
    alignItems: 'center',
  },
  title: {
    fontSize: 18,
    fontWeight: '600',
    color: colors.text,
    marginBottom: 12,
  },
  time: {
    fontSize: 28,
    color: colors.primary,
    marginBottom: 8,
    fontVariant: ['tabular-nums'],
  },
  hint: { fontSize: 14, color: colors.textSecondary, marginBottom: 20 },
  buttons: { flexDirection: 'row', gap: 12 },
  btn: { paddingVertical: 10, paddingHorizontal: 24, borderRadius: 8 },
  cancelBtn: { backgroundColor: colors.border },
  cancelBtnText: { color: colors.textSecondary, fontSize: 16 },
  sendBtn: { backgroundColor: colors.primary },
  sendBtnText: { color: colors.card, fontSize: 16 },
});
