type MessageHandler = (cmd: number, data: unknown) => void;
type ConnectedHandler = () => void;

export class WsDispatcher {
  private messageHandlers: MessageHandler[] = [];
  private connectedHandlers: ConnectedHandler[] = [];

  onMessage(handler: MessageHandler): () => void {
    this.messageHandlers.push(handler);
    return () => {
      this.messageHandlers = this.messageHandlers.filter(h => h !== handler);
    };
  }

  onConnected(handler: ConnectedHandler): () => void {
    this.connectedHandlers.push(handler);
    return () => {
      this.connectedHandlers = this.connectedHandlers.filter(h => h !== handler);
    };
  }

  emitMessage(cmd: number, data: unknown): void {
    this.messageHandlers.forEach(handler => {
      try {
        handler(cmd, data);
      } catch {
        // handler failures should not break dispatch loop
      }
    });
  }

  emitConnected(): void {
    this.connectedHandlers.forEach(handler => {
      try {
        handler();
      } catch {
        // handler failures should not break dispatch loop
      }
    });
  }
}

