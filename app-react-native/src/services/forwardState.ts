export interface ForwardMessageItem {
  type: number;
  content: string;
}

export type ForwardSelectorKind = 'forward_message' | 'merge_forward';

interface ForwardState {
  items: ForwardMessageItem[];
  kind: ForwardSelectorKind;
}

let forwardState: ForwardState | null = null;

export function setForwardState(
  items: ForwardMessageItem[],
  kind: ForwardSelectorKind,
) {
  forwardState = { items, kind };
}

export function getForwardState(): ForwardState | null {
  return forwardState;
}

export function getForwardMessages(): ForwardMessageItem[] | null {
  return forwardState?.items ?? null;
}

export function getForwardSelectorKind(): ForwardSelectorKind | null {
  return forwardState?.kind ?? null;
}

export function clearForwardState() {
  forwardState = null;
}

export function clearForwardMessages() {
  clearForwardState();
}
