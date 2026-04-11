
import { getGroupDetailApi, updateGroupApi, type GroupResponse } from '../../feature/group/data/api/GroupApi';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';

@Entry
@Component
struct GroupEditPage {
  @State groupId: number = 0;
  @State name: string = '';
  @State notice: string = '';
  @State loading: boolean = true;
  @State saving: boolean = false;
  private snapshot: GroupResponse | null = null;

  aboutToAppear(): void {
    const p = this.getUIContext().getRouter().getParams() as Record<string, string | number>;
    const raw = p['groupId'];
    if (typeof raw === 'number' && raw > 0) {
      this.groupId = raw;
    } else if (typeof raw === 'string') {
      const n = parseInt(raw, 10);
      if (!isNaN(n) && n > 0) {
        this.groupId = n;
      }
    }
    void this.load();
  }

  async load(): Promise<void> {
    if (this.groupId <= 0) {
      this.loading = false;
      return;
    }
    this.loading = true;
    try {
      const res = await getGroupDetailApi(this.groupId);
      if (isApiSuccess(res) && res.data) {
        this.snapshot = res.data;
        this.name = res.data.name ?? '';
        this.notice = res.data.notice ?? '';
      } else {
        this.snapshot = null;
      }
    } catch {
      this.snapshot = null;
    }
    this.loading = false;
  }

  async onSave(): Promise<void> {
    if (this.snapshot == null || this.saving) {
      return;
    }
    const trimmed = this.name.trim();
    if (trimmed.length === 0) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_group_name_required') });
      } catch {
      }
      return;
    }
    this.saving = true;
    const body: GroupResponse = {
      id: this.snapshot.id,
      name: trimmed,
      headImage: this.snapshot.headImage ?? null,
      headImageThumb: this.snapshot.headImageThumb ?? null,
      ownerId: this.snapshot.ownerId,
      notice: this.notice.trim().length > 0 ? this.notice.trim() : null,
      remarkGroupName: this.snapshot.remarkGroupName ?? null
    };
    try {
      const res = await updateGroupApi(body);
      if (isApiSuccess(res)) {
        this.getUIContext().getRouter().back();
      } else {
        try {
          await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_modify_failed') });
        } catch {
        }
      }
    } catch {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.error_modify_failed') });
      } catch {
      }
    }
    this.saving = false;
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.group_edit'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      });

      if (this.loading) {
        Text($r('app.string.loading'))
          .padding(16);
      } else if (this.snapshot == null) {
        Text($r('app.string.load_failed'))
          .padding(16)
          .fontColor($r('app.color.text_tertiary'));
      } else {
        Column() {
          Text($r('app.string.group_name_placeholder'))
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .alignSelf(ItemAlign.Start)
            .margin({ left: 16, top: 12 });
          TextInput({ placeholder: $r('app.string.group_name_placeholder'), text: this.name })
            .width('100%')
            .height(44)
            .margin({ left: 16, right: 16 })
            .onChange((v: string) => {
              this.name = v;
            });
          Text($r('app.string.group_notice_placeholder'))
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .alignSelf(ItemAlign.Start)
            .margin({ left: 16, top: 16 });
          TextArea({ placeholder: $r('app.string.group_notice_placeholder'), text: this.notice })
            .width('100%')
            .height(120)
            .margin({ left: 16, right: 16 })
            .onChange((v: string) => {
              this.notice = v;
            });
          Button($r('app.string.save'))
            .width('90%')
            .margin({ top: 24 })
            .onClick(() => {
              void this.onSave();
            });
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center);
      }
    }
    .width('100%')
    .height('100%');
  }
}
