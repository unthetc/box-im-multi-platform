import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  ActivityIndicator,
  FlatList,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import { useNavigation } from '@react-navigation/native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useTranslation } from 'react-i18next';
import { colors } from '../../theme/colors';
import { NavHeader } from '../../components/common/NavHeader';
import { ThemedTextInput } from '../../components/common/ThemedTextInput';
import { useAppSelector } from '../../store';
import * as chatDb from '../../services/database/chatDb';
import type { FavoriteItem } from '../../types';
import { formatKeyedSystemMessage } from '../../chat/domain/i18nKeyedMessage';

const PAGE_SIZE = 30;

export function FavoriteCenterScreen() {
  const { t } = useTranslation();
  const insets = useSafeAreaInsets();
  const navigation = useNavigation();
  const userId = useAppSelector(s => s.auth.user?.id);
  const [searchText, setSearchText] = useState('');
  const [debouncedSearch, setDebouncedSearch] = useState('');
  const [list, setList] = useState<FavoriteItem[]>([]);
  const [loading, setLoading] = useState(false);
  const [loadingMore, setLoadingMore] = useState(false);
  const [hasMore, setHasMore] = useState(true);
  const offsetRef = useRef(0);
  const hasMoreRef = useRef(true);
  const fetchingRef = useRef(false);

  useEffect(() => {
    const tmr = setTimeout(() => setDebouncedSearch(searchText.trim()), 350);
    return () => clearTimeout(tmr);
  }, [searchText]);

  const loadPage = useCallback(
    async (reset: boolean) => {
      if (!userId) {
        setList([]);
        return;
      }
      if (fetchingRef.current) return;
      if (!reset && !hasMoreRef.current) return;

      fetchingRef.current = true;
      if (reset) {
        setLoading(true);
        offsetRef.current = 0;
        hasMoreRef.current = true;
        setHasMore(true);
      } else {
        setLoadingMore(true);
      }

      const off = reset ? 0 : offsetRef.current;
      try {
        const rows = await chatDb.getFavorites(
          userId,
          PAGE_SIZE,
          off,
          debouncedSearch || undefined,
        );
        if (reset) {
          setList(rows);
        } else {
          setList(prev => [...prev, ...rows]);
        }
        offsetRef.current = off + rows.length;
        const more = rows.length === PAGE_SIZE;
        hasMoreRef.current = more;
        setHasMore(more);
      } catch {
        if (reset) setList([]);
      } finally {
        fetchingRef.current = false;
        setLoading(false);
        setLoadingMore(false);
      }
    },
    [userId, debouncedSearch],
  );

  useEffect(() => {
    if (!userId) {
      setList([]);
      return;
    }
    void loadPage(true);
  }, [userId, debouncedSearch, loadPage]);

  const onEndReached = useCallback(() => {
    if (loading || loadingMore || !hasMoreRef.current || fetchingRef.current) {
      return;
    }
    void loadPage(false);
  }, [loadPage, loading, loadingMore]);

  const header = useMemo(
    () => (
      <View style={styles.searchWrap}>
        <ThemedTextInput
          style={styles.searchInput}
          value={searchText}
          onChangeText={setSearchText}
          placeholder={t('chat.favorite.searchPlaceholder')}
          returnKeyType="search"
        />
      </View>
    ),
    [searchText, t],
  );

  const renderItem = useCallback(
    ({ item }: { item: FavoriteItem }) => {
      const preview = formatKeyedSystemMessage(item.preview ?? '', null) || item.preview;
      return (
        <TouchableOpacity
          style={styles.row}
          activeOpacity={0.8}
          onPress={() =>
            (
              navigation.navigate as (
                name: string,
                params: { id: number },
              ) => void
            )('FavoriteDetail', { id: item.id })
          }
        >
          <Text style={styles.preview} numberOfLines={2}>
            {preview}
          </Text>
          <Text style={styles.meta}>
            {new Date(item.createdAt).toLocaleString()}
          </Text>
        </TouchableOpacity>
      );
    },
    [navigation],
  );

  const listEmpty = !loading && list.length === 0;

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('chat.favorite.title')}
        onBack={() => navigation.goBack()}
      />
      <FlatList
        data={list}
        keyExtractor={item => String(item.id)}
        renderItem={renderItem}
        ListHeaderComponent={header}
        contentContainerStyle={styles.listContent}
        onEndReached={onEndReached}
        onEndReachedThreshold={0.35}
        ListEmptyComponent={
          listEmpty ? (
            <Text style={styles.empty}>{t('chat.favorite.empty')}</Text>
          ) : loading ? (
            <ActivityIndicator style={styles.loader} color={colors.primary} />
          ) : null
        }
        ListFooterComponent={
          loadingMore ? (
            <ActivityIndicator style={styles.footer} color={colors.primary} />
          ) : !hasMore && list.length > 0 ? (
            <Text style={styles.noMore}>{t('chat.favorite.noMore')}</Text>
          ) : null
        }
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  searchWrap: { paddingHorizontal: 12, paddingTop: 8, paddingBottom: 4 },
  searchInput: { height: 40 },
  listContent: { paddingHorizontal: 12, paddingBottom: 24, flexGrow: 1 },
  empty: {
    marginTop: 48,
    textAlign: 'center',
    color: colors.textSecondary,
    fontSize: 15,
  },
  loader: { marginTop: 48 },
  row: {
    backgroundColor: colors.card,
    borderRadius: 10,
    padding: 12,
    marginBottom: 10,
  },
  preview: { color: colors.text, fontSize: 14, marginBottom: 6 },
  meta: { color: colors.textSecondary, fontSize: 12 },
  footer: { paddingVertical: 16 },
  noMore: {
    textAlign: 'center',
    color: colors.textSecondary,
    fontSize: 12,
    paddingVertical: 12,
  },
});
