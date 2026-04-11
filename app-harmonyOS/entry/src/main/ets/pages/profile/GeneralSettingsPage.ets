
import { SettingsPage } from '../../feature/profile/presentation/SettingsPage';

@Entry
@Component
struct GeneralSettingsPage {
  @State resumeSig: number = 0;

  onPageShow(): void {
    this.resumeSig = this.resumeSig + 1;
  }

  build() {
    Column() {
      SettingsPage({
        onBack: (): void => {
          this.getUIContext().getRouter().back();
        },
        securityOnlyEntry: false,
        resumeSig: this.resumeSig
      });
    }
    .width('100%')
    .height('100%');
  }
}
