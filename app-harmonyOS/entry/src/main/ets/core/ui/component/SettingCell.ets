import { BoxImDimens } from '../theme/BoxImDimens';

@Component
export struct SettingCell {
  @Prop titleRes: Resource | null = null;
  @Prop titleOverride: string = '';
  @Prop valueRes: Resource | null = null;
  @Prop valueOverride: string = '';
  @Prop showChevron: boolean = true;
  @Prop cellEnabled: boolean = true;
  @Prop insetDivider: boolean = true;
  @Prop topRadius: number = 0;
  @Prop bottomRadius: number = 0;
  onPressed: () => void = () => {};

  private titleText(): string | Resource {
    if (this.titleOverride.length > 0) return this.titleOverride;
    if (this.titleRes != null) return this.titleRes;
    return '';
  }

  private valueText(): string | Resource {
    if (this.valueOverride.length > 0) return this.valueOverride;
    if (this.valueRes != null) return this.valueRes;
    return '';
  }

  build() {
    Column() {
      Row({ space: BoxImDimens.Spacing.sm }) {
        Text(this.titleText())
          .fontSize(16)
          .fontColor(this.cellEnabled ? $r('app.color.text_primary') : $r('app.color.text_tertiary'))
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });

        if (this.valueText() !== '') {
          Text(this.valueText())
            .fontSize(14)
            .fontColor($r('app.color.text_tertiary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
        }

        if (this.showChevron) {
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(14)
            .fontColor([$r('app.color.text_tertiary')]);
        }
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
      .opacity(this.cellEnabled ? 1 : 0.6)
      .onClick(() => {
        if (this.cellEnabled) {
          this.onPressed();
        }
      });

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

