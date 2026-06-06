import React, { useMemo, useState } from 'react';
import { Image, StyleProp, StyleSheet, Text, View, ViewStyle } from 'react-native';
import { colors } from '../../theme/colors';
import { IconFontFallback } from './IconFont';

type AvatarProps = {
  uri?: string | null;
  name?: string | null;
  size: number;
  radius?: number;
  iconName?: string;
  iconSize?: number;
  style?: StyleProp<ViewStyle>;
  textColor?: string;
  backgroundColor?: string;
};

export function Avatar({
  uri,
  name,
  size,
  radius = 8,
  iconName,
  iconSize,
  style,
  textColor = colors.primary,
  backgroundColor = colors.border,
}: AvatarProps) {
  const [loadFailed, setLoadFailed] = useState(false);
  const showImage = Boolean(uri) && !loadFailed;
  const initial = useMemo(() => {
    const trimmed = (name ?? '').trim();
    return trimmed ? trimmed.slice(0, 1).toUpperCase() : '?';
  }, [name]);

  return (
    <View
      style={[
        styles.container,
        {
          width: size,
          height: size,
          borderRadius: radius,
          backgroundColor,
        },
        style,
      ]}
    >
      {showImage ? (
        <Image
          source={{ uri: uri! }}
          style={{ width: size, height: size, borderRadius: radius }}
          resizeMode="cover"
          onError={() => setLoadFailed(true)}
        />
      ) : iconName ? (
        <IconFontFallback
          name={iconName}
          size={iconSize ?? Math.round(size * 0.5)}
          color={colors.textSecondary}
        />
      ) : (
        <Text style={[styles.initial, { color: textColor, fontSize: Math.round(size * 0.4) }]}>
          {initial}
        </Text>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    alignItems: 'center',
    justifyContent: 'center',
    overflow: 'hidden',
  },
  initial: {
    fontWeight: '600',
  },
});

