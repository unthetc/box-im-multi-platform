
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { isApiSuccess } from '../../core/network/model/ApiResponse';
import { initiateComplaintApi, type ComplaintInitiateRequest } from '../../feature/profile/data/api/ComplaintApi';
import { Routes } from '../../core/navigation/Routes';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';

interface IResourceManager {
  getStringSync(resId: number): string;
}

interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

interface IReasonItem {
  val: number;
  label: Resource;
}

@Entry
@Component
struct ComplaintInitiatePage {
  @State targetType: number = 1;
  @State targetId: string = '';
  @State targetName: string = '';
  @State reasonType: number = 0;
  @State content: string = '';
  @State submitting: boolean = false;
  @State submitted: boolean = false;
  private resManager: IResourceManager | null = null;

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const ctxObj: IContextWithResourceManager = ctx as IContextWithResourceManager;
      if (ctxObj.resourceManager) this.resManager = ctxObj.resourceManager;
    }
    const p = this.getUIContext().getRouter().getParams() as Record<string, Object> | undefined;
    if (p == null) return;
    const typeRaw = p['type'];
    const idRaw = p['id'];
    const nameRaw = p['name'];
    const t = typeof typeRaw === 'number' ? typeRaw : parseInt(String(typeRaw ?? '1'), 10);
    this.targetType = isNaN(t) ? 1 : t;
    this.targetId = String(idRaw ?? '');
    const decoded = (() => {
      try {
        return decodeURIComponent(String(nameRaw ?? ''));
      } catch {
        return String(nameRaw ?? '');
      }
    })();
    this.targetName = decoded;
  }

  private getStr(res: Resource): string {
    return this.resManager != null ? this.resManager.getStringSync(res.id) : '';
  }

  private reasons(): IReasonItem[] {
    return [
      { val: 1, label: $r('app.string.complaint_reason_1') },
      { val: 2, label: $r('app.string.complaint_reason_2') },
      { val: 3, label: $r('app.string.complaint_reason_3') },
      { val: 99, label: $r('app.string.complaint_reason_99') }
    ];
  }

  private reasonLabelFor(val: number): Resource {
    const list = this.reasons();
    for (let i = 0; i < list.length; i++) {
      if (list[i].val === val) return list[i].label;
    }
    return $r('app.string.complaint_reason_placeholder');
  }

  private async submit(): Promise<void> {
    if (this.submitting) return;
    if (this.reasonType <= 0) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.complaint_please_select_reason') });
      } catch {
      }
      return;
    }
    if (this.content.trim().length === 0) {
      try {
        await this.getUIContext().getPromptAction().showToast({ message: $r('app.string.complaint_please_fill_content') });
      } catch {
      }
      return;
    }
    this.submitting = true;
    try {
      const req: ComplaintInitiateRequest = {
        targetType: this.targetType,
        targetId: this.targetId,
        targetName: this.targetName,
        type: this.reasonType,
        content: this.content.trim(),
        images: null
      };
      const res = await initiateComplaintApi(req);
      if (isApiSuccess(res)) {
        this.submitted = true;
      } else {
        await this.getUIContext().getPromptAction().showToast({ message: res.message ?? '' });
      }
    } catch (e) {
      const msg = e instanceof Error ? e.message : '';
      try {
        await this.getUIContext().getPromptAction().showToast({ message: msg.length > 0 ? msg : $r('app.string.load_failed') });
      } catch {
      }
    }
    this.submitting = false;
  }

  @Builder
  private SubmittedContent() {
    Column({ space: 12 }) {
      Text($r('app.string.complaint_thanks'))
        .fontSize(18)
        .fontWeight(FontWeight.Medium);
      Text($r('app.string.complaint_feedback_tip'))
        .fontSize(13)
        .fontColor($r('app.color.text_secondary'))
        .textAlign(TextAlign.Center);

      Button($r('app.string.complaint_view_history'))
        .height(BoxImDimens.Button.heightLg)
        .width('100%')
        .backgroundColor($r('app.color.background_white'))
        .fontColor($r('app.color.tab_selected'))
        .borderRadius(BoxImDimens.Radius.md)
        .margin({ top: 18 })
        .onClick(() => {
          this.getUIContext().getRouter().replaceUrl({ url: Routes.COMPLAINT_PLACEHOLDER });
        });

      Button($r('app.string.complaint_done'))
        .height(BoxImDimens.Button.heightLg)
        .width('100%')
        .backgroundColor($r('app.color.tab_selected'))
        .fontColor($r('app.color.badge_text'))
        .borderRadius(BoxImDimens.Radius.md)
        .margin({ top: 8 })
        .onClick(() => {
          this.getUIContext().getRouter().back();
        });
    }
    .layoutWeight(1)
    .width('100%')
    .padding({ left: BoxImDimens.Spacing.lg, right: BoxImDimens.Spacing.lg, top: 24, bottom: 24 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center);
  }

  @Builder
  private FormContent() {
    Scroll() {
      Column({ space: BoxImDimens.Spacing.md }) {
        Column({ space: 6 }) {
          Text($r('app.string.complaint_target'))
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'));
          Text(this.targetName.length > 0 ? this.targetName : this.targetId)
            .fontSize(16)
            .fontColor($r('app.color.text_primary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
        }
        .width('100%')
        .padding(BoxImDimens.Spacing.lg)
        .backgroundColor($r('app.color.background_white'))
        .borderRadius(BoxImDimens.Radius.lg);

        Column({ space: 6 }) {
          Text($r('app.string.complaint_reason'))
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'));
          Row() {
            Text(this.reasonType > 0 ? this.reasonLabelFor(this.reasonType) : $r('app.string.complaint_reason_placeholder'))
              .fontSize(15)
              .fontColor(this.reasonType > 0 ? $r('app.color.text_primary') : $r('app.color.text_tertiary'))
              .layoutWeight(1);
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(16)
              .fontColor([$r('app.color.text_tertiary')]);
          }
          .width('100%')
          .height(44)
          .padding({ left: 12, right: 12 })
          .backgroundColor($r('app.color.background_default'))
          .borderRadius(BoxImDimens.Radius.md)
          .onClick(async () => {
            try {
              const r = await this.getUIContext().getPromptAction().showActionMenu({
                title: this.getStr($r('app.string.complaint_reason')),
                buttons: [
                  { text: this.getStr($r('app.string.complaint_reason_1')), color: '#111111' },
                  { text: this.getStr($r('app.string.complaint_reason_2')), color: '#111111' },
                  { text: this.getStr($r('app.string.complaint_reason_3')), color: '#111111' },
                  { text: this.getStr($r('app.string.complaint_reason_99')), color: '#111111' }
                ]
              });
              const idx = (r != null && typeof r.index === 'number') ? r.index : -1;
              const list = this.reasons();
              if (idx >= 0 && idx < list.length) {
                this.reasonType = list[idx].val;
              }
            } catch {
            }
          });
        }
        .width('100%')
        .padding(BoxImDimens.Spacing.lg)
        .backgroundColor($r('app.color.background_white'))
        .borderRadius(BoxImDimens.Radius.lg);

        Column({ space: 6 }) {
          Text($r('app.string.complaint_content'))
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'));
          TextInput({ placeholder: $r('app.string.complaint_content_placeholder'), text: this.content })
            .type(InputType.Normal)
            .height(140)
            .width('100%')
            .borderRadius(BoxImDimens.Radius.md)
            .backgroundColor($r('app.color.background_default'))
            .padding(12)
            .onChange((v: string) => {
              this.content = v.length > 512 ? v.substring(0, 512) : v;
            });
          Text(`${this.content.length}/512`)
            .fontSize(11)
            .fontColor($r('app.color.text_tertiary'))
            .width('100%')
            .textAlign(TextAlign.End);
        }
        .width('100%')
        .padding(BoxImDimens.Spacing.lg)
        .backgroundColor($r('app.color.background_white'))
        .borderRadius(BoxImDimens.Radius.lg);

        Button(this.submitting ? $r('app.string.please_wait') : $r('app.string.submit'))
          .enabled(!this.submitting)
          .height(BoxImDimens.Button.heightLg)
          .width('100%')
          .backgroundColor($r('app.color.tab_selected'))
          .fontColor($r('app.color.badge_text'))
          .borderRadius(BoxImDimens.Radius.md)
          .onClick(() => {
            void this.submit();
          });
      }
      .width('100%')
      .padding({
        left: BoxImDimens.Spacing.lg,
        right: BoxImDimens.Spacing.lg,
        top: BoxImDimens.Spacing.md,
        bottom: BoxImDimens.Spacing.xl
      });
    }
    .layoutWeight(1)
    .width('100%');
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.complaint_initiate_title'),
        onBack: () => this.getUIContext().getRouter().back()
      });

      if (this.submitted) {
        this.SubmittedContent();
      } else {
        this.FormContent();
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_default'));
  }
}

