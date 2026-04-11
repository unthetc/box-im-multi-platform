
import { groupRepository } from '../../feature/group/data/repository/GroupRepositoryImpl';
import type { Group } from '../../core/domain/model/Group';
import { SubPageNavBar } from '../../core/ui/component/SubPageNavBar';
import { BoxImDimens } from '../../core/ui/theme/BoxImDimens';

interface IResourceManager {
  getStringSync(resId: number): string;
}
interface IContextWithResourceManager {
  resourceManager?: IResourceManager;
}

@Component
export struct CreateGroupPage {
  onBack: () => void = () => {};
  onCreated: (group: Group) => void = () => {};
  @State groupName: string = '';
  @State notice: string = '';
  @State errorRes: Resource | null = null;
  @State submitting: boolean = false;
  private resManager: IResourceManager | null = null;

  async submit(): Promise<void> {
    this.errorRes = null;
    const name = this.groupName.trim();
    if (!name) {
      this.errorRes = $r('app.string.error_group_name_required');
      try {
        await this.getUIContext().getPromptAction().showToast({ message: this.errorRes });
      } catch {
      }
      return;
    }
    this.submitting = true;
    const group = await groupRepository.createGroup(name, this.notice.trim() || null);
    this.submitting = false;
    if (group) {
      this.onCreated(group);
      this.onBack();
    } else {
      this.errorRes = $r('app.string.error_create_failed');
      try {
        await this.getUIContext().getPromptAction().showToast({ message: this.errorRes });
      } catch {
      }
    }
  }

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx) {
      const ctxObj: IContextWithResourceManager = ctx as IContextWithResourceManager;
      if (ctxObj.resourceManager) this.resManager = ctxObj.resourceManager;
    }
  }

  build() {
    Column() {
      SubPageNavBar({
        titleRes: $r('app.string.create_group_title'),
        onBack: () => {
          this.onBack();
        }
      });

      TextInput({ placeholder: $r('app.string.group_name_placeholder'), text: this.groupName })
        .onChange((v: string) => { this.groupName = v; })
        .width('100%')
        .height(44)
        .margin({ left: BoxImDimens.Spacing.md, right: BoxImDimens.Spacing.md, top: BoxImDimens.Spacing.md });
      TextInput({ placeholder: $r('app.string.group_notice_placeholder'), text: this.notice })
        .onChange((v: string) => { this.notice = v; })
        .width('100%')
        .height(60)
        .margin({ left: BoxImDimens.Spacing.md, right: BoxImDimens.Spacing.md, top: BoxImDimens.Spacing.sm });

      if (this.errorRes != null) {
        Text(this.errorRes)
          .fontSize(14)
          .fontColor($r('app.color.button_danger'))
          .width('100%')
          .margin({ left: BoxImDimens.Spacing.md, right: BoxImDimens.Spacing.md, top: BoxImDimens.Spacing.sm });
      }

      Button(this.submitting ? $r('app.string.creating') : $r('app.string.create_btn'))
        .width('100%')
        .margin({ left: BoxImDimens.Spacing.md, right: BoxImDimens.Spacing.md, top: BoxImDimens.Spacing.md })
        .enabled(!this.submitting)
        .onClick(() => { void this.submit(); });
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start);
  }
}
