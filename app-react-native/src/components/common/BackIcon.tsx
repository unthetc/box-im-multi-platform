interface BackIconProps {
  size?: number;
  color?: string;
}

export function BackIcon({ size = 24, color = colors.primary }: BackIconProps) {
  return <Ionicons name="chevron-back" size={size} color={color} />;
}
