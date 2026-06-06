export type IconFontName = keyof typeof IONICONS_MAP;

interface IconFontProps extends Omit<TextProps, 'children'> {
  name: IconFontName;
  size?: number;
  color?: string;
}

function getIoniconName(name: IconFontName): string {
  return IONICONS_MAP[name] ?? 'ellipse-outline';
}

export function IconFont({ name, size = 24, color = 'rgba(0,0,0,0.8)', style, ...rest }: IconFontProps) {
  return (
    <Ionicons
      name={getIoniconName(name) as any}
      size={size}
      color={color}
      style={StyleSheet.flatten(style)}
      {...rest}
    />
  );
}

export function IconFontFallback(  return <IconFont {...props} />;
}
