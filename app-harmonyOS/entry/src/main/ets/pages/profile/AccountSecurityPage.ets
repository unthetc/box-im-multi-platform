
import { SettingsPage } from '../../feature/profile/presentation/SettingsPage';

@Entry
@Component
struct AccountSecurityPage {
  build() {
    Column() {
      SettingsPage({
        onBack: (): void => {
          this.getUIContext().getRouter().back();
        },
        securityOnlyEntry: true
      });
    }
    .width('100%')
    .height('100%');
  }
}
