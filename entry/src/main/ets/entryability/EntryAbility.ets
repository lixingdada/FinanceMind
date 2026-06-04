import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { preferences } from '@kit.ArkData';
import { SecurityManager } from '../manager/SecurityManager';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  private securityManager: SecurityManager | null = null;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    windowStage.loadContent('pages/MainTabPage', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  async onForeground(): Promise<void> {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');

    // Check biometric lock setting
    try {
      const pref = await preferences.getPreferences(this.context, 'FinanceMindSettings');
      const bioLockOn = pref.getSync('biometric_lock_on', false) as boolean;
      if (bioLockOn) {
        if (!this.securityManager) {
          this.securityManager = new SecurityManager(this.context);
        }
        const authenticated = await this.securityManager.authenticateWithBiometrics();
        if (!authenticated) {
          // User cancelled or failed biometric auth - terminate
          hilog.info(DOMAIN, 'testTag', '%{public}s', 'Biometric auth failed, terminating');
          this.context.terminateSelf();
        }
      }
    } catch (_e) {
      // If auth check fails, allow access
    }
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}
