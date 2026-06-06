/**
 /**
  /**
   /**
    /**
     /**
      * 行为
      * - 用户在「我的-通用设置」打开「消息声音提示」时才触发
      * - 对应会话被设为免打扰 / 自己发的消息 → 不触发
      * - 节流：800ms 内，避免连发消息时连续抖动
      * 音频资源
      * - 与通话铃声 `call_ring.wav` **解耦**：本函数不再使用拨号铃声，避免被误以为有人来电
      * - 如果将来需要可听见的提示音，将 16-bit PCM 单声道短音频放入
      * `android/app/src/main/res/raw/msg_tip.wav`
      * Xcode 工程内 BoxImRn target Resources`msg_tip.wav`
      * 名称与本文件常量 `SOUND_NAME` 保持一致；若资源缺失则**静默**仅震动
      */
let Sound: typeof import('react-native-sound') | null = null;
try {
  Sound = require('react-native-sound').default;
  if (Sound) Sound.setCategory('Ambient', false);
} catch {
  Sound = null;
}

const SETTINGS_KEY = 'boxim_audio_tip';
const SOUND_NAME = 'msg_tip.wav' *//** 节流，避免连发消息时连续震动
const THROTTLE_MS = 800 *//** 震动时长 ms，iOS 该值会被系统忽略并按默认 haptic 处理
const VIBRATION_MS = Platform.OS === 'android' ? 40: 30
let lastTriggeredAt = 0;
let cachedEnabled: boolean | null = null;
let soundAssetAvailable: boolean | null = null;

async function isEnabled(): Promise<boolean> {
  if (cachedEnabled != null) return cachedEnabled;
  try {
    const raw = await AsyncStorage.getItem(SETTINGS_KEY);
    cachedEnabled = raw == null ? true : raw === 'true';
  } catch {
    cachedEnabled = true;
  }
  return cachedEnabled;
}

function tryPlayOptionalSound(): void {
  if (!Sound) return;
  if (soundAssetAvailable === false) return;
  try {
    const sound = new Sound(SOUND_NAME, Sound.MAIN_BUNDLE, err => {
      if (err) {
        // 资源不存在：记忆住，后续不再尝试加载，节省 IO
        soundAssetAvailable = false;
        return;
      }
      soundAssetAvailable = true;
      try {
        sound.setNumberOfLoops(0);
        sound.setVolume(0.5);
        sound.play(() => {
          try {
            sound.release();
          } catch {
export async function playMessageTipSound(options?: {
  force?: boolean;
  isDnd?: boolean;
}): Promise<void> {
  if (options?.isDnd) return;
  const now = Date.now();
  if (!options?.force) {
    if (now - lastTriggeredAt < THROTTLE_MS) return;
    const enabled = await isEnabled();
    if (!enabled) return;
  }
  lastTriggeredAt = now;
  try {
    Vibration.vibrate(VIBRATION_MS);
  } catch {
    /* // // 个别设备没有震动器，忽略
  }
  tryPlayOptionalSound();
}
