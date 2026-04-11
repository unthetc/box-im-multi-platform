
import { BoxImDimens } from '../theme/BoxImDimens';

@Component
export struct AvatarImage {
  @Prop url: string | null = null;
  @Prop name: string = '';
  @Prop avatarSize: number = BoxImDimens.Avatar.md;
  
  @Prop placeholderType: 'person' | 'group' = 'person';

  private initials(): string {
    const t = (this.name ?? '').trim();
    if (t.length === 0) return '';
    
    const n = this.placeholderType === 'group' ? 2 : 1;
    return t.substring(0, Math.min(n, t.length));
  }

  build() {
    if (this.url != null && this.url.length > 0) {
      
      Image(this.url)
        .width(this.avatarSize)
        .height(this.avatarSize)
        .borderRadius(BoxImDimens.Radius.md)
        .objectFit(ImageFit.Cover)
        .backgroundColor($r('app.color.chat_screen_background'));
    } else if (this.initials().length > 0) {
      Column() {
        Text(this.initials())
          .fontSize(BoxImDimens.TextSize.md)
          .fontColor($r('app.color.tab_selected'));
      }
      .width(this.avatarSize)
      .height(this.avatarSize)
      .borderRadius(BoxImDimens.Radius.md)
      .backgroundColor($r('app.color.background_default'))
      .alignItems(HorizontalAlign.Center)
      .justifyContent(FlexAlign.Center);
    } else {
      Column() {
        SymbolGlyph(this.placeholderType === 'group' ? $r('sys.symbol.person_2_fill') : $r('sys.symbol.person_fill'))
          .fontSize(this.avatarSize * 0.5)
          .fontColor([$r('app.color.text_tertiary')]);
      }
      .width(this.avatarSize)
      .height(this.avatarSize)
      .borderRadius(BoxImDimens.Radius.md)
      .backgroundColor($r('app.color.background_default'))
      .alignItems(HorizontalAlign.Center)
      .justifyContent(FlexAlign.Center);
    }
  }
}

