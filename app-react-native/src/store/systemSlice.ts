import { createAsyncThunk, createSlice } from '@reduxjs/toolkit';
import * as systemApi from '../services/api/system';
import type { SystemConfig } from '../types/system';

interface SystemState {
  config: SystemConfig | null;
  loading: boolean;
  loaded: boolean;
}

const initialState: SystemState = {
  config: null,
  loading: false,
  loaded: false,
};

export const loadSystemConfig = createAsyncThunk(
  'system/loadSystemConfig',
  async () => {
    const res = await systemApi.getSystemConfig();
    if (res.code === 200 && res.data) {
      return res.data;
    }
    return null;
  },
);

const systemSlice = createSlice({
  name: 'system',
  initialState,
  reducers: {
    setSystemConfig(state, action: { payload: SystemConfig | null }) {
      state.config = action.payload;
      state.loaded = true;
    },
  },
  extraReducers: builder => {
    builder
      .addCase(loadSystemConfig.pending, state => {
        state.loading = true;
      })
      .addCase(loadSystemConfig.fulfilled, (state, action) => {
        state.loading = false;
        state.loaded = true;
        if (action.payload) {
          state.config = action.payload;
        }
      })
      .addCase(loadSystemConfig.rejected, state => {
        state.loading = false;
        state.loaded = true;
      });
  },
});

export const { setSystemConfig } = systemSlice.actions;
export default systemSlice.reducer;

