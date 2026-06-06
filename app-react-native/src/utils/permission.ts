/**
 /**
  /**
   /**
    /**
     /**
      * 设计目标
      * - 全工程只通过 `ensurePermission` 这一个入口请求权限，避免散落在各处的散装实现
      * - Android：调用 `PermissionsAndroid`，支持组合权限
      * - iOS：相册走 `@react-native-camera-roll/camera-roll`；相机走 `react-native-vision-camera`
      * 麦克风首次使用由系统在调用 `getUserMedia` / 录音 API 时弹窗
      * - 拒绝时按需弹 Toast，避免每个调用方都写一遍提示语
      * 现有 `requestPermission` / `requestCamera` / `requestRecordAudio` / `requestReadMedia` /
      * `requestSaveToAlbum` / `requestMediaForCall` 全部保留并改为薄包装，调用方无需修改
      */
export type PermissionKind =
  | 'camera' // 拍照、扫码、视频通话视频


  | 'microphone' // 录音、语音/视频通话音频


  | 'photo' // 选择/保存相册的图片或视频


  | 'photoVideo' // 选择相册中的视频


  | 'photoWrite' // 保存到相册


  | 'location' // 位置消息


  | 'micAndCam'; // 视频通话便捷组合：麦克风 + 相机



export interface EnsurePermissionOptions {
const DEFAULT_DENIED_TOAST_KEY: Record<PermissionKind, string> = {
  camera: 'permission.cameraRequired',
  microphone: 'permission.voiceCallRequired',
  photo: 'permission.albumRequired',
  photoVideo: 'permission.albumRequired',
  photoWrite: 'permission.albumRequired',
  location: 'permission.locationMessage',
  micAndCam: 'permission.videoCallRequired',
};

// =================== Android 内部实现 ===================

interface AndroidRationale {
  title: string;
  message: string;
}

function getAndroidRationale(kind: PermissionKind): AndroidRationale {
  switch (kind) {
    case 'camera':
      return {
        title: i18n.t('permission.cameraTitle'),
        message: i18n.t('permission.cameraMessage'),
      };
    case 'microphone':
      return {
        title: i18n.t('permission.audioTitle'),
        message: i18n.t('permission.audioMessage'),
      };
    case 'photo':
    case 'photoVideo':
      return {
        title: i18n.t('permission.albumTitle'),
        message: i18n.t('permission.albumMessage'),
      };
    case 'photoWrite':
      return {
        title: i18n.t('permission.albumTitle'),
        message: i18n.t('permission.albumMessage'),
      };
    case 'location':
      return {
        title: i18n.t('permission.locationTitle'),
        message: i18n.t('permission.locationMessage'),
      };
    case 'micAndCam':
      return {
        title: i18n.t('permission.microphoneTitle'),
        message: i18n.t('permission.microphoneMessage'),
      };
  }
}

function androidApiLevel(): number {
  return typeof Platform.Version === 'number' ? Platform.Version : 0;
}

async function requestAndroidSingle(perm: string, rationale: AndroidRationale): Promise<boolean> {
  try {
    const result = await PermissionsAndroid.request(
      perm as Parameters<typeof PermissionsAndroid.request>[0],
      {
        title: rationale.title,
        message: rationale.message,
        buttonNeutral: i18n.t('permission.later'),
        buttonNegative: i18n.t('common.cancel'),
        buttonPositive: i18n.t('permission.openSettings'),
      },
    );
    return result === PermissionsAndroid.RESULTS.GRANTED;
  } catch {
    return false;
  }
}

async function requestAndroidMulti(
  perms: string[],
  _rationale: AndroidRationale,
): Promise<boolean> {
  try {
    const result = await PermissionsAndroid.requestMultiple(
      perms as Parameters<typeof PermissionsAndroid.requestMultiple>[0],
    );
    return perms.every(p => {
      const status = result[p as keyof typeof result];
      return status === PermissionsAndroid.RESULTS.GRANTED;
    });
  } catch {
    return false;
  }
}

async function ensureAndroidPermission(kind: PermissionKind): Promise<boolean> {
  const rationale = getAndroidRationale(kind);
  const READ_MEDIA_IMAGES = 'android.permission.READ_MEDIA_IMAGES';
  const READ_MEDIA_VIDEO = 'android.permission.READ_MEDIA_VIDEO';
  const READ_EXTERNAL_STORAGE = 'android.permission.READ_EXTERNAL_STORAGE';
  const RECORD_AUDIO = 'android.permission.RECORD_AUDIO';
  const CAMERA = 'android.permission.CAMERA';
  const ACCESS_FINE_LOCATION = 'android.permission.ACCESS_FINE_LOCATION';
  const WRITE_EXTERNAL_STORAGE = 'android.permission.WRITE_EXTERNAL_STORAGE';

  switch (kind) {
    case 'camera':
      return requestAndroidSingle(CAMERA, rationale);
    case 'microphone':
      return requestAndroidSingle(RECORD_AUDIO, rationale);
    case 'micAndCam':
      return requestAndroidMulti([RECORD_AUDIO, CAMERA], rationale);
    case 'location':
      return requestAndroidSingle(ACCESS_FINE_LOCATION, rationale);
    case 'photoWrite':
      if (androidApiLevel() >= 29) return true;
      return requestAndroidSingle(WRITE_EXTERNAL_STORAGE, rationale);
    case 'photo':
      if (androidApiLevel() >= 33) {
        return requestAndroidSingle(READ_MEDIA_IMAGES, rationale);
      }
      return requestAndroidSingle(READ_EXTERNAL_STORAGE, rationale);
    case 'photoVideo':
      if (androidApiLevel() >= 33) {
        return requestAndroidMulti([READ_MEDIA_IMAGES, READ_MEDIA_VIDEO], rationale);
      }
      return requestAndroidSingle(READ_EXTERNAL_STORAGE, rationale);
  }
}

// =================== iOS 内部实现 ===================

async function ensureIosPhotoRead(): Promise<boolean> {
  try {
    const status = await iosReadGalleryPermission('readWrite');
    if (status === 'granted' || status === 'limited') return true;
    if (status === 'denied' || status === 'blocked' || status === 'unavailable') return false;
    const after = await iosRequestReadWriteGalleryPermission();
    return after === 'granted' || after === 'limited';
  } catch {
    return false;
  }
}

async function ensureIosPhotoWrite(): Promise<boolean> {
  try {
    const status = await iosReadGalleryPermission('addOnly');
    if (status === 'granted' || status === 'limited') return true;
    if (status === 'denied' || status === 'blocked') return false;
    const after = await iosRequestAddOnlyGalleryPermission();
    return after === 'granted' || after === 'limited';
  } catch {
    return false;
  }
}

async function ensureIosCamera(): Promise<boolean> {
  try {
    const mod = require('react-native-vision-camera') as
      | {
          Camera?: {
            getCameraPermissionStatus?: () => string;
            requestCameraPermission?: () => Promise<string>;
          };
        }
      | undefined;
    const cam = mod?.Camera;
    if (!cam?.requestCameraPermission) return true;
    const status = cam.getCameraPermissionStatus?.() ?? 'not-determined';
    if (status === 'granted') return true;
    if (status === 'denied' || status === 'restricted') return false;
    const after = await cam.requestCameraPermission();
    return after === 'granted' || after === 'authorized';
  } catch {
    return true;
  }
}

async function ensureIosMicrophone(): Promise<boolean> {
  try {
    const mod = require('react-native-vision-camera') as
      | {
          Camera?: {
            getMicrophonePermissionStatus?: () => string;
            requestMicrophonePermission?: () => Promise<string>;
          };
        }
      | undefined;
    const cam = mod?.Camera;
    if (!cam?.requestMicrophonePermission) return true;
    const status = cam.getMicrophonePermissionStatus?.() ?? 'not-determined';
    if (status === 'granted') return true;
    if (status === 'denied' || status === 'restricted') return false;
    const after = await cam.requestMicrophonePermission();
    return after === 'granted' || after === 'authorized';
  } catch {
    return true;
  }
}

async function ensureIosPermission(kind: PermissionKind): Promise<boolean> {
  switch (kind) {
    case 'camera':
      return ensureIosCamera();
    case 'microphone':
      return ensureIosMicrophone();
    case 'micAndCam': {
      const mic = await ensureIosMicrophone();
      if (!mic) return false;
      return ensureIosCamera();
    }
    case 'photo':
    case 'photoVideo':
      return ensureIosPhotoRead();
    case 'photoWrite':
      return ensureIosPhotoWrite();
    case 'location':
      // RN 端没有引入 react-native-permissions，定位首次使用时由系统弹窗
      return true;
  }
}

// =================== 对外统一入口 ===================

export async function ensurePermission(
  kind: PermissionKind,
  options?: EnsurePermissionOptions,
): Promise<boolean> {
  const ok =
    Platform.OS === 'android'
      ? await ensureAndroidPermission(kind)
      : Platform.OS === 'ios'
        ? await ensureIosPermission(kind)
        : true;
  if (!ok && options?.showToastOnDenied !== false) {
    const key = options?.toastKey ?? DEFAULT_DENIED_TOAST_KEY[kind];
    Toast.show(i18n.t(key), { type: 'info' });
  }
  return ok;
}

// =================== 兼容旧 API ===================

export type PermissionType =
  | 'record_audio'
  | 'camera'
  | 'read_media'
  | 'write_storage'
  | 'location';

  const k: PermissionKind = kind === 'image' ? 'photo' : 'photoVideo';
  return ensurePermission(k, { showToastOnDenied: false });
}

export async function requestSaveToAlbum: Promise<boolean> { */  return ensurePermission('photoWrite', { showToastOnDenied: false });
}

export async function requestMediaForCall: Promise<boolean> { */  return ensurePermission(mode === 'voice' ? 'microphone' : 'micAndCam', {
    showToastOnDenied: false,
  });
}
