const DOT_SIZE = 10;
const DOT_BORDER = 3;
const DOT_OFFSET = 2;

type AvatarProps = React.ComponentProps<typeof Avatar>;

interface AvatarWithOnlineDotProps extends AvatarProps {
export function AvatarWithOnlineDot({
  showOnline = false,
  online = false,
  dotSize = DOT_SIZE,
  containerStyle,
  ...avatarProps
}: AvatarWithOnlineDotProps) {
  // 稍微溢出一点，让圆点更贴近头像右下角
  const right = DOT_BORDER;
  const bottom = -DOT_BORDER;

  return (
    <View style={[styles.wrap, containerStyle]}>
      <Avatar {...avatarProps} />
      {showOnline ? (
        <View
          style={[
            styles.dotOuter,
            {
              width: dotSize + DOT_BORDER * 2,
              height: dotSize + DOT_BORDER * 2,
              borderRadius: (dotSize + DOT_BORDER * 2) / 2,
              right,
              bottom,
            },
          ]}
        >
          <View
            style={[
              styles.dotInner,
              {
                width: dotSize,
                height: dotSize,
                borderRadius: dotSize / 2,
                backgroundColor: online ? colors.online.on : colors.online.off,
              },
            ]}
          />
        </View>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  wrap: {
    position: 'relative',
  },
  dotOuter: {
    position: 'absolute',
    backgroundColor: colors.card,
    justifyContent: 'center',
    alignItems: 'center',
  },
  dotInner: {},
});
