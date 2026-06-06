export interface EmojiPickerPanelProps {
  panelHeight: number;
  onInsertEmojiCode: (segment: string) => void;
  onDeleteLastInInput: () => void;
  onSendSticker: (sticker: StickerJsonContent) => void;
}

function stickerToJson(s: Sticker): StickerJsonContent {
  const img = s.imageUrl ?? s.url ?? '';
  return {
    id: s.id,
    albumId: s.albumId ?? undefined,
    name: s.name ?? undefined,
    imageUrl: img || undefined,
    url: s.url ?? undefined,
    thumbUrl: s.thumbUrl ?? s.imageUrl ?? s.url ?? undefined,
    width: s.width,
    height: s.height,
  };
}

function customToJson(c: CustomSticker): StickerJsonContent {
  return {
    id: c.stickerId ?? c.id,
    albumId: c.albumId ?? undefined,
    name: c.name ?? undefined,
    imageUrl: c.imageUrl ?? undefined,
    thumbUrl: c.thumbUrl ?? c.imageUrl ?? undefined,
    width: c.width,
    height: c.height,
  };
}

function albumTabImageUrl(a: StickerAlbum): string | null {
  const u = a.logoUrl?.trim() || a.cover?.trim();
  return u || null;
}

export function EmojiPickerPanel({
  panelHeight,
  onInsertEmojiCode,
  onDeleteLastInInput,
  onSendSticker,
}: EmojiPickerPanelProps) {
  const { t } = useTranslation();
  const [tab, setTab] = useState<TabState>('default');
  const [albums, setAlbums] = useState<StickerAlbum[]>([]);
  const [albumStickers, setAlbumStickers] = useState<Sticker[]>([]);
  const [albumLoading, setAlbumLoading] = useState(false);
  const [customList, setCustomList] = useState<CustomSticker[]>([]);
  const [customLoading, setCustomLoading] = useState(false);
  const [searchText, setSearchText] = useState('');
  const [searchResults, setSearchResults] = useState<Sticker[]>([]);
  const [searchLoading, setSearchLoading] = useState(false);
  const [searchError, setSearchError] = useState(false);
  const searchDebounceRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const lastLongPressRef = useRef(0);

  const [preview, setPreview] = useState<{
    url: string;
    isCustom: boolean;
    customId: number | null;
  } | null>(null);
  const [pendingDeleteId, setPendingDeleteId] = useState<number | null>(null);
  const deleteAlertForRef = useRef<number | null>(null);

  const loadAlbums = useCallback(async () => {
    try {
      const res = await stickerApi.getStickerAlbums();
      if (res.code === 200 && Array.isArray(res.data)) {
        setAlbums(res.data as StickerAlbum[]);
      }
    } catch {
      setAlbums([]);
    }
  }, []);

  const loadAlbumStickers = useCallback(async (albumId: number) => {
    setAlbumLoading(true);
    try {
      const res = await stickerApi.getStickersByAlbum(albumId);
      if (res.code === 200 && Array.isArray(res.data)) {
        setAlbumStickers(res.data as Sticker[]);
      } else {
        setAlbumStickers([]);
      }
    } catch {
      setAlbumStickers([]);
    } finally {
      setAlbumLoading(false);
    }
  }, []);

  const loadCustomStickers = useCallback(async () => {
    setCustomLoading(true);
    try {
      const res = await stickerApi.getCustomStickers();
      if (res.code === 200 && Array.isArray(res.data)) {
        setCustomList(res.data as CustomSticker[]);
      } else {
        setCustomList([]);
      }
    } catch {
      setCustomList([]);
    } finally {
      setCustomLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadAlbums();
  }, [loadAlbums]);

  useEffect(() => {
    if (tab === 'custom') {
      void loadCustomStickers();
    }
  }, [tab, loadCustomStickers]);

  useEffect(() => {
    if (typeof tab === 'object' && tab.kind === 'album') {
      void loadAlbumStickers(tab.id);
    }
  }, [tab, loadAlbumStickers]);

  useEffect(() => {
    if (tab !== 'search') {
      return;
    }
    if (searchDebounceRef.current) {
      clearTimeout(searchDebounceRef.current);
    }
    const q = searchText.trim();
    if (!q) {
      setSearchResults([]);
      setSearchLoading(false);
      setSearchError(false);
      return;
    }
    setSearchLoading(true);
    setSearchError(false);
    searchDebounceRef.current = setTimeout(() => {
      void (async () => {
        try {
          const res = await stickerApi.searchStickers(q);
          if (res.code === 200 && Array.isArray(res.data)) {
            setSearchResults(res.data as Sticker[]);
          } else {
            setSearchResults([]);
            setSearchError(true);
          }
        } catch {
          setSearchResults([]);
          setSearchError(true);
        } finally {
          setSearchLoading(false);
        }
      })();
    }, 320);
    return () => {
      if (searchDebounceRef.current) {
        clearTimeout(searchDebounceRef.current);
      }
    };
  }, [searchText, tab]);

  const onPickAddCustom = useCallback(async () => {
    const ok = await requestReadMedia('image');
    if (!ok) {
      return;
    }
    const path = await openChatPhotoSingle();
    if (!path) {
      return;
    }
    const uri = path.startsWith('file: // ') ? path: `file://${path}`


    try {
      const { originUrl, thumbUrl } = await uploadImage(uri, {
        isPermanent: true,
        thumbSize: 200,
      });
      const res = await stickerApi.addCustomSticker({
        imageUrl: originUrl,
        thumbUrl,
      });
      if (res.code === 200) {
        Toast.show(t('chat.emoji.customAddSuccess'), { type: 'success' });
        void loadCustomStickers();
      } else {
        Toast.show(res.message ?? t('chat.emoji.customAddFailed'), {
          type: 'error',
        });
      }
    } catch {
      Toast.show(t('chat.emoji.customAddFailed'), { type: 'error' });
    }
  }, [loadCustomStickers, t]);

  const onTopCustom = useCallback(
    async (id: number) => {
      try {
        const res = await stickerApi.topCustomSticker(id);
        if (res.code === 200) {
          Toast.show(t('chat.emoji.customTopSuccess'), { type: 'success' });
          void loadCustomStickers();
        }
      } catch {
  const onDeleteCustom = useCallback(
    async (id: number) => {
      try {
        const res = await stickerApi.deleteCustomSticker(id);
        if (res.code === 200) {
          Toast.show(t('chat.emoji.customDeleteSuccess'), { type: 'success' });
          void loadCustomStickers();
        }
      } catch {
    const id = pendingDeleteId;
    Alert.alert(
      t('chat.emoji.customDeleteTitle'),
      t('chat.emoji.customDeleteMessage'),
      [
        {
          text: t('common.cancel'),
          style: 'cancel',
          onPress: () => {
            deleteAlertForRef.current = null;
            setPendingDeleteId(null);
          },
        },
        {
          text: t('chat.emoji.customDeleteConfirm'),
          style: 'destructive',
          onPress: () => {
            deleteAlertForRef.current = null;
            setPendingDeleteId(null);
            void onDeleteCustom(id);
          },
        },
      ],
    );
  }, [pendingDeleteId, onDeleteCustom, t]);

  const stickerCell = useCallback(
    (thumb: string, label: string | null | undefined, onPress: () => void, onLong: () => void) => (
      <Pressable
        style={styles.stickerCell}
        onPress={() => {
          if (Date.now() - lastLongPressRef.current < 420) {
            return;
          }
          onPress();
        }}
        onLongPress={() => {
          lastLongPressRef.current = Date.now();
          onLong();
        }}
      >
        <Image source={{ uri: thumb }} style={styles.stickerImg} resizeMode="contain" />
        {label ? (
          <Text style={styles.stickerLabel} numberOfLines={1}>
            {label}
          </Text>
        ) : null}
      </Pressable>
    ),
    [],
  );

  const tabBtn = (
    selected: boolean,
    child: React.ReactNode,
    onPress: () => void,
    accessibilityLabel: string,
  ) => (
    <TouchableOpacity
      style={[styles.tabIconSlot, selected && styles.tabIconSlotActive]}
      onPress={onPress}
      activeOpacity={0.7}
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel}
    >
      {child}
    </TouchableOpacity>
  );

  const contentHeight = Math.max(120, panelHeight - 48);

  const defaultEmojiList = useMemo(
    () =>
      EMOJI_TEXT_LIST.map(name => (
        <TouchableOpacity
          key={name}
          style={styles.emojiItem}
          onPress={() => onInsertEmojiCode(toUnicode(name))}
          activeOpacity={0.6}
        >
          <Text style={styles.emojiText}>{toUnicode(name)}</Text>
        </TouchableOpacity>
      )),
    [onInsertEmojiCode],
  );

  const renderStickerGrid = (list: Sticker[]) => (
    <FlatList
      data={list}
      keyExtractor={it => `s-${it.id}`}
      numColumns={5}
      scrollEnabled
      style={{ maxHeight: contentHeight }}
      contentContainerStyle={styles.stickerGridPad}
      renderItem={({ item }) => {
        const thumb = item.thumbUrl ?? item.imageUrl ?? item.url ?? '';
        const full = item.imageUrl ?? item.url ?? item.thumbUrl ?? thumb;
        if (!thumb) {
          return null;
        }
        return (
          <View style={styles.stickerCol}>
            {stickerCell(
              thumb,
              item.name,
              () => onSendSticker(stickerToJson(item)),
              () => setPreview({ url: full || thumb, isCustom: false, customId: null }),
            )}
          </View>
        );
      }}
    />
  );

  const customGridData = useMemo(
    () =>
      [{ kind: 'add' as const }].concat(
        customList.map(c => ({ kind: 'sticker' as const, item: c })),
      ),
    [customList],
  );

  const renderCustomGrid = () => {
    if (customLoading) {
      return (
        <View style={[styles.centerBox, { minHeight: contentHeight }]}>
          <ActivityIndicator color={colors.primary} />
          <Text style={styles.hint}>{t('chat.emoji.customLoading')}</Text>
        </View>
      );
    }
    return (
      <FlatList
        data={customGridData}
        keyExtractor={row => (row.kind === 'add' ? 'add' : `c-${row.item.id}`)}
        numColumns={5}
        style={{ maxHeight: contentHeight }}
        contentContainerStyle={styles.stickerGridPad}
        renderItem={({ item }) => {
          if (item.kind === 'add') {
            return (
              <View style={styles.stickerCol}>
                <TouchableOpacity
                  style={styles.addSlotInner}
                  onPress={() => void onPickAddCustom()}
                  activeOpacity={0.7}
                  accessibilityRole="button"
                  accessibilityLabel={t('chat.emoji.addCustom')}
                >
                  <IconFontFallback name="add" size={26} color={colors.textSecondary} />
                </TouchableOpacity>
              </View>
            );
          }
          const row = item;
          const show = row.item.thumbUrl ?? row.item.imageUrl ?? '';
          const full = row.item.imageUrl ?? row.item.thumbUrl ?? show;
          if (!show) {
            return null;
          }
          return (
            <View style={styles.stickerCol}>
              {stickerCell(
                show,
                row.item.name,
                () => onSendSticker(customToJson(row.item)),
                () =>
                  setPreview({
                    url: full || show,
                    isCustom: true,
                    customId: row.item.id,
                  }),
              )}
            </View>
          );
        }}
      />
    );
  };

  const renderAlbumBody = () => {
    if (albumLoading) {
      return (
        <View style={[styles.centerBox, { minHeight: contentHeight }]}>
          <ActivityIndicator color={colors.primary} />
          <Text style={styles.hint}>{t('chat.emoji.stickerLoading')}</Text>
        </View>
      );
    }
    if (albumStickers.length === 0) {
      return (
        <View style={[styles.centerBox, { minHeight: contentHeight }]}>
          <Text style={styles.hint}>{t('chat.emoji.noSticker')}</Text>
        </View>
      );
    }
    return renderStickerGrid(albumStickers);
  };

  const renderSearchBody = () => (
    <View style={{ flex: 1, minHeight: contentHeight }}>
      <ThemedTextInput
        style={styles.searchField}
        value={searchText}
        onChangeText={setSearchText}
        placeholder={t('chat.emoji.searchHint')}
        returnKeyType="search"
      />
      {searchLoading ? (
        <View style={styles.centerBox}>
          <Text style={styles.hint}>{t('chat.emoji.searching')}</Text>
        </View>
      ) : searchError ? (
        <View style={styles.centerBox}>
          <Text style={styles.hint}>{t('chat.emoji.searchFailed')}</Text>
        </View>
      ) : !searchText.trim() ? (
        <View style={styles.centerBox}>
          <Text style={styles.hint}>{t('chat.emoji.searchEmptyHint')}</Text>
        </View>
      ) : searchResults.length === 0 ? (
        <View style={styles.centerBox}>
          <Text style={styles.hint}>{t('chat.emoji.searchNoResult')}</Text>
        </View>
      ) : (
        renderStickerGrid(searchResults)
      )}
    </View>
  );

  const renderDefaultBody = () => (
    <ScrollView
      style={{ maxHeight: contentHeight }}
      contentContainerStyle={styles.emojiGridPad}
      keyboardShouldPersistTaps="handled"
    >
      <View style={styles.emojiWrap}>{defaultEmojiList}</View>
    </ScrollView>
  );

  let mainBody: React.ReactNode;
  if (tab === 'search') {
    mainBody = renderSearchBody();
  } else if (tab === 'default') {
    mainBody = renderDefaultBody();
  } else if (tab === 'custom') {
    mainBody = renderCustomGrid();
  } else {
    mainBody = renderAlbumBody();
  }

  return (
    <View style={[styles.root, { height: panelHeight }]}>
      <View style={styles.toolbar}>
        {tabBtn(
          tab === 'search',
          <IconFontFallback name="search-small" size={22} color={colors.text} />,
          () => setTab('search'),
          t('chat.emoji.tabSearch'),
        )}
        <View style={{ width: spacing.sm }} />
        {tabBtn(
          tab === 'default',
          <IconFontFallback name="emoji" size={22} color={colors.text} />,
          () => {
            setSearchText('');
            setTab('default');
          },
          t('chat.emoji.tabDefault'),
        )}
        <View style={{ width: spacing.sm }} />
        {tabBtn(
          tab === 'custom',
          <IconFontFallback name="heart" size={22} color={colors.text} />,
          () => {
            setSearchText('');
            setTab('custom');
          },
          t('chat.emoji.tabCustom'),
        )}
        {albums.length > 0 ? (
          <ScrollView
            horizontal
            showsHorizontalScrollIndicator={false}
            style={styles.albumScroll}
            contentContainerStyle={styles.albumScrollInner}
          >
            {albums.map(a => {
              const selected =
                typeof tab === 'object' && tab.kind === 'album' && tab.id === a.id;
              const img = albumTabImageUrl(a);
              return (
                <TouchableOpacity
                  key={a.id}
                  style={[styles.albumTab, selected && styles.albumTabActive]}
                  onPress={() => {
                    setSearchText('');
                    setTab({ kind: 'album', id: a.id });
                  }}
                  accessibilityRole="button"
                  accessibilityLabel={
                    (a.name ?? '').trim() || t('chat.emoji.tabAlbum')
                  }
                >
                  {img ? (
                    <Image source={{ uri: img }} style={styles.albumCover} />
                  ) : (
                    <Text style={styles.albumName} numberOfLines={1}>
                      {(a.name ?? '·').trim() || '·'}
                    </Text>
                  )}
                </TouchableOpacity>
              );
            })}
          </ScrollView>
        ) : (
          <View style={{ flex: 1 }} />
        )}
        <TouchableOpacity
          style={styles.deleteBtn}
          onPress={onDeleteLastInInput}
          hitSlop={12}
          accessibilityRole="button"
          accessibilityLabel={t('chat.emoji.deleteInput')}
        >
          <IconFontFallback name="delete" size={22} color={colors.textSecondary} />
        </TouchableOpacity>
      </View>
      <View style={[styles.body, { minHeight: contentHeight }]}>{mainBody}</View>

      <Modal visible={preview != null} transparent animationType="fade">
        <Pressable style={styles.previewMask} onPress={() => setPreview(null)}>
          <Pressable style={styles.previewCard} onPress={e => e.stopPropagation()}>
            {preview ? (
              <Image
                source={{ uri: preview.url }}
                style={styles.previewImg}
                resizeMode="contain"
              />
            ) : null}
            <View style={styles.previewActions}>
              {preview?.isCustom && preview.customId != null ? (
                <>
                  <TouchableOpacity
                    onPress={() => {
                      void onTopCustom(preview.customId!);
                      setPreview(null);
                    }}
                  >
                    <Text style={styles.previewLink}>{t('chat.emoji.customTop')}</Text>
                  </TouchableOpacity>
                  <TouchableOpacity
                    onPress={() => {
                      setPendingDeleteId(preview.customId!);
                      setPreview(null);
                    }}
                  >
                    <Text style={[styles.previewLink, styles.previewDanger]}>
                      {t('chat.emoji.customDeleteLink')}
                    </Text>
                  </TouchableOpacity>
                </>
              ) : null}
              <TouchableOpacity onPress={() => setPreview(null)} style={{ marginLeft: 'auto' }}>
                <Text style={styles.previewLink}>{t('common.cancel')}</Text>
              </TouchableOpacity>
            </View>
          </Pressable>
        </Pressable>
      </Modal>
    </View>
  );
}

const styles = StyleSheet.create({
  root: {
    backgroundColor: colors.border,
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: colors.border,
  },
  toolbar: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.xs,
    backgroundColor: colors.card,
  },
  tabIconSlot: {
    width: 40,
    height: 40,
    borderRadius: borderRadius.md,
    alignItems: 'center',
    justifyContent: 'center',
  },
  tabIconSlotActive: {
    backgroundColor: colors.primary + '18',
  },
  albumScroll: {
    flex: 1,
    marginLeft: spacing.sm,
    maxHeight: 44,
  },
  albumScrollInner: {
    alignItems: 'center',
    paddingRight: spacing.sm,
  },
  albumTab: {
    marginRight: spacing.sm,
    padding: 4,
    borderRadius: borderRadius.md,
    minWidth: 40,
    alignItems: 'center',
    justifyContent: 'center',
  },
  albumTabActive: {
    backgroundColor: colors.primary + '18',
  },
  albumCover: {
    width: 36,
    height: 36,
    borderRadius: borderRadius.sm,
  },
  albumName: {
    fontSize: fontSize.xs,
    color: colors.textSecondary,
    maxWidth: 56,
  },
  deleteBtn: {
    padding: 4,
  },
  body: {
    flex: 1,
  },
  centerBox: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    padding: spacing.md,
  },
  hint: {
    marginTop: spacing.sm,
    fontSize: fontSize.md,
    color: colors.textSecondary,
  },
  searchField: {
    marginHorizontal: spacing.sm,
    marginTop: spacing.sm,
    marginBottom: spacing.xs,
  },
  emojiGridPad: {
    paddingHorizontal: 4,
    paddingVertical: spacing.sm,
  },
  emojiWrap: {
    flexDirection: 'row',
    flexWrap: 'wrap',
  },
  emojiItem: {
    width: '12.5%',
    aspectRatio: 1,
    justifyContent: 'center',
    alignItems: 'center',
  },
  emojiText: {
    fontSize: 26,
  },
  stickerGridPad: {
    paddingHorizontal: 6,
    paddingVertical: spacing.sm,
  },
  stickerCol: {
    width: '20%',
    padding: 6,
  },
  stickerCell: {
    alignItems: 'center',
  },
  stickerImg: {
    width: '100%',
    height: 72,
    borderRadius: borderRadius.sm,
    backgroundColor: colors.card,
  },
  stickerLabel: {
    marginTop: 4,
    fontSize: 11,
    color: colors.textSecondary,
    textAlign: 'center',
  },
  addSlotInner: {
    width: '100%',
    height: 72,
    borderRadius: borderRadius.sm,
    backgroundColor: colors.background,
    justifyContent: 'center',
    alignItems: 'center',
  },
  previewMask: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.45)',
    justifyContent: 'center',
    alignItems: 'center',
    padding: spacing.lg,
  },
  previewCard: {
    backgroundColor: colors.card,
    borderRadius: borderRadius.lg,
    padding: spacing.lg,
    maxWidth: 320,
    width: '100%',
  },
  previewImg: {
    width: 200,
    height: 200,
    alignSelf: 'center',
  },
  previewActions: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    marginTop: spacing.md,
    alignItems: 'center',
    gap: spacing.md,
  },
  previewLink: {
    fontSize: fontSize.md,
    color: colors.primary,
  },
  previewDanger: {
    color: colors.danger,
  },
});
