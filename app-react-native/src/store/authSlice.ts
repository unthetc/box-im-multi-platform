export interface LoginInfo {
  accessToken: string;
  refreshToken: string;
  accessTokenExpiresIn?: number;
  refreshTokenExpiresIn?: number;
}

interface AuthState {
  isLoggedIn: boolean;
  user: UserInfo | null;
  accessToken: string | null;
  authChecked: boolean;
}

const initialState: AuthState = {
  isLoggedIn: false,
  user: null,
  accessToken: null,
  authChecked: false,
};

export const loadStoredAuth = createAsyncThunk(
  'auth/loadStoredAuth',
  async () => {
    const loginInfo = await getItem<LoginInfo>(STORAGE_KEYS.LOGIN_INFO);
    if (!loginInfo?.accessToken) {
      return null;
    }
    try {
      authApi.setAuthTokens(loginInfo.accessToken, loginInfo.refreshToken || '');
      const user = await authApi.getUserSelf();
      await setItem(STORAGE_KEYS.USER_INFO, user);
      ws.connect(config.WS_URL, loginInfo.accessToken);
      return { accessToken: loginInfo.accessToken, user };
    } catch {
      authApi.clearAuthTokens();
      await removeItem(STORAGE_KEYS.LOGIN_INFO);
      await removeItem(STORAGE_KEYS.USER_INFO);
      return null;
    }
  },
);

export const login = createAsyncThunk(
  'auth/login',
  async ({
    userName,
    password,
    captchaId,
    captchaCode,
  }: {
    userName: string;
    password: string;
    captchaId?: string;
    captchaCode?: string;
  }) => {
    const trimmedCode = captchaCode?.trim() ?? '';
    const loginInfo = await authApi.login({
      userName,
      password,
      ...(captchaId && trimmedCode
        ? { captchaId, captchaCode: trimmedCode }
        : {}),
    });
    await setItem(STORAGE_KEYS.LOGIN_INFO, {
      accessToken: loginInfo.accessToken,
      refreshToken: loginInfo.refreshToken,
      accessTokenExpiresIn: loginInfo.accessTokenExpiresIn,
      refreshTokenExpiresIn: loginInfo.refreshTokenExpiresIn,
    });
    const user = await authApi.getUserSelf();
    await setItem(STORAGE_KEYS.USER_INFO, user);
    ws.connect(config.WS_URL, loginInfo.accessToken);
    return { accessToken: loginInfo.accessToken, user };
  },
);

export const completeLogin = createAsyncThunk(
  'auth/completeLogin',
  async (loginInfo: LoginInfo) => {
    authApi.setAuthTokens(loginInfo.accessToken, loginInfo.refreshToken);
    await setItem(STORAGE_KEYS.LOGIN_INFO, {
      accessToken: loginInfo.accessToken,
      refreshToken: loginInfo.refreshToken,
      accessTokenExpiresIn: loginInfo.accessTokenExpiresIn ?? 0,
      refreshTokenExpiresIn: loginInfo.refreshTokenExpiresIn ?? 0,
    });
    const user = await authApi.getUserSelf();
    await setItem(STORAGE_KEYS.USER_INFO, user);
    ws.connect(config.WS_URL, loginInfo.accessToken);
    return { accessToken: loginInfo.accessToken, user };
  },
);

export const logout = createAsyncThunk('auth/logout', async (_, { getState }) => {
  const uid = (getState() as { auth: { user: { id: number } | null } }).auth.user
    ?.id;
  if (uid != null) {
    try {
      await chatDb.wipeUserDatabase(uid);
    } catch {
const authSlice = createSlice({
  name: 'auth',
  initialState,
  reducers: {
    setUser(state, action: { payload: UserInfo }) {
      state.user = action.payload;
    },
    setAccessTokenValue(state, action: { payload: string | null }) {
      state.accessToken = action.payload;
      state.isLoggedIn = !!action.payload && !!state.user;
    },
  },
  extraReducers: (builder) => {
    builder
      .addCase(loadStoredAuth.pending, (state) => {
        state.authChecked = false;
      })
      .addCase(loadStoredAuth.fulfilled, (state, action) => {
        state.authChecked = true;
        if (action.payload) {
          state.isLoggedIn = true;
          state.accessToken = action.payload.accessToken;
          state.user = action.payload.user;
        } else {
          state.isLoggedIn = false;
          state.accessToken = null;
          state.user = null;
        }
      })
      .addCase(loadStoredAuth.rejected, (state) => {
        state.authChecked = true;
        state.isLoggedIn = false;
        state.accessToken = null;
        state.user = null;
      })
      .addCase(login.fulfilled, (state, action) => {
        state.isLoggedIn = true;
        state.accessToken = action.payload.accessToken;
        state.user = action.payload.user;
      })
      .addCase(completeLogin.fulfilled, (state, action) => {
        state.isLoggedIn = true;
        state.accessToken = action.payload.accessToken;
        state.user = action.payload.user;
      })
      .addCase(logout.fulfilled, (state) => {
        state.isLoggedIn = false;
        state.user = null;
        state.accessToken = null;
      });
  },
});

export const { setUser, setAccessTokenValue } = authSlice.actions;

export default authSlice.reducer;

export function registerUnauthorizedHandler(
  dispatch: (action: unknown) => void,
  getState: () => { auth: AuthState },
) {
  setOnUnauthorized(() => {
    if (__DEV__) {
      console.log('[Auth] 401 未授权，token 刷新失败，执行登出');
    }
    dispatch(logout());
  });

  setOnTokenRefreshed(async tokens => {
    dispatch(setAccessTokenValue(tokens.accessToken));
    const state = getState().auth;
    if (state.user) {
      await setItem(STORAGE_KEYS.LOGIN_INFO, {
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken ?? '',
      });
    }
    if (ws.isConnected()) {
      ws.disconnect();
      ws.connect(config.WS_URL, tokens.accessToken);
    } else {
      const currentAccessToken = getAccessToken();
      if (currentAccessToken) {
        ws.connect(config.WS_URL, currentAccessToken);
      }
    }
  });
}
