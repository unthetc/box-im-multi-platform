import { BoxImDimens } from '../theme/BoxImDimens';

@Component
export struct SettingSwitchCell {
  @Prop titleRes: Resource | null = null;
  @Prop titleOverride: string = '';
  @Prop checked: boolean = false;
  
  @Prop cellEnabled: boolean = true;
  @Prop insetDivider: boolean = true;
  @Prop topRadius: number = 0;
  @Prop bottomRadius: number = 0;
  onCheckedChange: (checked: boolean) => void = () => {};

  private titleText(): string | Resource {
    if (this.titleOverride.length > 0) return this.titleOverride;
    if (this.titleRes != null) return this.titleRes;
    return '';
  }

  build() {
    Column() {
      Row({ space: BoxImDimens.Spacing.sm }) {
        Text(this.titleText())
          .fontSize(BoxImDimens.TextSize.md)
          .fontColor(this.cellEnabled ? $r('app.color.text_primary') : $r('app.color.text_tertiary'))
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });

        Toggle({ type: ToggleType.Switch, isOn: this.checked })
          .selectedColor($r('app.color.tab_selected'))
          .onChange((isOn: boolean) => {
            if (!this.cellEnabled) return;
            this.onCheckedChange(isOn);
          });
      }
      .width('100%')
      .padding({
        left: BoxImDimens.Spacing.lg,
        right: BoxImDimens.Spacing.lg,
        top: BoxImDimens.Spacing.md,
        bottom: BoxImDimens.Spacing.md
      })
      .backgroundColor($r('app.color.background_white'))
      .borderRadius({
        topLeft: this.topRadius,
        topRight: this.topRadius,
        bottomLeft: this.bottomRadius,
        bottomRight: this.bottomRadius
      })
      .opacity(this.cellEnabled ? 1 : 0.6);

      Divider()
        .strokeWidth(0.5)
        .color($r('app.color.divider'))
        .margin({
          left: this.insetDivider ? 56 : 0
        });
    }
    .width('100%');
  }
}

