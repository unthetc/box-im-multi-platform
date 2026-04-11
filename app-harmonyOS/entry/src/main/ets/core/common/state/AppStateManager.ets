
import { MessageHandler } from './MessageHandler';
import { log } from '../util/Logger';

type OfflineLoader = () => Promise<void>;

class AppStateManagerImpl {
  private initialized: boolean = false;
  private offlineLoader: OfflineLoader | null = null;
  
  private offlineBootstrapPromise: Promise<void> | null = null;

  isInitialized(): boolean {
    return this.initialized;
  }

  setInitialized(value: boolean): void {
    this.initialized = value;
  }

  registerOfflineMessagesLoader(loader: OfflineLoader): void {
    this.offlineLoader = loader;
  }

  
  async onWebSocketConnected(): Promise<void> {
    if (this.offlineBootstrapPromise != null) {
      log('Offline', 'onWebSocketConnected coalesced (already running)');
      await this.offlineBootstrapPromise;
      return;
    }
    this.offlineBootstrapPromise = this.runOfflineBootstrap();
    try {
      await this.offlineBootstrapPromise;
    } finally {
      this.offlineBootstrapPromise = null;
    }
  }

  private async runOfflineBootstrap(): Promise<void> {
    log('Offline', 'AppStateManager.onWebSocketConnected start');
    MessageHandler.setBuffering(true);
    try {
      if (this.offlineLoader) {
        await this.offlineLoader();
      }
    } finally {
      MessageHandler.setBuffering(false);
      this.initialized = true;
      MessageHandler.flushBufferedMessages();
      log('Offline', 'AppStateManager.onWebSocketConnected done');
    }
  }

  notifyRefreshChats(): void {
    
  }

  notifyRefreshFriends(): void {
  }

  notifyRefreshGroups(): void {
  }
}

export const AppStateManager = new AppStateManagerImpl();
