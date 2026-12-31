import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { RecordRepository } from '../data/RecordRepository';
import { SettingsStore } from '../data/SettingsStore';
import { LOCK_UNLOCKED_KEY, QUICK_REQUESTED_KEY } from '../common/Constants';
import { WindowUtil } from '../common/WindowUtil';
import { ReminderScheduler } from '../logic/ReminderScheduler';
import { BusinessError } from '@kit.BasicServicesKit';

import { fileIo } from '@kit.CoreFileKit';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  /** 主窗口引用：隐私模式开关变化 / 回到前台时都需要重新下发 */
  private mainWindow: window.Window | null = null;
  /** 设置初始化（含旧版遗留清理）的 Promise，隐私模式需等它完成后再读取开关 */
  private settingsReady: Promise<void> | null = null;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    // 初始化本地数据层（幂等）
    AppStorage.setOrCreate(LOCK_UNLOCKED_KEY, false);
    RecordRepository.getInstance().init(this.context).catch((err: Error) => {
      hilog.error(DOMAIN, 'luleme', 'Failed to init record repository. Cause: %{public}s', err.message);
    });
    this.settingsReady = this.initSettings();
    this.receiveCard(want);
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.receiveCard(want);
  }

  // EntryAbility 也能由外部应用启动，不能只凭一个布尔参数写记录。
  private receiveCard(want: Want): void {
    const id = want.parameters?.['cardId'];
    const ticket = want.parameters?.['ticket'];
    if (typeof id !== 'string' || !/^[0-9]{1,24}$/.test(id) ||
      typeof ticket !== 'string' || ticket.length !== 36) return;
    try {
      if (fileIo.readTextSync(this.context.filesDir + '/quick_' + id) === ticket) {
        AppStorage.setOrCreate(QUICK_REQUESTED_KEY, Date.now());
      }
    } catch (err) {
      // 已移除或未绑定的卡片仅打开应用。
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    // 沉浸式：窗口铺满全屏（内容延伸到系统栏下方），系统栏保持可见
    try {
      const mainWindow = windowStage.getMainWindowSync();
      this.mainWindow = mainWindow;
      // 全屏布局：内容延伸到状态栏与导航条下方，但保留系统栏可见，
      // 这样 HDS 沉浸光感材质（渐变模糊/材质层）才能与系统栏协同工作。
      mainWindow.setWindowLayoutFullScreen(true);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set fullscreen. Cause: %{public}s', JSON.stringify(err));
    }

    // 隐私模式：截屏 / 录屏 / 任务切换缩略图遮罩（默认开启，设置页可关）
    this.applyPrivacyMode();

    this.loadIndex(windowStage);
  }

  private async loadIndex(windowStage: window.WindowStage): Promise<void> {
    await this.settingsReady;
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      WindowUtil.initialize(windowStage);
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    WindowUtil.release();
    this.mainWindow = null;
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    this.applyPrivacyMode();
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  /** 初始化设置存储，并一次性清理旧版葛神模式遗留的提醒与设置 */
  private async initSettings(): Promise<void> {
    try {
      await SettingsStore.getInstance().init(this.context);
      await ReminderScheduler.getInstance().cleanupLegacyGeshen();
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(DOMAIN, 'testTag', 'Failed to init settings. code=%{public}d msg=%{public}s', e.code, e.message);
    }
  }

  /**
   * 下发窗口隐私模式。
   *
   * setWindowPrivacyMode(true) 后，截屏、录屏与最近任务缩略图都会被遮罩，
   * 是这类"本机私密记录"应用最该有的开关；失败只记日志，不影响启动。
   */
  private async applyPrivacyMode(): Promise<void> {
    if (this.mainWindow === null) {
      return;
    }
    try {
      // 启动早期 onWindowStageCreate / onForeground 早于 onCreate 的异步设置初始化，先等待其完成
      if (this.settingsReady !== null) {
        await this.settingsReady;
      } else {
        await SettingsStore.getInstance().init(this.context);
      }
      const enabled = await SettingsStore.getInstance().isPrivacyModeEnabled();
      await this.mainWindow.setWindowPrivacyMode(enabled);
      hilog.info(DOMAIN, 'testTag', 'Window privacy mode applied: %{public}s', `${enabled}`);
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(DOMAIN, 'testTag', 'Failed to set privacy mode. code=%{public}d msg=%{public}s', e.code, e.message);
    }
  }

  onBackground(): void {
    AppStorage.setOrCreate(QUICK_REQUESTED_KEY, 0);
    // Ability has back to background：要求下次回到前台时重新解锁
    AppStorage.setOrCreate(LOCK_UNLOCKED_KEY, false);
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}
