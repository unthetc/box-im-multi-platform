export function CreateGroupScreen() {
  const { t } = useTranslation();
  const navigation = useNavigation<Nav>();
  const insets = useSafeAreaInsets();
  const dispatch = useAppDispatch();
  const friends = useAppSelector(selectFriends);
  const [name, setName] = useState('');
  const [selectedIds, setSelectedIds] = useState<number[]>([]);
  const [loading, setLoading] = useState(false);
  const createDoneRef = useRef(false);

  useEffect(() => {
    dispatch(loadFriends());
  }, [dispatch]);

  const toggle = (id: number) => {
    setSelectedIds(prev =>
      prev.includes(id) ? prev.filter(x => x !== id) : [...prev, id],
    );
  };

  const submit = async () => {
    if (loading || createDoneRef.current) return;
    const n = name.trim();
    if (!n) {
      Toast.show(t('group.create.nameRequired'), { type: 'info' });
      return;
    }
    if (
      !isWithinTrimmedRange(
        n,
        INPUT_LIMITS.groupNameMin,
        INPUT_LIMITS.groupNameMax,
      )
    ) {
      Toast.show(t('group.create.nameLengthInvalid'), { type: 'info' });
      return;
    }
    if (selectedIds.length === 0) {
      Toast.show(t('group.create.membersRequired'), { type: 'info' });
      return;
    }
    setLoading(true);
    try {
      const res = await groupApi.createGroup(n, selectedIds);
      if (res.code === 200 && res.data) {
        createDoneRef.current = true;
        Toast.show(t('group.create.success'), { type: 'success' });
        navigation.goBack();
      } else {
        Toast.show(res.message ?? t('common.failed'), { type: 'error' });
      }
    } catch (e) {
      Toast.show(e instanceof Error ? e.message : t('common.failed'), {
        type: 'error',
      });
    } finally {
      setLoading(false);
    }
  };

  const list = friends.filter(f => !f.deleted);

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('group.create.title')}
        onBack={() => navigation.goBack()}
        rightElement={
          <TouchableOpacity
            onPress={submit}
            disabled={loading}
            hitSlop={{ top: 12, bottom: 12, left: 12, right: 12 }}
          >
            <Text style={styles.headerDone}>{t('group.create.done')}</Text>
          </TouchableOpacity>
        }
      />
      <View style={styles.section}>
        <Text style={styles.label}>{t('group.create.nameLabel')}</Text>
        <FormFieldWithFocusHint
          style={styles.input}
          value={name}
          onChangeText={setName}
          placeholder={t('group.create.namePlaceholder')}
          maxLength={INPUT_LIMITS.groupNameMax}
          ruleText={t('group.create.nameRuleShort', {
            min: INPUT_LIMITS.groupNameMin,
            max: INPUT_LIMITS.groupNameMax,
          })}
        />
      </View>
      <View style={styles.section}>
        <Text style={styles.label}>
          {t('group.create.selectMembers', { count: selectedIds.length })}
        </Text>
        <FlatList
          data={list}
          keyExtractor={item => String(item.id)}
          renderItem={({ item }) => (
            <FriendSelectRow
              item={item}
              checked={selectedIds.includes(item.id)}
              onToggle={toggle}
            />
          )}
        />
      </View>
    </View>
  );
}

function FriendSelectRow({
  item,
  checked,
  onToggle,
}: {
  item: {
    id: number;
    remarkNickName?: string | null;
    nickName: string;
    userName: string;
    headImageThumb?: string | null;
    headImage: string | null;
  };
  checked: boolean;
  onToggle: (id: number) => void;
}) {
  const nameText = item.remarkNickName || item.nickName || item.userName;
  const avatarUrl = resolveAvatarUrl(item.headImageThumb || item.headImage);
  const handlePress = useCallback(() => {
    onToggle(item.id);
  }, [onToggle, item.id]);

  return (
    <TouchableOpacity style={styles.friendRow} onPress={handlePress}>
      <Avatar
        size={40}
        radius={8}
        uri={avatarUrl}
        name={nameText}
        style={styles.avatar}
        textColor={colors.card}
        backgroundColor={colors.primary}
      />
      <Text style={styles.friendName}>{nameText}</Text>
      <View style={[styles.checkbox, checked && styles.checkboxChecked]}>
        {checked ? (
          <IconFont name="check" size={18} color={colors.card} />
        ) : null}
      </View>
    </TouchableOpacity>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  headerDone: {
    fontSize: 16,
    color: colors.primary,
    fontWeight: '600',
    paddingHorizontal: 12,
    paddingVertical: 8,
  },
  section: { padding: 16, backgroundColor: colors.card, marginTop: 12 },
  label: { fontSize: 14, color: colors.textSecondary, marginBottom: 8 },
  input: {},
  friendRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 12,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  avatar: {
    marginRight: 12,
  },
  friendName: { flex: 1, fontSize: 16, color: colors.text },
  checkbox: {
    width: 22,
    height: 22,
    borderRadius: 11,
    borderWidth: 2,
    borderColor: colors.border,
    justifyContent: 'center',
    alignItems: 'center',
  },
  checkboxChecked: {
    backgroundColor: colors.primary,
    borderColor: colors.primary,
  },
  checkboxText: { color: colors.card, fontSize: 14 },
});
