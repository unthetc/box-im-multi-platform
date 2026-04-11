
export interface ISpacing {
  xxs: number;
  xs: number;
  sm: number;
  md: number;
  lg: number;
  xl: number;
  xxl: number;
  xxxl: number;
}

export interface IRadius {
  xs: number;
  sm: number;
  md: number;
  lg: number;
  round: number;
}

export interface IAvatar {
  xs: number;
  sm: number;
  md: number;
  lg: number;
  xl: number;
  xxl: number;
}

export interface IIcon {
  xxs: number;
  xs: number;
  sm: number;
  md: number;
  lg: number;
  xxl: number;
}

export interface ITextSize {
  xxs: number;
  xs: number;
  sm: number;
  md: number;
  lg: number;
  xl: number;
  display: number;
}

export interface IButton {
  heightSm: number;
  heightMd: number;
  heightLg: number;
}

export interface IBoxImDimens {
  Spacing: ISpacing;
  Radius: IRadius;
  Avatar: IAvatar;
  Icon: IIcon;
  TextSize: ITextSize;
  Button: IButton;
}

const SpacingImpl: ISpacing = { xxs: 2, xs: 4, sm: 8, md: 12, lg: 16, xl: 20, xxl: 24, xxxl: 25 };
const RadiusImpl: IRadius = { xs: 2, sm: 5, md: 8, lg: 12, round: 48 };
const AvatarImpl: IAvatar = { xs: 28, sm: 32, md: 40, lg: 56, xl: 64, xxl: 80 };
const IconImpl: IIcon = { xxs: 14, xs: 18, sm: 20, md: 24, lg: 28, xxl: 32 };
const TextSizeImpl: ITextSize = { xxs: 10, xs: 12, sm: 14, md: 16, lg: 18, xl: 20, display: 48 };
const ButtonImpl: IButton = { heightSm: 28, heightMd: 36, heightLg: 44 };

export const BoxImDimens: IBoxImDimens = {
  Spacing: SpacingImpl,
  Radius: RadiusImpl,
  Avatar: AvatarImpl,
  Icon: IconImpl,
  TextSize: TextSizeImpl,
  Button: ButtonImpl
};
