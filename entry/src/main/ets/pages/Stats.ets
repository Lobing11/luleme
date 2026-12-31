import { timeReport } from '../logic/TimeReport';
import { Record } from '../model/RecordModel';
import { RecordRepository } from '../data/RecordRepository';
import { SettingsStore } from '../data/SettingsStore';
import { TrendChart } from '../components/TrendChart';
import { EmptyState } from '../components/EmptyState';
import { StatTile } from '../components/StatTile';
import { currentStreak, daysSinceLast, totalCount, startOfDay } from '../logic/StatsCalculator';
import {
  RANGE_PRESET_ALL,
  RANGE_PRESET_CUSTOM,
  RANGE_PRESET_OPTIONS,
  RangePresetOption,
  StatsRange,
  RangeComparison,
  RangeTrend,
  TrendBucket,
  DistributionItem,
  sanitizeRangePreset,
  resolveRange,
  countRangeDays,
  filterRecordsInRange,
  computeRangeStats,
  previousRangeOf,
  compareRangeStats,
  rangeTrend,
  weekdayDistribution,
  timeSlotDistribution,
  moodDistribution
} from '../logic/StatsRange';
import { MaterialUtil } from '../common/MaterialUtil';
import {
  CARD_PADDING,
  CARD_RADIUS,
  PAGE_PADDING,
  pageBottomPadding,
  TITLE_BAR_HEIGHT
} from '../common/DesignTokens';

function pad2(n: number): string {
  return n < 10 ? `0${n}` : `${n}`;
}

function formatDate(ms: number): string {
  const d = new Date(ms);
  return `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())}`;
}

function formatShortDate(ms: number): string {
  const d = new Date(ms);
  return `${d.getMonth() + 1}/${d.getDate()}`;
}

function formatDecimal(v: number): string {
  return Number.isInteger(v) ? v.toString() : v.toFixed(1);
}

/** 日均次数：非零但不足 0.1 时显示 <0.1，避免长区间显示成 0 */
function formatDailyAvg(v: number): string {
  if (v <= 0) {
    return '0';
  }
  if (v < 0.1) {
    return '<0.1';
  }
  return formatDecimal(v);
}

@Component
export struct StatsPage {
  openYear: () => void = () => {};
  @Prop @Watch('onTick') refreshTick: number = 0;
  /** 由首页传入的滚动容器：标题栏渐变模糊/滚动隐藏共用 */
  scroller: Scroller = new Scroller();
  /** 滚动帧回调：驱动底栏随滚动显隐 */
  onScrollFrame: (yOffset: number) => void = () => {
  };
  /** 底部导航条高度（vp） */
  @StorageLink('luleme_navi_indicator_height') naviIndicatorHeight: number = 0;
  /** 状态栏高度（vp） */
  @StorageLink('luleme_status_bar_height') statusBarHeight: number = 0;

  // ---- 当前统计区间 ----
  @State rangePreset: string = RANGE_PRESET_ALL;
  @State customStartMs: number = 0;
  @State customEndMs: number = 0;
  @State rangeStart: number = 0;
  @State rangeEnd: number = 0;
  /** 区间统计指标 */
  @State rangeCount: number = 0;
  @State activeDays: number = 0;
  @State rangeDayCount: number = 0;
  @State dailyAvg: number = 0;
  @State longestStreak: number = 0;
  @State maxGap: number = 0;
  @State avgGap: number = 0;
  @State intervalCount: number = 0;
  /** 趋势 / 环比 / 分布 */
  @State trend: TrendBucket[] = [];
  @State trendUnitLabel: string = '';
  @State compareMain: string = '';
  @State compareSub: string = '';
  @State weekdayDist: DistributionItem[] = [];
  @State timeSlotDist: DistributionItem[] = [];
  @State moodDist: DistributionItem[] = [];
  @State weekdayMax: number = 0;
  @State weekdayBest: string = '';
  @State timeSlotBest: string = '';
  @State moodBest: string = '';
  /** 全局概览（不受区间影响） */
  @State grandTotal: number = 0;
  @State streak: number = 0;
  @State sinceLast: number = -1;

  // ---- 自定义区间弹层草稿 ----
  @State showRangeSheet: boolean = false;
  @State draftPreset: string = RANGE_PRESET_ALL;
  @State draftStartMs: number = 0;
  @State draftEndMs: number = 0;
  @State moments: string[] = [];
  private allRecords: Record[] = [];

  aboutToAppear(): void {
    this.initAndLoad();
  }

  onTick(): void {
    this.load();
  }

  private async initAndLoad(): Promise<void> {
    try {
      const store = SettingsStore.getInstance();
      this.rangePreset = sanitizeRangePreset(await store.getStatsRangePreset());
      this.customStartMs = await store.getStatsRangeStart();
      this.customEndMs = await store.getStatsRangeEnd();
    } catch (err) {
      this.rangePreset = RANGE_PRESET_ALL;
      this.customStartMs = 0;
      this.customEndMs = 0;
    }
    await this.load();
  }

  private async load(): Promise<void> {
    const now = Date.now();
    const all = await RecordRepository.getInstance().getAll();
    this.allRecords = all;
    this.grandTotal = totalCount(all);
    this.streak = currentStreak(all, now);
    const since = daysSinceLast(all, now);
    this.sinceLast = since === null ? -1 : since;

    const range: StatsRange = resolveRange(this.rangePreset, this.customStartMs, this.customEndMs, all, now);
    this.rangeStart = range.start;
    this.rangeEnd = range.end;
    const stats = computeRangeStats(all, range);
    this.moments = timeReport(filterRecordsInRange(all,range));
    this.rangeCount = stats.count;
    this.activeDays = stats.activeDays;
    this.rangeDayCount = stats.dayCount;
    this.dailyAvg = stats.dailyAvg;
    this.longestStreak = stats.longestStreak;
    this.maxGap = stats.maxGap;
    this.avgGap = stats.avgGap;
    this.intervalCount = stats.intervalCount;

    const trendData: RangeTrend = rangeTrend(all, range);
    this.trend = trendData.buckets;
    this.trendUnitLabel = trendData.unitLabel;

    const prevRange = previousRangeOf(range);
    const prevStats = computeRangeStats(all, prevRange);
    const cmp: RangeComparison = compareRangeStats(stats, prevStats);
    this.updateCompareText(cmp, prevRange);

    const weekDist = weekdayDistribution(all, range);
    this.weekdayDist = weekDist;
    this.weekdayMax = this.maxDistributionCount(weekDist);
    this.weekdayBest = this.bestDistributionLabel(weekDist, false);
    const slotDist = timeSlotDistribution(all, range);
    this.timeSlotDist = slotDist;
    this.timeSlotBest = this.bestDistributionLabel(slotDist, false);
    const moodDist = moodDistribution(all, range);
    this.moodDist = moodDist;
    this.moodBest = this.bestDistributionLabel(moodDist, true);
  }

  private updateCompareText(cmp: RangeComparison, prevRange: StatsRange): void {
    const prevRangeLabel = `${formatShortDate(prevRange.start)}~${formatShortDate(prevRange.end)}`;
    if (this.rangePreset === RANGE_PRESET_ALL) {
      this.compareMain = '';
      this.compareSub = '';
      return;
    }
    if (cmp.previousCount === 0) {
      this.compareMain = cmp.currentCount > 0 ? `+${cmp.currentCount} 次` : '0 次';
      this.compareSub = `上一周期（${prevRangeLabel}）无记录 · 本期日均 ${formatDailyAvg(cmp.currentDailyAvg)} 次`;
      return;
    }
    const sign = cmp.delta > 0 ? '+' : '';
    const pct = cmp.percent === null ? '' : `（${cmp.delta > 0 ? '+' : ''}${formatDecimal(cmp.percent)}%）`;
    this.compareMain = `${sign}${cmp.delta} 次${pct}`;
    this.compareSub = `上一周期 ${prevRangeLabel}：${cmp.previousCount} 次 · 日均 ${formatDailyAvg(cmp.previousDailyAvg)}`;
  }

  private maxDistributionCount(items: DistributionItem[]): number {
    let max = 0;
    for (let i = 0; i < items.length; i++) {
      if (items[i].count > max) {
        max = items[i].count;
      }
    }
    return max;
  }

  private bestDistributionLabel(items: DistributionItem[], withEmoji: boolean): string {
    let bestIndex = -1;
    let bestCount = 0;
    for (let i = 0; i < items.length; i++) {
      if (items[i].count > bestCount) {
        bestCount = items[i].count;
        bestIndex = i;
      }
    }
    if (bestIndex < 0) {
      return '';
    }
    const item = items[bestIndex];
    if (withEmoji && item.emoji.length > 0) {
      return `${item.emoji} ${item.label}`;
    }
    return item.label;
  }

  // ---------------- 区间选择 ----------------

  private async selectPreset(key: string): Promise<void> {
    if (key === RANGE_PRESET_CUSTOM) {
      this.openRangeSheet();
      return;
    }
    if (this.rangePreset === key) {
      return;
    }
    this.rangePreset = key;
    await this.persistRange();
    await this.load();
  }

  private async persistRange(): Promise<void> {
    try {
      await SettingsStore.getInstance().setStatsRange(this.rangePreset, this.customStartMs, this.customEndMs);
    } catch (err) {
      // 持久化失败不影响当前页面展示
    }
  }

  private openRangeSheet(): void {
    const now = Date.now();
    const r = resolveRange(this.rangePreset, this.customStartMs, this.customEndMs, this.allRecords, now);
    this.draftPreset = this.rangePreset;
    this.draftStartMs = r.start;
    this.draftEndMs = r.end;
    this.showRangeSheet = true;
  }

  private onDraftPreset(key: string): void {
    this.draftPreset = key;
    const r = resolveRange(key, this.draftStartMs, this.draftEndMs, this.allRecords, Date.now());
    this.draftStartMs = r.start;
    this.draftEndMs = r.end;
  }

  private resetDraft(): void {
    this.draftPreset = RANGE_PRESET_ALL;
    const r = resolveRange(RANGE_PRESET_ALL, 0, 0, this.allRecords, Date.now());
    this.draftStartMs = r.start;
    this.draftEndMs = r.end;
  }

  private async applyDraftRange(): Promise<void> {
    const now = Date.now();
    const r: StatsRange = resolveRange(this.draftPreset, this.draftStartMs, this.draftEndMs, this.allRecords, now);
    this.customStartMs = r.start;
    this.customEndMs = r.end;
    this.rangePreset = this.draftPreset;
    this.showRangeSheet = false;
    await this.persistRange();
    await this.load();
  }

  private pickDraftStart(): void {
    const today = new Date();
    this.getUIContext().showDatePickerDialog({
      start: new Date(2015, 0, 1),
      end: today,
      selected: new Date(this.draftStartMs),
      onDateAccept: (value: Date) => {
        this.draftStartMs = startOfDay(value.getTime());
        if (this.draftStartMs > this.draftEndMs) {
          this.draftEndMs = this.draftStartMs;
        }
        this.draftPreset = RANGE_PRESET_CUSTOM;
      }
    });
  }

  private pickDraftEnd(): void {
    const today = new Date();
    this.getUIContext().showDatePickerDialog({
      start: new Date(2015, 0, 1),
      end: today,
      selected: new Date(this.draftEndMs),
      onDateAccept: (value: Date) => {
        this.draftEndMs = startOfDay(value.getTime());
        if (this.draftEndMs < this.draftStartMs) {
          this.draftStartMs = this.draftEndMs;
        }
        this.draftPreset = RANGE_PRESET_CUSTOM;
      }
    });
  }

  private draftDayCount(): number {
    return countRangeDays(this.draftStartMs, this.draftEndMs);
  }

  private rangeSheetOptions(): SheetOptions {
    const options: SheetOptions = {
      height: 460,
      showClose: true,
      dragBar: true,
      backgroundColor: $r('app.color.color_card')
    };
    return MaterialUtil.getMaterialOptions<SheetOptions>(options) as SheetOptions;
  }

  private rangeSummary(): string {
    if (this.rangePreset === RANGE_PRESET_ALL) {
      if (this.grandTotal === 0) {
        return '全部记录 · 暂无数据';
      }
      return `全部记录 · 共 ${this.rangeDayCount} 天`;
    }
    return `${formatDate(this.rangeStart)} ~ ${formatDate(this.rangeEnd)} · ${this.rangeDayCount} 天`;
  }

  private gapText(value: number): string {
    return this.intervalCount > 0 ? formatDecimal(value) : '—';
  }

  private gapUnit(): string {
    return this.intervalCount > 0 ? '天' : '';
  }

  private sinceLastText(): string {
    if (this.sinceLast < 0) {
      return '—';
    }
    return `${this.sinceLast} 天`;
  }

  private trendTitle(): string {
    return this.trendUnitLabel.length > 0 ? `区间趋势 · ${this.trendUnitLabel}` : '区间趋势';
  }

  private weekdayBarHeight(count: number): number {
    if (count <= 0 || this.weekdayMax <= 0) {
      return 4;
    }
    return 8 + Math.round((count / this.weekdayMax) * 56);
  }

  private barTrackWidth(percent: number, count: number): string {
    if (count <= 0) {
      return '0%';
    }
    return `${Math.max(4, percent)}%`;
  }

  // ---------------- UI ----------------

  @Builder
  rangeCard() {
    Column({ space: 10 }) {
      Row() {
        Text('统计范围')
          .fontSize(12)
          .fontColor($r('app.color.color_text_secondary'))
        Blank()
        Text('自定义 ›')
          .fontSize(13)
          .fontColor($r('app.color.color_primary'))
          .onClick(() => {
            this.openRangeSheet();
          })
          .accessibilityText('自定义统计范围')
      }
      .width('100%')

      Text(this.rangeSummary())
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.color_text_primary'))
        .width('100%')

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(RANGE_PRESET_OPTIONS, (opt: RangePresetOption) => {
          Row() {
            Text(opt.label)
              .fontSize(13)
              .fontColor(this.rangePreset === opt.key ?
                $r('app.color.color_white') : $r('app.color.color_text_secondary'))
          }
          .height(32)
          .padding({ left: 12, right: 12 })
          .borderRadius(16)
          .margin({ right: 8, bottom: 4 })
          .backgroundColor(this.rangePreset === opt.key ?
            $r('app.color.color_primary') : $r('app.color.color_bg'))
          .onClick(() => {
            this.selectPreset(opt.key);
          })
          .accessibilityText(opt.label)
        }, (opt: RangePresetOption) => opt.key)
      }
      .width('100%')
    }
    .width('100%')
    .padding(CARD_PADDING)
    .borderRadius(CARD_RADIUS)
    .backgroundColor($r('app.color.color_card'))
  }

  @Builder
  globalSummary() {
    Text(`全部 ${this.grandTotal} 次 · 当前连续 ${this.streak} 天 · 距上次 ${this.sinceLastText()}`)
      .fontSize(12)
      .fontColor($r('app.color.color_text_secondary'))
      .width('100%')
      .padding({ left: 4, right: 4 })
  }

  @Builder
  compareCard() {
    Column({ space: 6 }) {
      Row() {
        Text('较上一周期')
          .fontSize(12)
          .fontColor($r('app.color.color_text_secondary'))
        Blank()
        Text(this.compareMain)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.color_primary'))
      }
      .width('100%')

      Text(this.compareSub)
        .fontSize(12)
        .fontColor($r('app.color.color_text_secondary'))
        .width('100%')
        .lineHeight(18)
    }
    .width('100%')
    .padding(CARD_PADDING)
    .borderRadius(CARD_RADIUS)
    .backgroundColor($r('app.color.color_card'))
  }

  @Builder
  trendCard() {
    Column({ space: 10 }) {
      Row() {
        Text(this.trendTitle())
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.color_text_primary'))
        Blank()
        if (this.rangeCount > 0) {
          Text(`共 ${this.rangeCount} 次`)
            .fontSize(12)
            .fontColor($r('app.color.color_text_secondary'))
        }
      }
      .width('100%')

      if (this.rangeCount === 0) {
        EmptyState({ title: '该时间段内暂无记录', desc: '换个时间范围，或先去记一笔吧' })
      } else {
        TrendChart({ data: this.trend })
      }
    }
    .width('100%')
    .padding(CARD_PADDING)
    .borderRadius(CARD_RADIUS)
    .backgroundColor($r('app.color.color_card'))
  }

  @Builder
  weekdayCard() {
    Column({ space: 10 }) {
      Row() {
        Text('星期分布')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.color_text_primary'))
        Blank()
        if (this.weekdayBest.length > 0) {
          Text(`最活跃：${this.weekdayBest}`)
            .fontSize(12)
            .fontColor($r('app.color.color_text_secondary'))
        }
      }
      .width('100%')

      Row() {
        ForEach(this.weekdayDist, (item: DistributionItem) => {
          Column({ space: 4 }) {
            Text(item.count > 0 ? item.count.toString() : '')
              .fontSize(11)
              .fontColor($r('app.color.color_primary'))
              .height(14)
            Column() {
              Row()
                .width(16)
                .height(this.weekdayBarHeight(item.count))
                .borderRadius(8)
                .backgroundColor(item.count > 0 ?
                  $r('app.color.color_primary') : $r('app.color.color_border'))
            }
            .height(64)
            .justifyContent(FlexAlign.End)

            Text(item.label)
              .fontSize(11)
              .fontColor($r('app.color.color_text_secondary'))
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
        }, (item: DistributionItem) => item.label)
      }
      .width('100%')
    }
    .width('100%')
    .padding(CARD_PADDING)
    .borderRadius(CARD_RADIUS)
    .backgroundColor($r('app.color.color_card'))
  }

  @Builder
  timeSlotCard() {
    Column({ space: 10 }) {
      Row() {
        Text('时段分布')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.color_text_primary'))
        Blank()
        if (this.timeSlotBest.length > 0) {
          Text(`最多：${this.timeSlotBest}`)
            .fontSize(12)
            .fontColor($r('app.color.color_text_secondary'))
        }
      }
      .width('100%')

      ForEach(this.timeSlotDist, (item: DistributionItem) => {
        Row({ space: 8 }) {
          Text(item.label)
            .fontSize(13)
            .fontColor($r('app.color.color_text_primary'))
            .width(40)
          Stack({ alignContent: Alignment.Start }) {
            Row()
              .width('100%')
              .height(8)
              .borderRadius(4)
              .backgroundColor($r('app.color.color_bg'))
            Row()
              .width(this.barTrackWidth(item.percent, item.count))
              .height(8)
              .borderRadius(4)
              .backgroundColor($r('app.color.color_primary'))
          }
          .layoutWeight(1)
          .height(8)

          Text(item.count > 0 ? `${item.count} 次 · ${item.percent}%` : '0 次')
            .fontSize(11)
            .fontColor($r('app.color.color_text_secondary'))
            .width(66)
            .textAlign(TextAlign.End)
        }
        .width('100%')
        .height(24)
      }, (item: DistributionItem) => item.label)
    }
    .width('100%')
    .padding(CARD_PADDING)
    .borderRadius(CARD_RADIUS)
    .backgroundColor($r('app.color.color_card'))
  }

  @Builder
  moodCard() {
    Column({ space: 10 }) {
      Row() {
        Text('心情分布')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.color_text_primary'))
        Blank()
        if (this.moodBest.length > 0) {
          Text(`最常：${this.moodBest}`)
            .fontSize(12)
            .fontColor($r('app.color.color_text_secondary'))
        }
      }
      .width('100%')

      ForEach(this.moodDist, (item: DistributionItem) => {
        Row({ space: 6 }) {
          Text(item.emoji)
            .fontSize(15)
            .width(22)
          Text(item.label)
            .fontSize(13)
            .fontColor($r('app.color.color_text_primary'))
            .width(38)
          Stack({ alignContent: Alignment.Start }) {
            Row()
              .width('100%')
              .height(8)
              .borderRadius(4)
              .backgroundColor($r('app.color.color_bg'))
            Row()
              .width(this.barTrackWidth(item.percent, item.count))
              .height(8)
              .borderRadius(4)
              .backgroundColor($r('app.color.color_primary'))
          }
          .layoutWeight(1)
          .height(8)

          Text(item.count > 0 ? `${item.count} 次 · ${item.percent}%` : '0 次')
            .fontSize(11)
            .fontColor($r('app.color.color_text_secondary'))
            .width(66)
            .textAlign(TextAlign.End)
        }
        .width('100%')
        .height(24)
      }, (item: DistributionItem) => item.label)
    }
    .width('100%')
    .padding(CARD_PADDING)
    .borderRadius(CARD_RADIUS)
    .backgroundColor($r('app.color.color_card'))
  }

  @Builder
  rangeSheet() {
    Column({ space: 14 }) {
      Text('自定义统计范围')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.color_text_primary'))
        .width('100%')

      Column({ space: 8 }) {
        Text('快捷范围')
          .fontSize(12)
          .fontColor($r('app.color.color_text_secondary'))
          .width('100%')
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(RANGE_PRESET_OPTIONS, (opt: RangePresetOption) => {
            if (opt.key !== RANGE_PRESET_CUSTOM) {
              Row() {
                Text(opt.label)
                  .fontSize(13)
                  .fontColor(this.draftPreset === opt.key ?
                    $r('app.color.color_white') : $r('app.color.color_text_secondary'))
              }
              .height(32)
              .padding({ left: 12, right: 12 })
              .borderRadius(16)
              .margin({ right: 8, bottom: 8 })
              .backgroundColor(this.draftPreset === opt.key ?
                $r('app.color.color_primary') : $r('app.color.color_bg'))
              .onClick(() => {
                this.onDraftPreset(opt.key);
              })
              .accessibilityText(opt.label)
            }
          }, (opt: RangePresetOption) => opt.key)
        }
        .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 0 }) {
        Row() {
          Text('开始日期')
            .fontSize(15)
            .fontColor($r('app.color.color_text_primary'))
          Blank()
          Text(formatDate(this.draftStartMs))
            .fontSize(15)
            .fontColor($r('app.color.color_primary'))
          Text('›')
            .fontSize(16)
            .fontColor($r('app.color.color_text_secondary'))
            .margin({ left: 4 })
        }
        .width('100%')
        .height(52)
        .padding({ left: 14, right: 14 })
        .onClick(() => {
          this.pickDraftStart();
        })
        .accessibilityText('开始日期')

        Divider()
          .color($r('app.color.color_border'))
          .margin({ left: 14, right: 14 })

        Row() {
          Text('结束日期')
            .fontSize(15)
            .fontColor($r('app.color.color_text_primary'))
          Blank()
          Text(formatDate(this.draftEndMs))
            .fontSize(15)
            .fontColor($r('app.color.color_primary'))
          Text('›')
            .fontSize(16)
            .fontColor($r('app.color.color_text_secondary'))
            .margin({ left: 4 })
        }
        .width('100%')
        .height(52)
        .padding({ left: 14, right: 14 })
        .onClick(() => {
          this.pickDraftEnd();
        })
        .accessibilityText('结束日期')
      }
      .width('100%')
      .borderRadius(12)
      .backgroundColor($r('app.color.color_bg'))

      Text(`已选 ${this.draftDayCount()} 天`)
        .fontSize(12)
        .fontColor($r('app.color.color_text_secondary'))
        .width('100%')

      Row({ space: 12 }) {
        Button('重置为全部')
          .layoutWeight(1)
          .height(44)
          .fontSize(15)
          .fontColor($r('app.color.color_primary'))
          .backgroundColor($r('app.color.color_primary_soft'))
          .borderRadius(22)
          .onClick(() => {
            this.resetDraft();
          })
        Button('应用')
          .layoutWeight(1)
          .height(44)
          .fontSize(15)
          .fontColor($r('app.color.color_white'))
          .backgroundColor($r('app.color.color_primary'))
          .borderRadius(22)
          .onClick(() => {
            this.applyDraftRange();
          })
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor(Color.Transparent)
  }

  build() {
    Column() {
      Scroll(this.scroller) {
        Column({ space: 12 }) {
          Stack({ alignContent: Alignment.Start }) {
            Image($r('app.media.starlake')).width('100%').height(96).objectFit(ImageFit.Cover)
            Column({ space: 6 }) {
              Text('鹿过的时光   ›').fontColor($r('app.color.color_banner_title')).fontSize(22).fontWeight(FontWeight.Bold)
              Text('年度报告   /   十一章林间日记').fontColor($r('app.color.color_banner_subtitle')).fontSize(13)
            }.alignItems(HorizontalAlign.Start).padding(20).backgroundColor($r('app.color.color_banner_overlay')).width('100%')
          }.width('100%').height(96).borderRadius(22).clip(true).onClick(() => { this.openYear(); })
          this.rangeCard()

          Row({ space: 10 }) {
            StatTile({ title: '区间次数', value: this.rangeCount.toString(), unit: '次' })
            StatTile({ title: '活跃天数', value: this.activeDays.toString(), unit: '天' })
            StatTile({ title: '日均次数', value: formatDailyAvg(this.dailyAvg), unit: '次/天' })
          }
          .width('100%')

          Row({ space: 10 }) {
            StatTile({ title: '最长连续', value: this.longestStreak.toString(), unit: '天' })
            StatTile({ title: '平均间隔', value: this.gapText(this.avgGap), unit: this.gapUnit() })
            StatTile({ title: '最长间隔', value: this.gapText(this.maxGap), unit: this.gapUnit() })
          }
          .width('100%')

          Column({space: 14}) {
            Stack({alignContent:Alignment.Start}) {
              Image($r('app.media.starlake')).width('100%').height(118).objectFit(ImageFit.Cover).borderRadius(18)
              Text('时间印记').fontSize(22).fontFamily('serif').fontColor($r('app.color.color_on_image_text')).padding(18)
            }.width('100%')
            ForEach(this.moments, (item: string) => {
              Text(item).fontSize(15).lineHeight(23).width('100%').fontColor($r('app.color.color_text_primary'))
            })
          }.width('100%').padding(CARD_PADDING).borderRadius(CARD_RADIUS).backgroundColor($r('app.color.color_card'))
          this.globalSummary()

          if (this.rangePreset !== RANGE_PRESET_ALL) {
            this.compareCard()
          }

          this.trendCard()

          if (this.rangeCount > 0) {
            this.weekdayCard()
            this.timeSlotCard()
            this.moodCard()
          }
        }
        .width('100%')
        .padding({
          left: PAGE_PADDING,
          right: PAGE_PADDING,
          top: PAGE_PADDING,
          bottom: pageBottomPadding(this.naviIndicatorHeight)
        })
      }
      .width('100%')
      .layoutWeight(1)
      // 内容不足一屏时默认居中会导致上下大片空白，强制顶部对齐
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .onScrollFrameBegin((offset: number, state: ScrollState) => {
        this.onScrollFrame(offset);
        return { offsetRemain: offset };
      })
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.statusBarHeight + TITLE_BAR_HEIGHT })
    .backgroundColor($r('app.color.color_bg'))
    .bindSheet($$this.showRangeSheet, this.rangeSheet(), this.rangeSheetOptions())
  }
}
