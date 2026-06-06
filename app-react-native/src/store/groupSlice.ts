interface GroupState {
  groups: Group[];
}

const initialState: GroupState = {
  groups: [],
};

export const loadGroups = createAsyncThunk('group/loadGroups', async () => {
  const res = await groupApi.getGroupList();
  if (__DEV__) {
    // line no-console
    console.log('[loadGroups]', JSON.stringify({ code: res.code, count: Array.isArray(res.data) ? res.data.length : typeof res.data }));
  }
  if (res.code === 200 && res.data) return res.data as Group[];
  return null;
});

const groupSlice = createSlice({
  name: 'group',
  initialState,
  reducers: {
    setGroups(state, action: PayloadAction<Group[]>) {
      state.groups = action.payload;
    },
    addGroup(state, action: PayloadAction<Group>) {
      const idx = state.groups.findIndex((g) => g.id === action.payload.id);
      if (idx >= 0) {
        Object.assign(state.groups[idx], action.payload);
      } else {
        state.groups.push(action.payload);
      }
    },
    removeGroup(state, action: PayloadAction<number>) {
      const group = state.groups.find((g) => g.id === action.payload);
      if (group) group.quit = true;
    },
    updateGroup(state, action: PayloadAction<Group>) {
      const idx = state.groups.findIndex((g) => g.id === action.payload.id);
      if (idx >= 0) Object.assign(state.groups[idx], action.payload);
    },
    clearGroup(state) {
      Object.assign(state, initialState);
    },
  },
  extraReducers: (builder) => {
    builder.addCase(loadGroups.fulfilled, (state, action) => {
      if (action.payload) state.groups = action.payload;
    });
  },
});

export const { setGroups, addGroup, removeGroup, updateGroup, clearGroup } =
  groupSlice.actions;

// --- Selectors ---

export const selectGroups = (state: { group: GroupState }) => state.group.groups;

export const selectGroupById = (groupId: number) => (state: { group: GroupState }) =>
  state.group.groups.find((g) => g.id === groupId && !g.quit);

export default groupSlice.reducer;
