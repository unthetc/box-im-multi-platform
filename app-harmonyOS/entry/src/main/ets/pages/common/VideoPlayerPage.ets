
import fileUri from '@ohos.file.fileuri';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct VideoPlayerPage {
  @State videoUrl: string = '';

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object>;
    const u = p['url'] as string | undefined;
    const decoded = decodeURIComponent(u ?? '').trim();
    if (decoded.length === 0) {
      this.videoUrl = '';
      return;
    }
    if (decoded.startsWith('http://') || decoded.startsWith('https://')) {
      this.videoUrl = decoded;
      return;
    }
    let path = decoded;
    if (path.startsWith('file://')) {
      path = path.substring('file://'.length);
    }
    if (path.startsWith('/')) {
      try {
        this.videoUrl = fileUri.getUriFromPath(path);
      } catch (_e) {
        this.videoUrl = `file://${path}`;
      }
    } else {
      this.videoUrl = decoded;
    }
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.pick_video'),
        lightOnDark: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });
      if (this.videoUrl.length > 0) {
        Video({ src: this.videoUrl })
          .width('100%')
          .layoutWeight(1)
          .controls(true)
          .autoPlay(true)
          .objectFit(ImageFit.Contain);
      } else {
        Text($r('app.string.placeholder_page_hint'))
          .fontColor(Color.White);
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black);
  }
}
