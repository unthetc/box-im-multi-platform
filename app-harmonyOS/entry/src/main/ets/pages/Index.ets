
import { TokenManager } from '../core/common/manager/TokenManager';
import { MainPage } from './MainPage';
import { LoginPage } from '../feature/auth/presentation/LoginPage';

@Entry
@Component
struct Index {
  @StorageLink('app_show_main') showMain: boolean = false;

  aboutToAppear(): void {
    
    
    AppStorage.setOrCreate('app_show_main', TokenManager.isLoggedIn());
    setTimeout(() => {
      AppStorage.setOrCreate('app_show_main', TokenManager.isLoggedIn());
    }, 500);
  }

  build() {
    Column() {
      if (this.showMain) {
        MainPage();
      } else {
        LoginPage({
          onLoginSuccess: (): void => {
            AppStorage.setOrCreate('app_show_main', true);
          }
        });
      }
    }
    .width('100%')
    .height('100%');
  }
}
