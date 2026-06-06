const audioRecorder = new AudioRecorderPlayer();
const CANCEL_THRESHOLD = 40;

export interface HoldToTalkResult {
  path: string;
  durationSec: number;
}

interface HoldToTalkViewProps {
  onSend: (result: HoldToTalkResult) => void;
  style?: object;
}

export function HoldToTalkView({ onSend, style }: HoldToTalkViewProps) {
  const { t } = useTranslation();
  const [isRecording, setIsRecording] = useState(false);
  const [recordSecs, setRecordSecs] = useState(0);
  const [slideToCancel, setSlideToCancel] = useState(false);
  const startYRef = useRef(0);
  const recordPathRef = useRef<string | null>(null);
  const touchActiveRef = useRef(false);
  const slideToCancelRef = useRef(false);
  const recordSecsRef = useRef(0);
  const isRecordingRef = useRef(false);
  slideToCancelRef.current = slideToCancel;
  recordSecsRef.current = recordSecs;
  isRecordingRef.current = isRecording;

  const startRecording = async () => {
    const ok = await requestRecordAudio();
    if (!ok) return;
    if (!touchActiveRef.current) return;
    try {
      recordPathRef.current = null;
      const path = await audioRecorder.startRecorder();
      recordPathRef.current = path;
      audioRecorder.addRecordBackListener(e => {
        setRecordSecs(Math.floor(e.currentPosition / 1000));
      });
      setIsRecording(true);
      setSlideToCancel(false);
    } catch {
      setIsRecording(false);
    }
  };

  const stopRecording = (cancel: boolean) => {
    if (!isRecordingRef.current) return;
    audioRecorder.removeRecordBackListener();
    audioRecorder
      .stopRecorder()
      .then(result => {
        const path =
          (typeof result === 'string' ? result : '') ||
          recordPathRef.current ||
          '';
        const durationSec = Math.max(1, recordSecsRef.current);
        setIsRecording(false);
        setRecordSecs(0);
        recordPathRef.current = null;
        if (!cancel && path && durationSec >= 1) {
          onSend({ path, durationSec });
        }
      })
      .catch(() => {
        setIsRecording(false);
        setRecordSecs(0);
      });
  };

  const panResponder = useRef(
    PanResponder.create({
      onStartShouldSetPanResponder: () => true,
      onMoveShouldSetPanResponder: () => isRecordingRef.current,
      onMoveShouldSetPanResponderCapture: () => isRecordingRef.current,
      onPanResponderGrant: (evt: { nativeEvent: { pageY: number } }) => {
        startYRef.current = evt.nativeEvent.pageY;
        slideToCancelRef.current = false;
        touchActiveRef.current = true;
        startRecording();
      },
      onPanResponderMove: (evt: { nativeEvent: { pageY: number } }) => {
        if (!isRecordingRef.current) return;
        const deltaY = startYRef.current - evt.nativeEvent.pageY;
        const shouldCancel = deltaY > CANCEL_THRESHOLD;
        slideToCancelRef.current = shouldCancel;
        setSlideToCancel(shouldCancel);
      },
      onPanResponderRelease: () => {
        touchActiveRef.current = false;
        const cancel = slideToCancelRef.current;
        stopRecording(cancel);
      },
      onPanResponderTerminate: () => {
        touchActiveRef.current = false;
        stopRecording(true);
      },
    }),
  ).current;

  return (
    <>
      <View
        style={[
          styles.holdArea,
          isRecording && styles.holdAreaRecording,
          style,
        ]}
        {...panResponder.panHandlers}
      >
        <Text
          style={[styles.holdText, isRecording && styles.holdTextRecording]}
        >
          {isRecording
            ? t('component.voice.release')
            : t('component.voice.hold')}
        </Text>
      </View>
      {isRecording ? (
        <Modal visible transparent animationType="fade" statusBarTranslucent>
          <View style={styles.overlay} pointerEvents="none">
            <View style={styles.overlayCard}>
              <View style={styles.overlayWave}>
                {[0, 1, 2, 3, 4, 5, 6].map(i => (
                  <View
                    key={i}
                    style={[
                      styles.waveBar,
                      slideToCancel && styles.waveBarCancel,
                    ]}
                  />
                ))}
              </View>
              <Text style={styles.overlayTime}>
                {Math.floor(recordSecs / 60)}:
                {(recordSecs % 60).toString().padStart(2, '0')}
              </Text>
              <Text
                style={[
                  styles.overlayHint,
                  slideToCancel && styles.overlayHintCancel,
                ]}
              >
                {slideToCancel
                  ? t('component.voice.cancel')
                  : t('component.voice.cancelHint')}
              </Text>
            </View>
          </View>
        </Modal>
      ) : null}
    </>
  );
}

const styles = StyleSheet.create({
  holdArea: {
    flex: 1,
    minHeight: 40,
    maxHeight: 100,
    justifyContent: 'center',
    alignItems: 'center',
    backgroundColor: colors.border,
    borderRadius: 20,
    marginHorizontal: 4,
  },
  holdAreaRecording: {
    backgroundColor: colors.primary,
  },
  holdText: {
    fontSize: 16,
    color: colors.textSecondary,
  },
  holdTextRecording: {
    color: colors.card,
  },
  overlay: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    backgroundColor: 'rgba(0,0,0,0.35)',
  },
  overlayCard: {
    backgroundColor: 'rgba(255,255,255,0.96)',
    borderRadius: 16,
    paddingVertical: 24,
    paddingHorizontal: 36,
    alignItems: 'center',
    minWidth: 240,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.15,
    shadowRadius: 12,
    elevation: 8,
  },
  overlayWave: {
    flexDirection: 'row',
    alignItems: 'flex-end',
    justifyContent: 'center',
    height: 40,
    marginBottom: 12,
    gap: 4,
  },
  waveBar: {
    width: 4,
    height: 20,
    borderRadius: 2,
    backgroundColor: colors.primary,
    opacity: 0.8,
  },
  waveBarCancel: {
    backgroundColor: colors.danger,
  },
  overlayTime: {
    fontSize: 28,
    color: colors.primary,
    fontVariant: ['tabular-nums'],
    marginBottom: 8,
  },
  overlayHint: {
    fontSize: 14,
    color: colors.textSecondary,
    textAlign: 'center',
  },
  overlayHintCancel: {
    color: colors.danger,
    fontWeight: '600',
  },
});
