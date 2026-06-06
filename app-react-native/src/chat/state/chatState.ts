export interface ChatUiState {
  isAtBottom: boolean;
  highlightedMessageId: number | null;
  quoteMessageId: number | null;
  showEmojiPicker: boolean;
  showTools: boolean;
  showSearch: boolean;
  searchKeyword: string;
  uploadProgress: Record<string, number>;
}

export function createInitialChatUiState(): ChatUiState {
  return {
    isAtBottom: true,
    highlightedMessageId: null,
    quoteMessageId: null,
    showEmojiPicker: false,
    showTools: false,
    showSearch: false,
    searchKeyword: '',
    uploadProgress: {},
  };
}
