
import { AppConfig } from '../../core/common/config/AppConfig';
import { generateGroupQrcodeTokenApi, getGroupDetailApi, type BizTokenDto } from '../../feature/group/data/api/GroupApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { buildQrImageUrl } from '../../core/common/util/QrCodeImageUrl';

function buildGroupScanUrl(groupId: number, t: BizTokenDto): string {
  const base = AppConfig.SCAN_URL.trim();
  const sep = base.indexOf('?') >= 0 ? '&' : '?';
  const exp = t.expiredIn != null ? String(t.expiredIn) : '';
  return `${base}${sep}scan=1&groupId=${groupId}&token=${t.token}&tokenType=${t.type}&expiredIn=${exp}`;
}

@Entry
@Component
struct GroupQrcodePage {
  @State groupId: number = 0;
  @State allowInvite: boolean = true;
  @State groupName: string = '';
  @State scanContent: string = '';
  @State qrImageUrl: string = '';
  @State loading: boolean = true;
  @State error: boolean = false;

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, string | number | Object>;
    const raw = p['groupId'];
    if (typeof raw === 'number' && raw > 0) {
      this.groupId = raw;
    } else if (typeof raw === 'string') {
      const n = parseInt(raw, 10);
      if (!isNaN(n) && n > 0) {
        this.groupId = n;
      }
    }
    const ai = p['isAllowInvite'] as string | undefined;
    if (ai === '0' || ai === 'false') {
      this.allowInvite = false;
    }
    void this.load();
  }

  async load(): Promise<void> {
    if (this.groupId <= 0) {
      this.loading = false;
      this.error = true;
      return;
    }
    if (!this.allowInvite) {
      this.loading = false;
      this.scanContent = '';
      return;
    }
    this.loading = true;
    this.error = false;
    try {
      const gd = await getGroupDetailApi(this.groupId);
      if (isApiSuccess(gd) && gd.data) {
        this.groupName = gd.data.name ?? '';
      }
      const tr = await generateGroupQrcodeTokenApi(this.groupId);
      if (isApiSuccess(tr) && tr.data) {
        this.scanContent = buildGroupScanUrl(this.groupId, tr.data);
        this.qrImageUrl = buildQrImageUrl(this.scanContent, 240);
      } else {
        this.error = true;
        this.scanContent = '';
        this.qrImageUrl = '';
      }
    } catch {
      this.error = true;
      this.scanContent = '';
      this.qrImageUrl = '';
    }
    this.loading = false;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.group_qrcode'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (!this.allowInvite) {
        Text($r('app.string.group_qrcode_no_invite'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .padding(24);
      } else if (this.loading) {
        Text($r('app.string.group_qrcode_generating'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .padding(24);
      } else if (this.error || this.scanContent.length === 0) {
        Text($r('app.string.load_failed'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .padding(24);
      } else {
        Column() {
          if (this.groupName.length > 0) {
            Text(this.groupName)
              .fontSize(18)
              .fontColor($r('app.color.text_primary'))
              .margin({ bottom: 16 });
          } else {
            Text($r('app.string.group_qrcode'))
              .fontSize(18)
              .fontColor($r('app.color.text_primary'))
              .margin({ bottom: 16 });
          }
          if (this.qrImageUrl.length > 0) {
            Image(this.qrImageUrl)
              .width(240)
              .height(240)
              .borderRadius(12)
              .backgroundColor(Color.White);
          } else {
            Text(this.scanContent)
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .padding(16)
              .backgroundColor(Color.White)
              .borderRadius(8)
              .width('90%');
          }
          Text($r('app.string.group_qrcode_tip'))
            .fontSize(12)
            .fontColor($r('app.color.text_tertiary'))
            .margin({ top: 16 })
            .padding({ left: 24, right: 24 });
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center);
      }
    }
    .width('100%')
    .height('100%');
  }
}
