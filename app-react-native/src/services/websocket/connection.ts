export interface WsConnectionHooks {
  onOpen: () => void;
  onPayload: (payload: { cmd?: number; data?: unknown }) => void;
  onClose: () => void;
}

interface ConnectOptions {
  url: string;
  accessToken: string;
}

const RECONNECT_DELAY = 10000;
const HEARTBEAT_INTERVAL = 20000;
const devId = Math.floor(Math.random() * 1000000);

export class WsConnection {
  private ws: WebSocket | null = null;
  private reconnectTimer: ReturnType<typeof setTimeout> | null = null;
  private heartbeatTimer: ReturnType<typeof setTimeout> | null = null;
  private currentUrl = '';
  private currentToken = '';
  private readonly hooks: WsConnectionHooks;

  constructor(hooks: WsConnectionHooks) {
    this.hooks = hooks;
  }

  connect(options: ConnectOptions): void {
    if (this.ws?.readyState === WebSocket.OPEN) return;
    this.currentUrl = options.url;
    this.currentToken = options.accessToken;
    const parsed =
      options.url.startsWith('wss') || options.url.startsWith('ws')
        ? options.url
        : `wss://${options.url}`


    this.ws = new WebSocket(parsed);
    this.ws.onopen = () => {
      if (this.reconnectTimer) {
        clearTimeout(this.reconnectTimer);
        this.reconnectTimer = null;
      }
      this.send({ cmd: 0, data: { accessToken: options.accessToken, devId } });
      this.hooks.onOpen();
    };
    this.ws.onmessage = event => {
      try {
        const payload = JSON.parse(event.data as string) as {
          cmd?: number;
          data?: unknown;
        };
        this.hooks.onPayload(payload);
      } catch {
        // ignore malformed payload
      }
    };
    this.ws.onclose = () => {
      this.ws = null;
      this.clearHeartbeat();
      this.hooks.onClose();
      if (this.currentUrl && this.currentToken) {
        this.reconnectTimer = setTimeout(() => {
          if (this.currentUrl && this.currentToken) {
            this.connect({
              url: this.currentUrl,
              accessToken: this.currentToken,
            });
          }
        }, RECONNECT_DELAY);
      }
    };
    this.ws.onerror = () => {};
  }

  disconnect(): void {
    this.currentUrl = '';
    this.currentToken = '';
    if (this.reconnectTimer) {
      clearTimeout(this.reconnectTimer);
      this.reconnectTimer = null;
    }
    this.clearHeartbeat();
    if (this.ws) {
      this.ws.close();
      this.ws = null;
    }
  }

  send(data: object): void {
    if (this.ws?.readyState === WebSocket.OPEN) {
      this.ws.send(JSON.stringify(data));
    }
  }

  isConnected(): boolean {
    return this.ws?.readyState === WebSocket.OPEN;
  }

  refreshHeartbeat(): void {
    this.clearHeartbeat();
    this.heartbeatTimer = setTimeout(() => {
      this.send({ cmd: 1, data: {} });
      this.refreshHeartbeat();
    }, HEARTBEAT_INTERVAL);
  }

  clearHeartbeat(): void {
    if (this.heartbeatTimer) {
      clearTimeout(this.heartbeatTimer);
      this.heartbeatTimer = null;
    }
  }
}

