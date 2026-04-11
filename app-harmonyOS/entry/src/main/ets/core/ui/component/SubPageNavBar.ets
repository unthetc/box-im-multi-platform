
@Component
export struct SubPageNavBar {
  
  @Prop titleOverride: string = '';
  @Prop titleRes: Resource = $r('app.string.settings');
  
  @Prop lightOnDark: boolean = false;
  
  @Prop showTrailingMore: boolean = false;
  onBack: () => void = () => {};
  onTrailingMoreClick: () => void = () => {};
  @BuilderParam trailing: () => void = this.DefaultTrailing;

  @Builder
  DefaultTrailing() {
    Row()
      .width(40)
      .height(40);
  }

  private navForeground(): ResourceColor {
    return this.lightOnDark ? Color.White : $r('app.color.text_primary');
  }

  build() {
    Row() {
      Button({ type: ButtonType.Circle, stateEffect: true }) {
        SymbolGlyph($r('sys.symbol.chevron_backward'))
          .fontSize(22)
          .fontColor([this.navForeground()]);
      }
      .width(40)
      .height(40)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        this.onBack();
      });
      if (this.titleOverride.length > 0) {
        Text(this.titleOverride)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.navForeground())
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
      } else {
        Text(this.titleRes)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.navForeground())
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
      }
      Row() {
        if (this.showTrailingMore) {
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            Image($r('app.media.ic_nav_more_horiz'))
              .width(22)
              .height(22)
              .fillColor(this.navForeground());
          }
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.onTrailingMoreClick();
          });
        } else {
          this.trailing();
        }
      }
      .justifyContent(FlexAlign.End)
      .alignItems(VerticalAlign.Center)
      .constraintSize({ minWidth: 40 });
    }
    .width('100%')
    .height(48)
    .padding({ left: 4, right: 4 })
    .alignItems(VerticalAlign.Center);
  }
}
