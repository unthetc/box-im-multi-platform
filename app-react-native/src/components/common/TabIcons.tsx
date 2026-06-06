export type TabIconName = 'tab-message' | 'tab-friend' | 'tab-group' | 'tab-mine';

interface TabIconProps {
  name: TabIconName;
  size?: number;
  color?: string;
  focused?: boolean;
}

export function TabIcon({ name, size = 22, color, focused }: TabIconProps) {
  const c = color ?? (focused ? colors.primary : colors.textSecondary);
  return <IconFont name={name} size={size} color={c} />;
}
