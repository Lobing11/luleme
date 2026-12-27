/**
 * 鹿了么 - 提醒调度（系统级提醒代理 reminderAgentManager）
 *
 * 为什么不用后台常驻 / WorkScheduler：
 *   - continuousTask 常驻耗电，且上架审核对"性健康类应用后台保活"很敏感；
 *   - WorkScheduler 最小粒度 20 分钟且会被系统合并延迟，做不出"准点闹钟"。
 *   reminderAgentManager 是系统统一调度，**重启后提醒依然有效**，代价只有一条普通权限
 *   `ohos.permission.PUBLISH_AGENT_REMINDER`（见 module.json5）。
 *
 * 每日定时提醒：ReminderRequestAlarm，daysOfWeek = 1..7，可自定义文案。
 */
import { reminderAgentManager } from '@kit.BackgroundTasksKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { SettingsStore } from '../data/SettingsStore';

/** 与 AppScope/app.json5 的 bundleName、EntryAbility 保持一致：点提醒直接拉起应用 */
const BUNDLE_NAME: string = 'com.luleme.app';
const ABILITY_NAME: string = 'EntryAbility';
/** 每日提醒默认时刻 */
export const DEFAULT_REMINDER_HOUR: number = 21;
export const DEFAULT_REMINDER_MINUTE: number = 0;
/** 默认文案：用户确认过「提醒文案允许出现在锁屏」 */
export const DEFAULT_REMINDER_TEXT: string = '是时候鹿了！';

/** 每日定时提醒的配置 */
export interface DailyReminderConfig {
  hour: number;
  minute: number;
  text: string;
}

export class ReminderScheduler {
  private static instance: ReminderScheduler | null = null;

  /**
   * 最近一次 publishReminder 的错误码。1700002 = 系统未开放提醒能力/超出配额，
   * 在部分机型（未通过 AGC 提醒能力校验的设备）上恒为失败，此时降级为应用内提醒。
   */
  lastErrorCode: number = 0;

  static getInstance(): ReminderScheduler {
    if (ReminderScheduler.instance === null) {
      ReminderScheduler.instance = new ReminderScheduler();
    }
    return ReminderScheduler.instance;
  }

  /** 发布每日定时提醒（先撤旧的），返回是否成功 */
  async applyDaily(config: DailyReminderConfig): Promise<boolean> {
    await this.cancelDaily();
    try {
      const agent = this.buildWantAgent();
      const request: reminderAgentManager.ReminderRequestAlarm = {
        reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_ALARM,
        hour: config.hour,
        minute: config.minute,
        // 1-7 对应周一到周日，全部选中即"每天"
        daysOfWeek: [1, 2, 3, 4, 5, 6, 7],
        title: '鹿了么',
        content: config.text,
        // 过期未点开时的兜底文案，同样走脱敏后的措辞
        expiredContent: config.text,
        tapDismissed: true,
        // 允许"稍后提醒"一次，间隔 5 分钟
        snoozeTimes: 1,
        timeInterval: 300,
        wantAgent: agent
      };
      const id = await reminderAgentManager.publishReminder(request);
      this.lastErrorCode = 0;
      await SettingsStore.getInstance().setReminderIds([id]);
      return true;
    } catch (err) {
      const e = err as BusinessError;
      this.lastErrorCode = e.code;
      hilog.error(0x0000, 'Reminder', 'publish failed: %{public}s %{public}s', `${e.code}`, e.message);
      return false;
    }
  }

  /** 撤销每日定时提醒（含历史遗留 id 的清理） */
  async cancelDaily(): Promise<void> {
    const store = SettingsStore.getInstance();
    const ids: number[] = await store.getReminderIds();
    for (let i = 0; i < ids.length; i++) {
      try {
        await reminderAgentManager.cancelReminder(ids[i]);
      } catch (err) {
        // 已被系统清理的 id 取消会抛错，忽略
      }
    }
    await store.setReminderIds([]);
  }

  /**
   * 清理旧版（v1.2.0）葛神模式遗留的设置与已发布的系统提醒。
   * 该功能已移除，升级后启动时调用一次，避免曾开启过的用户继续收到无法关闭的提醒。
   */
  async cleanupLegacyGeshen(): Promise<void> {
    const id: number = await SettingsStore.getInstance().clearLegacyGeshen();
    if (id > 0) {
      try {
        await reminderAgentManager.cancelReminder(id);
      } catch (err) {
        // 已失效的 id 忽略
      }
    }
  }

  /**
   * reminderAgentManager 的 WantAgent 是它自己的轻量结构（pkgName + abilityName），
   * 不是 @ohos.app.ability.wantAgent 的 WantAgent，直接给字面量即可。
   */
  private buildWantAgent(): reminderAgentManager.WantAgent {
    const agent: reminderAgentManager.WantAgent = {
      pkgName: BUNDLE_NAME,
      abilityName: ABILITY_NAME
    };
    return agent;
  }
}
