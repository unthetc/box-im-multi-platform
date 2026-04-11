
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct ImagePreviewPage {
  @State imageUrl: string = '';

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object>;
    const u = p['url'] as string | undefined;
    this.imageUrl = decodeURIComponent(u ?? '');
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.pick_image'),
        lightOnDark: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });
      if (this.imageUrl.length > 0) {
        Image(this.imageUrl)
          .width('100%')
          .layoutWeight(1)
          .objectFit(ImageFit.Contain);
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black);
  }
}
