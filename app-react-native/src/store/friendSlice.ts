interface FriendState {
  friends: Friend[];
  requests: FriendRequest[];
}

const initialState: FriendState = {
  friends: [],
  requests: [],
};

export const loadFriends = createAsyncThunk('friend/loadFriends', async () => {
  const res = await friendApi.getFriendList();
  if (__DEV__) {
    // line no-console
    console.log('[loadFriends]', JSON.stringify({ code: res.code, count: Array.isArray(res.data) ? res.data.length : typeof res.data }));
  }
  if (res.code === 200 && res.data) return res.data as Friend[];
  return null;
});

export const loadRequests = createAsyncThunk('friend/loadRequests', async () => {
  const res = await friendApi.getFriendRequestList();
  if (res.code === 200 && res.data) return res.data as FriendRequest[];
  return null;
});

const friendSlice = createSlice({
  name: 'friend',
  initialState,
  reducers: {
    setFriends(state, action: PayloadAction<Friend[]>) {
      state.friends = action.payload;
    },
    setRequests(state, action: PayloadAction<FriendRequest[]>) {
      state.requests = action.payload;
    },
    addFriend(state, action: PayloadAction<Friend>) {
      const idx = state.friends.findIndex((f) => f.id === action.payload.id);
      if (idx >= 0) {
        state.friends[idx] = action.payload;
      } else {
        state.friends.push(action.payload);
      }
    },
      const { userId, online, terminal } = action.payload;
      const friend = state.friends.find(f => f.id === userId);
      if (!friend) return;
      friend.online = online;
      if (terminal != null) {
        friend.onlineTerminal = terminal;
      }
    },
    removeFriend(state, action: PayloadAction<number>) {
      const friend = state.friends.find((f) => f.id === action.payload);
      if (friend) friend.deleted = true;
    },
    updateFriend(state, action: PayloadAction<Friend>) {
      const idx = state.friends.findIndex((f) => f.id === action.payload.id);
      if (idx >= 0) Object.assign(state.friends[idx], action.payload);
    },
    addRequest(state, action: PayloadAction<FriendRequest>) {
      state.requests.unshift(action.payload);
    },
    removeRequest(state, action: PayloadAction<number>) {
      state.requests = state.requests.filter((r) => r.id !== action.payload);
    },
    clearFriend(state) {
      Object.assign(state, initialState);
    },
  },
  extraReducers: (builder) => {
    builder
      .addCase(loadFriends.fulfilled, (state, action) => {
        if (action.payload) state.friends = action.payload;
      })
      .addCase(loadRequests.fulfilled, (state, action) => {
        if (action.payload) state.requests = action.payload;
      });
  },
});

export const {
  setFriends,
  setRequests,
  addFriend,
  removeFriend,
  updateOnlineStatus,
  updateFriend,
  addRequest,
  removeRequest,
  clearFriend,
} = friendSlice.actions;

// --- Selectors ---

export const selectFriends = (state: { friend: FriendState }) => state.friend.friends;
export const selectRequests = (state: { friend: FriendState }) => state.friend.requests;

export const selectFriendById = (userId: number) => (state: { friend: FriendState }) =>
  state.friend.friends.find((f) => f.id === userId && !f.deleted);

export default friendSlice.reducer;
