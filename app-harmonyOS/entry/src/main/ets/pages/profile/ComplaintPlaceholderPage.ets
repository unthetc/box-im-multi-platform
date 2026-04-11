
import { getComplaintPageApi, type ComplaintPageItem } from '../../feature/profile/data/api/ComplaintApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct ComplaintPlaceholderPage {
  @State tab: number = 0;
  @State pending: ComplaintPageItem[] = [];
  @State resolved: ComplaintPageItem[] = [];
  @State loading: boolean = true;

  async loadBoth(): Promise<void> {
    this.loading = true;
    try {
      const r1 = await getComplaintPageApi(0, 1);
      const r2 = await getComplaintPageApi(0, 2);
      this.pending = isApiSuccess(r1) && r1.data != null ? r1.data : [];
      this.resolved = isApiSuccess(r2) && r2.data != null ? r2.data : [];
    } catch (_) {
      this.pending = [];
      this.resolved = [];
    }
    this.loading = false;
  }

  aboutToAppear(): void {
    void this.loadBoth();
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.complaint'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      Row() {
        Text($r('app.string.complaint_pending'))
          .fontSize(15)
          .fontColor(this.tab === 0 ? $r('app.color.tab_selected') : $r('app.color.text_secondary'))
          .padding(12)
          .onClick(() => {
            this.tab = 0;
          });
        Text($r('app.string.complaint_resolved'))
          .fontSize(15)
          .fontColor(this.tab === 1 ? $r('app.color.tab_selected') : $r('app.color.text_secondary'))
          .padding(12)
          .onClick(() => {
            this.tab = 1;
          });
      }
      .width('100%');

      if (this.loading) {
        Text($r('app.string.loading'))
          .padding(24)
          .fontColor($r('app.color.text_secondary'));
      } else {
        List() {
          ForEach(this.tab === 0 ? this.pending : this.resolved, (c: ComplaintPageItem) => {
            ListItem() {
              Column() {
                Text(c.targetName)
                  .fontSize(16)
                  .fontColor($r('app.color.text_primary'));
                Text(c.content)
                  .fontSize(14)
                  .fontColor($r('app.color.text_secondary'))
                  .maxLines(4)
                  .margin({ top: 6 });
                Text(c.createTime)
                  .fontSize(12)
                  .fontColor($r('app.color.text_tertiary'))
                  .margin({ top: 4 });
              }
              .alignItems(HorizontalAlign.Start)
              .padding(12)
              .width('100%');
            }
          }, (c: ComplaintPageItem) => String(c.id));
        }
        .layoutWeight(1)
        .width('100%');
      }
    }
    .width('100%')
    .height('100%');
  }
}
