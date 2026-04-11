
import abilityAccessCtrl from '@ohos.abilityAccessCtrl';
import common from '@ohos.app.ability.common';
import fs from '@ohos.file.fs';
import media from '@ohos.multimedia.media';
import { getAppContext } from '../AppContextHolder';

const MIC_PERM = 'ohos.permission.MICROPHONE';

let active: VoiceRecorderSession | null = null;

let startingPromise: Promise<void> | null = null;

export async function ensureMicrophonePermission(): Promise<boolean> {
  const ctx = getAppContext() as common.UIAbilityContext | null;
  if (ctx == null) {
    return false;
  }
  const at = abilityAccessCtrl.createAtManager();
  try {
    const r = await at.requestPermissionsFromUser(ctx, [MIC_PERM]);
    return r.authResults.length > 0 && r.authResults[0] === 0;
  } catch {
    return false;
  }
}


export async function startVoiceRecording(): Promise<void> {
  if (active != null) {
    return;
  }
  if (startingPromise != null) {
    await startingPromise;
    return;
  }
  const ok = await ensureMicrophonePermission();
  if (!ok) {
    throw new Error('mic_denied');
  }
  const ctx = getAppContext() as common.UIAbilityContext | null;
  if (ctx == null || ctx.cacheDir == null || ctx.cacheDir.length === 0) {
    throw new Error('no_context');
  }
  const path = `${ctx.cacheDir}/boxim_voice_${Date.now()}.m4a`;
  const session = new VoiceRecorderSession(path);
  const p = session.prepareAndStart().then((): void => {
    active = session;
  });
  startingPromise = p;
  try {
    await p;
  } catch (e) {
    throw e instanceof Error ? e : new Error('start_record_failed');
  } finally {
    startingPromise = null;
  }
}

export class VoiceStopFileResult {
  fileUri: string;
  durationSec: number;
  constructor(fileUri: string, durationSec: number) {
    this.fileUri = fileUri;
    this.durationSec = durationSec;
  }
}

export type VoiceStopResult = 'none' | 'short' | VoiceStopFileResult;

export async function stopVoiceRecording(): Promise<VoiceStopResult> {
  if (startingPromise != null) {
    try {
      await startingPromise;
    } catch (_e) {
    }
  }
  if (active == null) {
    return 'none';
  }
  const s = active;
  active = null;
  return await s.stopAndRelease();
}

export async function cancelVoiceRecording(): Promise<void> {
  if (startingPromise != null) {
    try {
      await startingPromise;
    } catch (_e) {
    }
  }
  if (active == null) {
    return;
  }
  const s = active;
  active = null;
  await s.cancelAndRelease();
}

class VoiceRecorderSession {
  private readonly path: string;
  private recorder: media.AVRecorder | null = null;
  private file: fs.File | null = null;
  private startMs: number = 0;

  constructor(path: string) {
    this.path = path;
  }

  async prepareAndStart(): Promise<void> {
    try {
      this.file = fs.openSync(this.path, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE);
    } catch (e) {
      throw e instanceof Error ? e : new Error('open_record_file_failed');
    }

    let av: media.AVRecorder;
    try {
      av = await media.createAVRecorder();
    } catch (e) {
      this.closeFile();
      throw e instanceof Error ? e : new Error('create_recorder_failed');
    }
    this.recorder = av;

    const fd = this.file.fd;
    const url = `fd://${fd}`;
    const avProfile: media.AVRecorderProfile = {
      audioBitrate: 64000,
      audioChannels: 1,
      audioCodec: media.CodecMimeType.AUDIO_AAC,
      audioSampleRate: 44100,
      fileFormat: media.ContainerFormatType.CFT_MPEG_4A
    };
    const avConfig: media.AVRecorderConfig = {
      audioSourceType: media.AudioSourceType.AUDIO_SOURCE_TYPE_MIC,
      profile: avProfile,
      url: url
    };

    try {
      await av.prepare(avConfig);
      await av.start();
      this.startMs = Date.now();
    } catch (e) {
      await this.releaseRecorder();
      this.closeFile();
      throw e instanceof Error ? e : new Error('start_record_failed');
    }
  }

  async stopAndRelease(): Promise<VoiceStopResult> {
    const endMs = Date.now();
    const durMs = endMs - this.startMs;
    await this.releaseRecorder();
    this.closeFile();
    const p = this.path;
    if (durMs < 1000) {
      try {
        fs.unlinkSync(p);
      } catch (_e) {
      }
      return 'short';
    }
    const durationSec = Math.max(1, Math.round(durMs / 1000));
    try {
      fs.accessSync(p);
    } catch (_e) {
      return 'none';
    }
    return new VoiceStopFileResult(p, durationSec);
  }

  async cancelAndRelease(): Promise<void> {
    await this.releaseRecorder();
    this.closeFile();
    try {
      fs.unlinkSync(this.path);
    } catch (_e) {
    }
  }

  private async releaseRecorder(): Promise<void> {
    const av = this.recorder;
    this.recorder = null;
    if (av == null) {
      return;
    }
    try {
      await av.stop();
    } catch (_e) {
    }
    try {
      await av.release();
    } catch (_e) {
    }
  }

  private closeFile(): void {
    const f = this.file;
    this.file = null;
    if (f != null) {
      try {
        fs.closeSync(f);
      } catch (_e) {
      }
    }
  }
}
