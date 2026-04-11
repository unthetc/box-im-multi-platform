
import { Routes } from '../core/navigation/Routes';

@Entry
@Component
struct SplashPage {
  aboutToAppear(): void {
    setTimeout(() => {
      this.getUIContext().getRouter().replaceUrl({ url: Routes.INDEX });
    }, 450);
  }

  build() {
    Column() {
      Text($r('app.string.app_name_short'))
        .fontSize(26)
        .fontColor($r('app.color.text_primary'));
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor($r('app.color.start_window_background'));
  }
}
