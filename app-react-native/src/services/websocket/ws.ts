const dispatcher = new WsDispatcher();
const connection = new WsConnection({
  onOpen: () => {
    // connected event is emitted on cmd=0 ack to keep old behavior.
  },
  onPayload: payload => {
    const cmd = payload.cmd ?? 0;
    if (__DEV__ && cmd >= 2) {
      // line no-console
      console.log(
        '[WS] 收到消息 cmd=',
        cmd,
        'data=',
        JSON.stringify(payload.data).slice(0, 120),
      );
    }
    if (cmd === 0) {
      connection.refreshHeartbeat();
      dispatcher.emitConnected();
      dispatcher.emitMessage(0, payload.data ?? payload);
    } else if (cmd === 1) {
      connection.refreshHeartbeat();
    } else {
      dispatcher.emitMessage(cmd, payload.data ?? payload);
    }
  },
  onClose: () => {
    connection.clearHeartbeat();
  },
});

export function connect(url: string, accessToken: string): void {
  connection.connect({ url, accessToken });
}

export function disconnect(): void {
  connection.disconnect();
}

export function onMessage(handler: MessageHandler): () => void {
  return dispatcher.onMessage(handler);
}

export function onConnected(callback: () => void): () => void {
  return dispatcher.onConnected(callback);
}

export function send(data: object): void {
  connection.send(data);
}

export function isConnected(): boolean {
  return connection.isConnected();
}
