/**
 * @format
 */
function AppInner(): React.JSX.Element {
  const isDarkMode = useColorScheme() === 'dark';
  const accessToken = useAppSelector(s => s.auth.accessToken);
  const isLoggedIn = useAppSelector(s => s.auth.isLoggedIn);
  const appStateRef = useRef<AppStateStatus>(AppState.currentState);

  useEffect(() => {
    registerUnauthorizedHandler(store.dispatch, store.getState);
    store.dispatch(loadStoredAuth());
  }, []);

  useEffect(() => {
    const sub = AppState.addEventListener('change', nextState => {
      const prev = appStateRef.current;
      appStateRef.current = nextState;
      if (
        prev === 'background' &&
        nextState === 'active' &&
        accessToken &&
        !ws.isConnected()
      ) {
        ws.connect(config.WS_URL, accessToken);
      }
    });
    return () => sub.remove();
  }, [accessToken]);

  return (
    <>
      <StatusBar
        barStyle={isDarkMode ? 'light-content' : 'dark-content'}
        backgroundColor={colors.background}
      />
      <InitData>
        <RootNavigator />
        <ToastContainer />
        <ConfirmModalContainer />
      </InitData>
    </>
  );
}

function App(): React.JSX.Element {
  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
      <Provider store={store}>
        <SafeAreaProvider>
          <AppInner />
        </SafeAreaProvider>
      </Provider>
    </GestureHandlerRootView>
  );
}

export default App;
