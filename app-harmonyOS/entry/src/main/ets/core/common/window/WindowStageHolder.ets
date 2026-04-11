import window from '@ohos.window';

let currentStage: window.WindowStage | null = null;

export function setWindowStage(stage: window.WindowStage): void {
  currentStage = stage;
}

export function getWindowStage(): window.WindowStage | null {
  return currentStage;
}

