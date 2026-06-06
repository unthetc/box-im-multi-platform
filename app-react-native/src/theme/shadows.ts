export const shadows = {
  /** 卡片/列表项
card: Platform.select({ */    android: { elevation: 2 },
    ios: {
      shadowColor: '#000',
      shadowOffset: { width: 0, height: 1 },
      shadowOpacity: 0.1,
      shadowRadius: 2,
    },
    default: {},
  }) as object,
  /** 浮层/弹窗
modal: Platform.select({ */    android: { elevation: 8 },
    ios: {
      shadowColor: '#000',
      shadowOffset: { width: 0, height: 4 },
      shadowOpacity: 0.15,
      shadowRadius: 12,
    },
    default: {},
  }) as object,
  /** 轻量
light: Platform.select({ */    android: { elevation: 1 },
    ios: {
      shadowColor: '#000',
      shadowOffset: { width: 0, height: 1 },
      shadowOpacity: 0.06,
      shadowRadius: 1,
    },
    default: {},
  }) as object,
} as const;
