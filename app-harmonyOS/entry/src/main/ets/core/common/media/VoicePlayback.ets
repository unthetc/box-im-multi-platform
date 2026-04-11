
import fs from '@ohos.file.fs';
import media from '@ohos.multimedia.media';
import fileUri from '@ohos.file.fileuri';

let activePlayer: media.AVPlayer | null = null;
let activeMessageId: number = -1;
let activeVoiceFile: fs.File | null = null;
let playStateCallback: ((msgId: number, playing: boolean) => void) | null = null;

export function setPlayStateCallback(cb: ((msgId: number, playing: boolean) => void) | null): void {
  playStateCallback = cb;
}

export function getPlayingMessageId(): number {
  return activePlayer != null ? activeMessageId : -1;
}

function closeVoiceFile(): void {
  if (activeVoiceFile == null) {
    return;
  }
  try {
    fs.closeSync(activeVoiceFile);
  } catch (_e) {
  }
  activeVoiceFile = null;
}

export async function stopVoicePlayback(): Promise<void> {
  if (activePlayer == null) {
    closeVoiceFile();
    return;
  }
  const prevId = activeMessageId;
  const p = activePlayer;
  activePlayer = null;
  activeMessageId = -1;
  closeVoiceFile();
  try {
    await p.stop();
  } catch (_e) {
  }
  try {
    p.release();
  } catch (_e) {
  }
  if (playStateCallback != null && prevId > 0) {
    playStateCallback(prevId, false);
  }
}

function normalizeAvState(state: string | Object | undefined): string {
  if (typeof state === 'string') {
    return state;
  }
  return state != null ? String(state) : '';
}

type VoiceAttemptResult = 'playback_finished' | 'failed_before_play';

function playVoiceAttempt(path: string, msgId: number, useFd: boolean): Promise<VoiceAttemptResult> {
  return new Promise<VoiceAttemptResult>((resolve) => {
    let settled = false;
    let playStarted = false;
    const finish = (r: VoiceAttemptResult): void => {
      if (settled) {
        return;
      }
      settled = true;
      void stopVoicePlayback();
      resolve(r);
    };

    void (async (): Promise<void> => {
      let av: media.AVPlayer;
      try {
        av = await media.createAVPlayer();
      } catch (_e) {
        finish('failed_before_play');
        return;
      }
      activePlayer = av;
      activeMessageId = msgId;

      av.on('error', (): void => {
        if (!playStarted) {
          finish('failed_before_play');
        } else {
          finish('playback_finished');
        }
      });
      av.on('endOfStream', (): void => {
        finish('playback_finished');
      });
      av.on('stateChange', async (state: string, _reason: media.StateChangeReason): Promise<void> => {
        if (av !== activePlayer) {
          return;
        }
        const st = normalizeAvState(state);
        if (st === 'initialized') {
          try {
            await av.prepare();
          } catch (_e) {
            finish('failed_before_play');
            return;
          }
          if (av !== activePlayer) {
            return;
          }
        } else if (st === 'prepared') {
          try {
            await av.play();
          } catch (_e) {
            finish('failed_before_play');
            return;
          }
          if (av !== activePlayer) {
            return;
          }
          playStarted = true;
          if (playStateCallback != null && msgId > 0) {
            playStateCallback(msgId, true);
          }
        } else if (st === 'error') {
          if (!playStarted) {
            finish('failed_before_play');
          } else {
            finish('playback_finished');
          }
        }
      });

      try {
        if (useFd) {
          const st = fs.statSync(path);
          if (st.size <= 0) {
            finish('failed_before_play');
            return;
          }
          const file = fs.openSync(path, fs.OpenMode.READ_ONLY);
          activeVoiceFile = file;
          av.fdSrc = { fd: file.fd, offset: 0, length: st.size };
        } else {
          let playUri: string;
          try {
            playUri = fileUri.getUriFromPath(path);
          } catch (_e) {
            playUri = path.startsWith('/') ? `file://${path}` : path;
          }
          av.url = playUri;
        }
      } catch (_e) {
        finish('failed_before_play');
      }
    })();
  });
}

export async function playVoiceFromPath(filePath: string, msgId: number = -1): Promise<void> {
  await stopVoicePlayback();
  let path = filePath.trim();
  if (path.length === 0) {
    return;
  }
  if (path.startsWith('file://')) {
    path = path.substring('file://'.length);
  }

  let r = await playVoiceAttempt(path, msgId, false);
  if (r === 'failed_before_play') {
    r = await playVoiceAttempt(path, msgId, true);
  }
  if (r === 'failed_before_play') {
    return;
  }
}
