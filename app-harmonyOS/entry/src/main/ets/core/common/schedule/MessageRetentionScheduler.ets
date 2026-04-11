
import { TokenManager } from '../manager/TokenManager';
import { getAppContext } from '../AppContextHolder';
import { chatRepository } from '../../../feature/chat/data/repository/ChatRepositoryImpl';
import { SelfDestructPreferences } from '../preferences/SelfDestructPreferences';
import { SelfDestructTimerContract as C } from '../preferences/SelfDestructTimerContract';

export function runMessageRetentionIfNeeded(): void {
  void runSelfDestructExpiryAsync();
}

async function runSelfDestructExpiryAsync(): Promise<void> {
  if (getAppContext() == null) {
    return;
  }
  if (TokenManager.getUserId() <= 0) {
    return;
  }
  const state = await SelfDestructPreferences.loadState();
  if (state.option === C.OPTION_OFF || state.expiryMs <= 0) {
    return;
  }
  if (Date.now() < state.expiryMs) {
    return;
  }
  try {
    await chatRepository.clearAllLocalMessagesAndChats();
    await SelfDestructPreferences.resetAfterClear();
  } catch (_) {
  }
}
