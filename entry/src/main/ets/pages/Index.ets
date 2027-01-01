import { common } from '@kit.AbilityKit';
import { Record, siteOrigin } from '../model/RecordModel';
import { moodEmoji, formatDateTime } from '../model/RecordModel';
import { RecordRepository } from '../data/RecordRepository';
import { SettingsStore } from '../data/SettingsStore';
import { CalendarHeatmap } from '../components/CalendarHeatmap';
import { RecordEdit } from './RecordEdit';
import { StatsPage } from './Stats';
import { SettingsPage } from './Settings';
import { YearBook } from './YearBook';
import { LockPage } from './Lock';
import { EmptyState } from '../components/EmptyState';
import { StatTile } from '../components/StatTile';
import { NavIconButton } from '../components/NavIconButton';
import { BottomTabBar } from '../components/BottomTabBar';
import { LengthMetrics } from '@kit.ArkUI';
import {
  HdsAnimationMode,
  HdsNavigation,
  HdsNavigationTitleBarOptions,
  HdsNavigationTitleMode,
  HdsTabs,
  HdsTabsController,
  HdsTabsFloatingStyle,
  hdsMaterial,
  ScrollEffectType
} from '@kit.UIDesignKit';
import { buildSystemMaterialParams, sanitizeMaterialLevel } from '../common/MaterialConfig';
import { MaterialUtil } from '../common/MaterialUtil';
import {
  ROUTE_RECORD_EDIT,
  ROUTE_LOCK,
  ROUTE_YEARBOOK,
  RecordEditParam,
  LOCK_UNLOCKED_KEY,
  QUICK_REQUESTED_KEY,
  HEAT_COLORS
} from '../common/Constants';
import {
  countInMonth,
  countToday,
  currentStreak,
  totalCount,
  recordsOnDay,
  countByDayOfMonth
} from '../logic/StatsCalculator';
import { shiftMonth } from '../logic/CalendarUtil';
import {
  BAR_HEIGHT,
  BAR_WIDTH,
  CARD_GAP,
  CARD_PADDING,
  CARD_RADIUS,
  PAGE_PADDING,
  pageBottomPadding,
  TITLE_BAR_HEIGHT
} from '../common/DesignTokens';

@Entry
@Component
struct Index {
  pathStack: NavPathStack = new NavPathStack();
  private tabsController: HdsTabsController = new HdsTabsController();

  @State currentTab: number = 0;
  /** 上一个 Tab 切换时间戳，用于丢弃连点产生的重复切换 */
  private lastTabSwitchMs: number = 0;
  @State statsTick: number = 0;
  /** 全局共享材质档位：设置页改动后首页标题栏与底栏即时刷新 */
  @StorageLink('luleme_material_level') materialLevelValue: number = 10;
  /** 底部导航条高度（vp），由 WindowUtil 写入 */
  @StorageLink('luleme_navi_indicator_height') naviIndicatorHeight: number = 0;
  /** 状态栏高度（vp），用于内容避让悬浮标题栏 */
  @StorageLink('luleme_status_bar_height') statusBarHeight: number = 0;
  /** 是否在滚动时隐藏底部页签（折叠屏/宽屏才启用，普通直板机保持常显） */
  @StorageLink('luleme_need_dynamic_hide_bar') needDynamicHideBar: boolean = false;

  /** 三个 Tab 的滚动容器：供标题栏渐变模糊、滚动隐藏和底栏动画共用 */
  private homeScroller: Scroller = new Scroller();
  private statsScroller: Scroller = new Scroller();
  private settingsScroller: Scroller = new Scroller();
  /** 底栏当前是否处于「滚动隐藏」状态 */
  private isScrollUp: boolean = false;
  /** 宽屏滚动隐藏底栏时同步隐藏 BottomTabBar 覆盖层 */
  @State tabBarOverlayHidden: boolean = false;

  @State records: Record[] = [];
  @State viewYear: number = 2025;
  @State viewMonth: number = 0;
  @State monthTotal: number = 0;
  @State todayTotal: number = 0;
  @State streak: number = 0;
  @State grandTotal: number = 0;

  @State showDaySheet: boolean = false;
  @State sheetDateMs: number = 0;
  @State sheetTitle: string = '';
  @State sheetRecords: Record[] = [];

  /** 删除后 3 秒内可撤销：只在内存里留"最近一条"被删记录 */
  @State undoVisible: boolean = false;
  // 应用内提醒：后台提醒不可用时，至少保证打开应用能看到
  @State reminderBanner: string = '';
  private undoRecord: Record | null = null;
  private undoTimer: number = -1;

  /**
   * 记录变更回调：任何页面（新增 / 编辑 / 删除 / 清空 / 导入）写库后都会广播，
   * 首页在这里重读数据。之前没有这条通道，弹栈回首页时 onPageShow 不会触发，
   * 日历热力图和今日/本月/连续三个数字就永远停在进入详情前的那一版。
   */
  private onRecordsChanged: () => void = () => {
    this.refresh();
  };

  aboutToAppear(): void {
    const now = new Date();
    this.viewYear = now.getFullYear();
    this.viewMonth = now.getMonth();
    RecordRepository.getInstance().subscribe(this.onRecordsChanged);
    this.refresh();
    this.restoreVisitArmed();
  }

  aboutToDisappear(): void {
    RecordRepository.getInstance().unsubscribe(this.onRecordsChanged);
  }

  onPageShow(): void {
    this.refresh();
    this.checkLock();
    this.loadMaterialLevel();
  }

  private async loadMaterialLevel(): Promise<void> {
    const stored = await SettingsStore.getInstance().getMaterialLevel();
    const level: hdsMaterial.MaterialLevel = sanitizeMaterialLevel(stored);
    if (this.materialLevelValue !== level) {
      this.materialLevelValue = level;
    }
  }

  private currentMaterialLevel(): hdsMaterial.MaterialLevel {
    return sanitizeMaterialLevel(this.materialLevelValue);
  }

  /**
   * 滚动驱动底栏显隐（对照示例 handleTabBarAnimation）。
   * 仅在接近方形的折叠屏/宽屏上启用，避免普通手机上滑动内容时底栏频繁躲藏。
   */
  private handleTabBarAnimation(yOffset: number): void {
    if (!this.needDynamicHideBar) {
      return;
    }
    if (yOffset > 0 && !this.isScrollUp) {
      this.isScrollUp = true;
      this.tabBarOverlayHidden = true;
      this.tabsController.applyHideAnimation(HdsAnimationMode.SCROLL_ANIMATION);
    } else if (yOffset < 0 && this.isScrollUp) {
      this.isScrollUp = false;
      this.tabBarOverlayHidden = false;
      this.tabsController.applyShowAnimation(HdsAnimationMode.SCROLL_ANIMATION);
    }
  }

  /** 日详情底部弹层：THICK UI Material；不支持时回退卡片底色 */
  private daySheetOptions(): SheetOptions {
    const options: SheetOptions = {
      height: 440,
      showClose: true,
      dragBar: true,
      backgroundColor: $r('app.color.color_card')
    };
    return MaterialUtil.getMaterialOptions<SheetOptions>(options) as SheetOptions;
  }

  @StorageLink(QUICK_REQUESTED_KEY) @Watch('cardChanged') pendingCard: number = 0;
  @StorageLink(LOCK_UNLOCKED_KEY) @Watch('cardChanged') cardUnlocked: boolean = false;

  private cardChanged(): void {
    if (this.pendingCard && this.cardUnlocked) {
      setTimeout(() => { this.checkLock(); }, 0);
    } else if (this.pendingCard) {
      this.checkLock();
    }
  }

  private async checkLock(): Promise<void> {
    const enabled = await SettingsStore.getInstance().isLockEnabled();
    if (enabled && !this.cardUnlocked) {
      if (!this.pathStack.getAllPathName().includes(ROUTE_LOCK)) {
        this.pathStack.pushPathByName(ROUTE_LOCK, null, false);
      }
      return;
    }
    const requested = this.pendingCard;
    if (!requested) return;
    this.pendingCard = 0;
    if (Date.now() - requested > 60000) {
      this.getUIContext().getPromptAction().showToast({ message: '速记已超时，请重新记录' });
      return;
    }
    if (this.pathStack.getAllPathName().includes(ROUTE_YEARBOOK)) {
      this.pathStack.pop(false);
    }
    if (this.pathStack.size() > 0) {
      this.getUIContext().getPromptAction().showToast({ message: '请先返回首页，当前内容已保留，未新增记录' });
      return;
    }
    this.selectTab(0);
    await this.quick();
  }

  /**
   * 计算「打开应用时」的提醒文案。
   *
   * 背景：部分机型未通过系统提醒能力校验，reminderAgentManager.publishReminder 恒失败
   * （错误码 1700002），后台提醒无法送达。此时降级为应用内提示：到点且当天还没记录就提示。
   */
  private async updateReminderBanner(): Promise<void> {
    let message: string = '';
    try {
      const store = SettingsStore.getInstance();
      if (await store.isReminderEnabled()) {
        const hour: number = await store.getReminderHour();
        const minute: number = await store.getReminderMinute();
        const now = new Date();
        const passed: boolean = now.getHours() * 60 + now.getMinutes() >= hour * 60 + minute;
        if (passed && this.todayTotal === 0) {
          message = await store.getReminderText();
        }
      }
    } catch (err) {
      message = '';
    }
    if (message !== this.reminderBanner) {
      this.reminderBanner = message;
    }
  }

  private async refresh(): Promise<void> {
    try {
      const all = await RecordRepository.getInstance().getAll();
      this.records = all;
      this.recent = '';
      for (let i = 0; i < all.length; i++) {
        const origin = siteOrigin(all[i].site ?? '');
        if (origin.length > 0) { this.recent = origin; break; }
      }
      if (this.armed.length > 0 && !all.some((r: Record) => r.site === this.armed)) {
        this.clearVisitArmedState();
      }
      if (this.showDaySheet) {
        this.sheetRecords = recordsOnDay(this.records, this.sheetDateMs);
      }
      this.recomputeStats();
      // 数据变了才通知统计页重算；切换 Tab 本身不再触发任何数据读取
      this.statsTick++;
      await this.updateReminderBanner();
    } catch (err) {
      // 读库失败时保留上一版数据，但要把原因留在日志里
      // （此前这里是空 catch，初始化竞态被静默吞掉，排查时没有任何线索）
      const e = err as Error;
      console.error(`[Index] refresh failed: ${e.message}`);
    }
  }

  private recomputeStats(): void {
    const now = Date.now();
    this.monthTotal = countInMonth(this.records, this.viewYear, this.viewMonth);
    this.todayTotal = countToday(this.records, now);
    this.streak = currentStreak(this.records, now);
    this.grandTotal = totalCount(this.records);
  }

  private todayDayOfView(): number {
    const now = new Date();
    if (now.getFullYear() === this.viewYear && now.getMonth() === this.viewMonth) {
      return now.getDate();
    }
    return 0;
  }

  private monthLabel(): string {
    return `${this.viewYear}年${this.viewMonth + 1}月`;
  }

  private prevMonth(): void {
    const m = shiftMonth(this.viewYear, this.viewMonth, -1);
    this.viewYear = m.year;
    this.viewMonth = m.month;
    this.recomputeStats();
  }

  private nextMonth(): void {
    const now = new Date();
    if (this.viewYear === now.getFullYear() && this.viewMonth === now.getMonth()) {
      return;
    }
    const m = shiftMonth(this.viewYear, this.viewMonth, 1);
    this.viewYear = m.year;
    this.viewMonth = m.month;
    this.recomputeStats();
  }

  private dayCountsOfView(): Map<number, number> {
    return countByDayOfMonth(this.records, this.viewYear, this.viewMonth);
  }

  /**
   * 把「日 → 次数」的 Map 摊平成下标数组（0 号位留空），供 @Prop 传参。
   * @Prop 对 Map 的深拷贝不可靠，数组能保证换月时网格一定拿到新数据。
   */
  private dayCountsArray(): number[] {
    const counts: number[] = new Array<number>(32).fill(0);
    const map = this.dayCountsOfView();
    map.forEach((value: number, key: number) => {
      if (key >= 1 && key <= 31) {
        counts[key] = value;
      }
    });
    return counts;
  }

  private onDayTap(day: number): void {
    const d = new Date(this.viewYear, this.viewMonth, day, 0, 0, 0, 0);
    const dayStart = d.getTime();
    this.sheetDateMs = dayStart;
    this.sheetTitle = `${this.viewYear}年${this.viewMonth + 1}月${day}日`;
    this.sheetRecords = recordsOnDay(this.records, dayStart);
    this.showDaySheet = true;
  }

  @State quickId: number = -1;
  @State recent: string = '';
  @State armed: string = '';
  private expiry: number = 0;
  private armTimer: number = -1;
  private busy: boolean = false;
  private lastQuick: number = 0;

  private persistVisitArmed(site: string, expiry: number): void {
    SettingsStore.getInstance().setVisitArmed(site, expiry).catch((err: Error) => {
      console.error(`[Index] persistVisitArmed failed: ${err.message}`);
    });
  }

  private clearVisitArmedState(): void {
    this.armed = '';
    this.expiry = 0;
    if (this.armTimer >= 0) {
      clearTimeout(this.armTimer);
      this.armTimer = -1;
    }
    SettingsStore.getInstance().clearVisitArmed().catch((err: Error) => {
      console.error(`[Index] clearVisitArmed failed: ${err.message}`);
    });
  }

  private scheduleArmExpiry(): void {
    if (this.armTimer >= 0) {
      clearTimeout(this.armTimer);
      this.armTimer = -1;
    }
    const delay: number = this.expiry - Date.now();
    if (delay <= 0) {
      this.clearVisitArmedState();
      return;
    }
    this.armTimer = setTimeout(() => {
      this.armTimer = -1;
      if (this.expiry > 0 && Date.now() >= this.expiry) {
        this.clearVisitArmedState();
      }
    }, delay);
  }

  /** 进程被回收后恢复尚未过期的回访待关联域名（仅恢复规范化后的 HTTPS 域名） */
  private async restoreVisitArmed(): Promise<void> {
    try {
      const store = SettingsStore.getInstance();
      const site = await store.getVisitArmedSite();
      const expiry = await store.getVisitArmedExpiry();
      const origin = siteOrigin(site);
      if (origin.length === 0 || expiry <= Date.now()) {
        if (site.length > 0 || expiry > 0) {
          await store.clearVisitArmed();
        }
        return;
      }
      if (this.armed.length === 0) {
        this.armed = origin;
        this.expiry = expiry;
        this.scheduleArmExpiry();
      }
    } catch (err) {
      const e = err as Error;
      console.error(`[Index] restoreVisitArmed failed: ${e.message}`);
    }
  }

  private async visit(raw: string): Promise<void> {
    const origin = siteOrigin(raw);
    if (!origin) return;
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      await ctx.startAbility({action: 'ohos.want.action.viewData', uri: origin});
      this.armed = origin;
      this.expiry = Date.now() + 1800000;
      this.persistVisitArmed(origin, this.expiry);
      this.scheduleArmExpiry();
    } catch (err) {
      this.getUIContext().getPromptAction().showToast({message: '无法打开浏览器'});
    }
  }

  private async quick(): Promise<void> {
    const t = Date.now();
    if (this.busy || t - this.lastQuick < 2000) return;
    this.busy = true;
    try {
      const site: string = this.expiry > t ? this.armed : '';
      const id = await RecordRepository.getInstance().add(t, -1, '', site);
      if (this.armed.length > 0 || this.expiry > 0) {
        this.clearVisitArmedState();
      }
      this.lastQuick = t;
      this.quickId = id;
      setTimeout(() => { if (this.quickId === id) this.quickId = -1; }, 5000);
      await this.refresh();
    } catch (err) {
      this.getUIContext().getPromptAction().showToast({message: '保存失败，请重试'});
    } finally { this.busy = false; }
  }

  private async undoQuick(): Promise<void> {
    if (Date.now() - this.lastQuick < 600) return;
    const id = this.quickId;
    if (id < 0) return;
    this.quickId = -1;
    await RecordRepository.getInstance().remove(id);
    this.lastQuick = 0;
    await this.refresh();
  }

  private addRecord(): void {
    const param: RecordEditParam = {};
    this.pathStack.pushPathByName(ROUTE_RECORD_EDIT, param);
  }

  private addForSheetDate(): void {
    const param: RecordEditParam = { date: this.sheetDateMs };
    this.showDaySheet = false;
    this.pathStack.pushPathByName(ROUTE_RECORD_EDIT, param);
  }

  private editRecord(id: number): void {
    this.showDaySheet = false;
    const param: RecordEditParam = { id: id };
    this.pathStack.pushPathByName(ROUTE_RECORD_EDIT, param);
  }

  private confirmDelete(id: number): void {
    this.getUIContext().showAlertDialog({
      title: '删除这条记录？',
      message: '删除后 3 秒内可撤销',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: $r('app.color.color_danger'),
        action: () => {
          this.deleteRecord(id);
        }
      }
    });
  }

  /**
   * 删除记录。
   *
   * 这里不再弹"已删除"就走人 —— 误删是这类应用的致命伤，所以删完在面板里留 3 秒撤销条。
   * 记录本身已从库里删掉，撤销是把同一条（时间/心情/备注）重新插回去；id 会变，但用户不可见。
   */
  private async deleteRecord(id: number): Promise<void> {
    let removed: Record | null = null;
    for (let i = 0; i < this.sheetRecords.length; i++) {
      if (this.sheetRecords[i].id === id) {
        removed = this.sheetRecords[i];
        break;
      }
    }
    await RecordRepository.getInstance().remove(id);
    await this.refresh();
    this.sheetRecords = recordsOnDay(this.records, this.sheetDateMs);
    if (removed !== null) {
      this.showUndoBar(removed);
    }
  }

  private showUndoBar(record: Record): void {
    this.undoRecord = record;
    this.undoVisible = true;
    if (this.undoTimer >= 0) {
      clearTimeout(this.undoTimer);
    }
    this.undoTimer = setTimeout(() => {
      this.undoTimer = -1;
      this.undoVisible = false;
      this.undoRecord = null;
    }, 3000);
  }

  private async undoDelete(): Promise<void> {
    const record: Record | null = this.undoRecord;
    if (record === null) {
      return;
    }
    if (this.undoTimer >= 0) {
      clearTimeout(this.undoTimer);
      this.undoTimer = -1;
    }
    this.undoVisible = false;
    this.undoRecord = null;
    await RecordRepository.getInstance().add(record.timestamp, record.mood, record.note, record.site ?? '');
    await this.refresh();
    this.sheetRecords = recordsOnDay(this.records, this.sheetDateMs);
    this.getUIContext().getPromptAction().showToast({ message: '已恢复' });
  }

  @Builder
  PageMap(name: string) {
    if (name === ROUTE_RECORD_EDIT) {
      RecordEdit()
    } else if (name === ROUTE_YEARBOOK) {
      YearBook({ records: this.records, close: () => { this.pathStack.pop(); } })
    } else if (name === ROUTE_LOCK) {
      LockPage()
    }
  }

  private currentTitle(): string {
    if (this.currentTab === 1) {
      return '统计';
    }
    if (this.currentTab === 2) {
      return '设置';
    }
    return '鹿了么';
  }

  /**
   * 底部 Tab 切换（跟手 + 防连点）
   *
   * 之前有两个问题：
   *   1) 高亮状态只在 HdsTabs 的 onChange 里更新，而 onChange 在**切换动画结束后**才回调，
   *      于是点下去到高亮变色之间有 ~150ms 空窗，主观上就是"点了没反应"；
   *   2) 为了掩盖首帧构建开销，又给三个页面根容器挂了「opacity 0.86→1 + 上浮 6vp」的自定义动画。
   *      这套动画和 HdsTabs 自己的横向位移同时进行，两个方向叠加，观感就是"抖一下/弹一下"。
   *
   * 现在：点击先同步 currentTab（高亮与标题同帧变化），位移交给 HdsTabs，
   * 页面本身不再叠任何自定义动画 —— 三个页面早已被 cachedMaxCount 预构建，没有需要掩盖的首帧开销。
   */
  private selectTab(idx: number): boolean {
    if (idx === this.currentTab) {
      return false;
    }
    const now = Date.now();
    if (now - this.lastTabSwitchMs < 120) {
      return false; // 连点冷却：丢弃 120ms 内的重复点击，避免事件排队
    }
    this.lastTabSwitchMs = now;

    this.currentTab = idx;
    this.tabsController.changeIndex(idx);
    // 切换 Tab 时恢复底栏，避免在隐藏状态下换页后一直看不到导航
    if (this.needDynamicHideBar && this.isScrollUp) {
      this.isScrollUp = false;
      this.tabBarOverlayHidden = false;
      this.tabsController.applyShowAnimation(HdsAnimationMode.CLICK_ANIMATION);
    }
    // 回到日历时的数据对齐放到 onChange（切换动画结束后）执行，
    // 避免动画期间重建首页内容造成卡顿或跳变。
    return true;
  }

  /** 标题栏沉浸光感（HdsNavigation.titleBar.style）；材质档位统一在设置页调整 */
  private titleBarOptions(): HdsNavigationTitleBarOptions {
    return {
      style: {
        scrollEffectOpts: {
          enableScrollEffect: true,
          scrollEffectType: ScrollEffectType.GRADIENT_BLUR,
          blurEffectiveEndOffset: LengthMetrics.vp(this.statusBarHeight + TITLE_BAR_HEIGHT)
        },
        systemMaterialEffect: buildSystemMaterialParams(this.currentMaterialLevel())
      },
      content: {
        title: {
          mainTitle: this.currentTitle()
        }
      },
      avoidLayoutSafeArea: true,
      enableComponentSafeArea: false
    };
  }

  /**
   * 底部悬浮导航沉浸光感（HdsTabs.barFloatingStyle）
   *
   * 注意：这里**不再配置 miniBar**。配置 miniBar 后 HdsTabs 会把「胶囊栏 + 迷你栏」
   * 并排布局，胶囊栏被压缩、迷你栏被推到屏幕右缘之外，导致：
   *   1) 右下角出现第二个齿轮「设置」入口（与胶囊栏重复）；
   *   2) 迷你栏标题被挤压成竖排文字并溢出屏幕（旧版 UI 的显示异常）。
   * 该应用不需要「滚动收起为迷你栏」的行为，故整体移除。
   */
  private barBottomMargin(): number {
    return 8 + this.naviIndicatorHeight;
  }

  private barFloatingStyle(): HdsTabsFloatingStyle {
    return {
      // 显式锁定宽度：BottomTabBar 覆盖层与玻璃背板必须同宽，否则胶囊会和槽位错位
      barWidth: { smallWidth: BAR_WIDTH, mediumWidth: BAR_WIDTH, largeWidth: BAR_WIDTH },
      barSideMargin: PAGE_PADDING,
      barBottomMargin: this.barBottomMargin(),
      adaptToHandedness: true,
      systemMaterialEffect: buildSystemMaterialParams(this.currentMaterialLevel())
    };
  }

  /** HdsTabs 只渲染玻璃背板与页签槽位；选中胶囊、图标与拖动由 BottomTabBar 覆盖层负责 */
  @Builder
  tabBarPlaceholder() {
    Column().width('100%').height('100%')
  }

  @Builder
  recordRow(r: Record) {
    Row({ space: 10 }) {
      Text(moodEmoji(r.mood))
        .fontSize(22)
      Column({ space: 2 }) {
        Text(formatDateTime(r.timestamp))
          .fontSize(14)
          .fontColor($r('app.color.color_text_primary'))
        if (r.note.length > 0) {
          Text(r.note)
            .fontSize(12)
            .fontColor($r('app.color.color_text_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (r.site) {
        Button('回访').height(40).fontSize(14).onClick(() => { this.visit(r.site ?? ''); })
      }
      Button('编辑')
        .fontSize(12)
        .height(36)
        .fontColor($r('app.color.color_primary'))
        .backgroundColor($r('app.color.color_primary_soft'))
        .stateStyles({
          pressed: {
            .backgroundColor($r('app.color.color_press'))
          },
          normal: {
            .backgroundColor($r('app.color.color_primary_soft'))
          }
        })
        .onClick(() => {
          this.editRecord(r.id);
        })
      Button('删除')
        .fontSize(12)
        .height(36)
        .fontColor($r('app.color.color_danger'))
        .backgroundColor($r('app.color.color_card'))
        .border({ width: 1, color: $r('app.color.color_danger') })
        .stateStyles({
          pressed: {
            .backgroundColor($r('app.color.color_press'))
          },
          normal: {
            .backgroundColor($r('app.color.color_card'))
          }
        })
        .onClick(() => {
          this.confirmDelete(r.id);
        })
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  reminderBannerCard() {
    Row({ space: 10 }) {
      Text('🦌')
        .fontSize(20)
      Column({ space: 2 }) {
        Text(this.reminderBanner)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.color_text_primary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text('打开应用时提醒 · 后台通知需系统授权')
          .fontSize(11)
          .fontColor($r('app.color.color_text_secondary'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Button('知道了')
        .fontSize(12)
        .height(30)
        .padding({ left: 12, right: 12 })
        .fontColor($r('app.color.color_primary'))
        .backgroundColor($r('app.color.color_primary_soft'))
        .borderRadius(15)
        .onClick(() => {
          this.reminderBanner = '';
        })
        .accessibilityText('关闭提醒')
    }
    .width('100%')
    .padding({ left: 14, right: 10, top: 10, bottom: 10 })
    .borderRadius(CARD_RADIUS)
    .backgroundColor($r('app.color.color_card'))
  }

  @Builder
  undoBar() {
    Row({ space: 12 }) {
      Text('已删除 1 条记录')
        .fontSize(13)
        .fontColor($r('app.color.color_text_primary'))
      Blank()
      Button('撤销')
        .fontSize(13)
        .height(32)
        .fontColor($r('app.color.color_white'))
        .backgroundColor($r('app.color.color_primary'))
        .borderRadius(16)
        .onClick(() => {
          this.undoDelete();
        })
        .accessibilityText('撤销删除')
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
    .borderRadius(12)
    .backgroundColor($r('app.color.color_primary_soft'))
  }

  @Builder
  daySheet() {
    Column({ space: 8 }) {
      Text(this.sheetTitle)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.color_text_primary'))
      Divider()
        .color($r('app.color.color_border'))
      if (this.sheetRecords.length === 0) {
        // 空态在内容区居中，主按钮始终贴在面板底部
        Column() {
          EmptyState({ title: '暂无记录', desc: '点击下方按钮添加一条记录' })
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 4 }) {
          ForEach(this.sheetRecords, (r: Record) => {
            ListItem() {
              this.recordRow(r)
            }
          }, (r: Record) => r.id.toString())
        }
        .layoutWeight(1)
        .width('100%')
      }
      if (this.undoVisible) {
        this.undoBar()
      }
      Button('添加一条记录')
        .width('100%')
        .height(44)
        .fontSize(15)
        .fontColor($r('app.color.color_white'))
        .backgroundColor($r('app.color.color_primary'))
        .borderRadius(22)
        .onClick(() => {
          this.addForSheetDate();
        })
    }
    .width('100%')
    .height('100%')
    .padding(16)
    // 弹层背景交给 SheetOptions（材质 / 降级底色），内容保持透明
    .backgroundColor(Color.Transparent)
  }

  build() {
    HdsNavigation(this.pathStack) {
      Stack({ alignContent: Alignment.Bottom }) {
      // 不传 index：页面切换只由 tabsController 驱动，currentTab 仅用于高亮/标题同步。
      // 若把 currentTab 回绑到 index，滑动阈值触发 onSelected 时改写 index 会打断 HdsTabs 跟手动画，
      // 页面在动画开始瞬间直接跳到目标页，观感就是「左右翻页时突兀地跳一下」。
      HdsTabs({ controller: this.tabsController }) {
        TabContent() {
          Column() {
            // 上半部分可滚动：热力图 + 图例 + 迷你统计 + 空态
            Scroll(this.homeScroller) {
              Column({ space: CARD_GAP }) {
                Stack({alignContent: Alignment.Start}) {
                  Image($r('app.media.muse')).width('100%').height(158).objectFit(ImageFit.Cover).borderRadius(22)
                  Column({space: 6}) {
                    Text('今日记录').fontColor($r('app.color.color_hero_text')).fontSize(15)
                    Text(this.todayTotal.toString()).fontFamily('serif').fontWeight(FontWeight.Medium).fontSize(34).fontColor($r('app.color.color_hero_text'))
                  }.margin({left: 22})
                }.width('100%')
                if (this.recent.length > 0) {
                  Button(this.armed ? '取消下次关联' : '打开上次网站 · 30 分钟内速记关联')
                    .fontSize(14).height(48).width('100%').fontColor($r('app.color.color_quick_soft_text')).backgroundColor($r('app.color.color_quick_soft'))
                    .onClick(() => { if (this.armed) this.clearVisitArmedState(); else this.visit(this.recent); })
                }
                Column({ space: 8 }) {
                  Row() {
                    Text(this.monthLabel())
                      .fontFamily('serif')
                      .fontSize(19)
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.color_text_primary'))
                    Blank()
                    Row({ space: 4 }) {
                      NavIconButton({
                        icon: $r('sys.symbol.chevron_left'),
                        desc: '上个月',
                        active: true,
                        onTap: () => {
                          this.prevMonth();
                        }
                      })
                      NavIconButton({
                        icon: $r('sys.symbol.chevron_right'),
                        desc: '下个月',
                        active: this.canGoNextMonth(),
                        onTap: () => {
                          this.nextMonth();
                        }
                      })
                    }
                  }
                  .width('100%')
                  .height(36)

                  CalendarHeatmap({
                    year: this.viewYear,
                    month: this.viewMonth,
                    dayCounts: this.dayCountsArray(),
                    todayDay: this.todayDayOfView(),
                    onDayTap: (day: number) => {
                      this.onDayTap(day);
                    }
                  })

                  Row({ space: 6 }) {
                    Text('少')
                      .fontSize(12)
                      .fontColor($r('app.color.color_text_secondary'))
                    ForEach(HEAT_COLORS, (c: Resource, idx: number) => {
                      Circle({ width: 10, height: 10 })
                        .fill(c)
                    }, (c: Resource, idx: number) => idx.toString())
                    Text('多')
                      .fontSize(12)
                      .fontColor($r('app.color.color_text_secondary'))
                  }
                  .width('100%')
                  .justifyContent(FlexAlign.End)
                }
                .width('100%')
                .padding(CARD_PADDING)
                .borderRadius(CARD_RADIUS)
                .backgroundColor($r('app.color.color_card'))

                Row({ space: 10 }) {
                  StatTile({ title: '今日', value: this.todayTotal.toString(), unit: '次', tileHeight: 72,
                    valueFontSize: 22 })
                  StatTile({ title: '本月', value: this.monthTotal.toString(), unit: '次', tileHeight: 72,
                    valueFontSize: 22 })
                  StatTile({ title: '连续', value: this.streak.toString(), unit: '天', tileHeight: 72,
                    valueFontSize: 22 })
                }
                .width('100%')

                if (this.reminderBanner.length > 0) {
                  this.reminderBannerCard()
                }

                if (this.grandTotal === 0) {
                  EmptyState({ title: '还没有记录', desc: '点击下方按钮开始记录，点日历格可查看当天详情' })
                    .width('100%')
                }
              }
              .width('100%')
              .padding({ top: 12, bottom: 16 })
            }
            .width('100%')
            .layoutWeight(1)
            .align(Alignment.Top)
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
            .onScrollFrameBegin((offset: number, state: ScrollState) => {
              this.handleTabBarAnimation(offset);
              return { offsetRemain: offset };
            })

            // 主操作常驻底部：不再依赖剩余高度，任何屏幕都能点到
            Row({space: 10}) {
              Button('详细记录').layoutWeight(1).height(54).fontSize(16)
                .backgroundColor($r('app.color.color_quick_soft')).fontColor($r('app.color.color_quick_soft_text')).onClick(() => {this.addRecord();})
              Button(this.quickId >= 0 ? '已保存 · 撤销' : '＋ 一键记录')
                .layoutWeight(1.4).height(54).fontSize(16).fontWeight(FontWeight.Medium)
                .backgroundColor($r('app.color.color_quick_primary')).fontColor($r('app.color.color_quick_primary_text'))
                .onClick(() => { if (this.quickId >= 0) this.undoQuick(); else this.quick(); })
            }.width('100%').margin({top: 8})
          }
          .width('100%')
          .height('100%')
          .padding({
            left: PAGE_PADDING,
            right: PAGE_PADDING,
            top: this.statusBarHeight + TITLE_BAR_HEIGHT,
            bottom: pageBottomPadding(this.naviIndicatorHeight)
          })
          .backgroundColor($r('app.color.color_bg'))
          .bindSheet($$this.showDaySheet, this.daySheet(), this.daySheetOptions())
        }
        .tabBar(this.tabBarPlaceholder())

        TabContent() {
          Column() {
            StatsPage({
              refreshTick: this.statsTick,
              openYear: () => { this.pathStack.pushPathByName(ROUTE_YEARBOOK, null); },
              scroller: this.statsScroller,
              onScrollFrame: (yOffset: number) => {
                this.handleTabBarAnimation(yOffset);
              }
            })
          }
          .width('100%')
          .height('100%')
        }
        .tabBar(this.tabBarPlaceholder())

        TabContent() {
          Column() {
            SettingsPage({
              scroller: this.settingsScroller,
              onScrollFrame: (yOffset: number) => {
                this.handleTabBarAnimation(yOffset);
              }
            })
          }
          .width('100%')
          .height('100%')
        }
        .tabBar(this.tabBarPlaceholder())
      }
      .barPosition(BarPosition.End)
      .barHeight(BAR_HEIGHT)
      .barBackgroundColor(Color.Transparent)
      .barOverlap(true)
      .barFloatingStyle(this.barFloatingStyle())
      .animationDuration(220)
      // 预加载：三个页面首次渲染时就全部构建好，避免首次点「统计」现场构建 Canvas 图表造成卡顿
      .cachedMaxCount(3, TabsCacheMode.CACHE_BOTH_SIDE)
      // 手势切换：onSelected 在动画开始时回调，只同步高亮与标题；
      // 不回写 HdsTabs 索引，也不在动画中途刷新数据，避免打断跟手动画。
      .onSelected((idx: number) => {
        if (this.currentTab !== idx) {
          this.currentTab = idx;
        }
      })
      .onChange((idx: number) => {
        // 动画结束：状态对齐；回到日历时补一次读库，保证其他 Tab 清空/导入后日历立刻对齐
        if (this.currentTab !== idx) {
          this.currentTab = idx;
        }
        if (idx === 0) {
          this.refresh();
        }
      })
      // 选中胶囊与图标覆盖层：与玻璃栏槽位锁定同宽同高，支持点击与左右拖动
      Row() {
        BottomTabBar({
          currentTab: this.currentTab,
          onSelect: (idx: number): boolean => {
            return this.selectTab(idx);
          }
        })
      }
      .width(BAR_WIDTH)
      .height(BAR_HEIGHT)
      .margin({ bottom: this.barBottomMargin() })
      .visibility(this.tabBarOverlayHidden ? Visibility.None : Visibility.Visible)
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.color_bg'))
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
    }
    .titleBar(this.titleBarOptions())
    .titleMode(HdsNavigationTitleMode.MINI)
    .hideBackButton(true)
    .mode(NavigationMode.Stack)
    .navDestination(this.PageMap)
    // 全屏铺到状态栏/导航条下方，由 HDS 标题栏与页面顶部留白负责安全区
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
    // 标题栏滚动渐变模糊绑定三个 Tab 的滚动容器
    .bindToScrollable([this.homeScroller, this.statsScroller, this.settingsScroller])
    // 注意：这里不启用 dynamicHideTitleBar。首页为多 Tab 共用同一标题栏，
    // 子页滚动隐藏后切 Tab 会残留隐藏状态；标题栏常显 + 渐变模糊更稳定。
  }

  /** 只有往回看时才允许继续往后翻月（当前月不能再往后） */
  private canGoNextMonth(): boolean {
    const now = new Date();
    return !(this.viewYear === now.getFullYear() && this.viewMonth === now.getMonth());
  }
}
