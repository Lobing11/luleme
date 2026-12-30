/**
 * 鹿了么 - 统计时间范围与区间统计（纯函数，可单元测试）
 *
 * 所有区间边界均为本地时区「当日零点」且首尾包含：
 *   start = 开始日 00:00:00.000（含）
 *   end   = 结束日 00:00:00.000（含），实际过滤上界为结束日次日零点（不含）
 * 函数本身不做 IO、不读取系统时间，`now` 一律由调用方传入。
 */
import { Record, MOODS } from '../model/RecordModel';
import { startOfDay } from './StatsCalculator';

const DAY_MS: number = 24 * 60 * 60 * 1000;

export const RANGE_PRESET_7D: string = '7d';
export const RANGE_PRESET_30D: string = '30d';
export const RANGE_PRESET_MONTH: string = 'month';
export const RANGE_PRESET_3M: string = '3m';
export const RANGE_PRESET_6M: string = '6m';
export const RANGE_PRESET_YEAR: string = 'year';
export const RANGE_PRESET_ALL: string = 'all';
export const RANGE_PRESET_CUSTOM: string = 'custom';

export interface RangePresetOption {
  key: string;
  label: string;
}

export const RANGE_PRESET_OPTIONS: RangePresetOption[] = [
  { key: RANGE_PRESET_7D, label: '近7天' },
  { key: RANGE_PRESET_30D, label: '近30天' },
  { key: RANGE_PRESET_MONTH, label: '本月' },
  { key: RANGE_PRESET_3M, label: '近3个月' },
  { key: RANGE_PRESET_6M, label: '近6个月' },
  { key: RANGE_PRESET_YEAR, label: '今年' },
  { key: RANGE_PRESET_ALL, label: '全部' },
  { key: RANGE_PRESET_CUSTOM, label: '自定义' }
];

export interface StatsRange {
  /** 开始日零点（包含） */
  start: number;
  /** 结束日零点（包含） */
  end: number;
}

export interface RangeStats {
  /** 区间内记录条数 */
  count: number;
  /** 区间内有记录的自然日数 */
  activeDays: number;
  /** 区间自然日数（含首尾） */
  dayCount: number;
  /** 日均次数（保留 2 位小数，避免长区间被舍入成 0；界面展示一位或 <0.1） */
  dailyAvg: number;
  /** 区间内最长连续有记录天数 */
  longestStreak: number;
  /** 相邻有记录日最大间隔（天） */
  maxGap: number;
  /** 相邻有记录日平均间隔（天，保留 1 位小数） */
  avgGap: number;
  /** 间隔数量（有记录日数 - 1） */
  intervalCount: number;
}

export interface TrendBucket {
  label: string;
  count: number;
}

export interface RangeTrend {
  /** 粒度文案：按日 / 按周 / 按月 / 按年 */
  unitLabel: string;
  buckets: TrendBucket[];
}

export interface DistributionItem {
  label: string;
  emoji: string;
  count: number;
  /** 占比百分比（0-100，四舍五入整数） */
  percent: number;
}

export interface RangeComparison {
  currentCount: number;
  previousCount: number;
  delta: number;
  /** 相对上期变化百分比；上期为 0 时为 null */
  percent: number | null;
  currentDailyAvg: number;
  previousDailyAvg: number;
}

export function emptyRangeStats(): RangeStats {
  return {
    count: 0,
    activeDays: 0,
    dayCount: 0,
    dailyAvg: 0,
    longestStreak: 0,
    maxGap: 0,
    avgGap: 0,
    intervalCount: 0
  };
}

/** 在某个「当日零点」上加减自然日，返回新的当日零点 */
export function dayOffset(dayMs: number, deltaDays: number): number {
  const d = new Date(startOfDay(dayMs));
  d.setDate(d.getDate() + deltaDays);
  d.setHours(0, 0, 0, 0);
  return d.getTime();
}

/** 含首尾的区间自然日数；结束早于开始返回 0 */
export function countRangeDays(startDayMs: number, endDayMs: number): number {
  const s = startOfDay(startDayMs);
  const e = startOfDay(endDayMs);
  if (e < s) {
    return 0;
  }
  return Math.round((e - s) / DAY_MS) + 1;
}

/** 归整用户选择的日期区间：结束不晚于今天，开始晚于结束时自动交换 */
export function normalizeStatsRange(startMs: number, endMs: number, now: number): StatsRange {
  const today = startOfDay(now);
  let s = startOfDay(startMs);
  let e = startOfDay(endMs);
  if (s > today) {
    s = today;
  }
  if (e > today) {
    e = today;
  }
  if (s > e) {
    const tmp = s;
    s = e;
    e = tmp;
  }
  return { start: s, end: e };
}

/** 校验持久化的预设值，未知值回退为「全部」 */
export function sanitizeRangePreset(preset: string): string {
  for (let i = 0; i < RANGE_PRESET_OPTIONS.length; i++) {
    if (RANGE_PRESET_OPTIONS[i].key === preset) {
      return preset;
    }
  }
  return RANGE_PRESET_ALL;
}

function allRange(records: Record[], today: number): StatsRange {
  if (records.length === 0) {
    return { start: today, end: today };
  }
  let min = records[0].timestamp;
  for (let i = 1; i < records.length; i++) {
    if (records[i].timestamp < min) {
      min = records[i].timestamp;
    }
  }
  return { start: startOfDay(min), end: today };
}

/** 将预设或自定义日期解析为实际统计区间（结束日统一截止到今天） */
export function resolveRange(preset: string, customStart: number, customEnd: number,
  records: Record[], now: number): StatsRange {
  const today = startOfDay(now);
  const cur = new Date(now);
  const year = cur.getFullYear();
  const month = cur.getMonth();
  if (preset === RANGE_PRESET_7D) {
    return { start: dayOffset(today, -6), end: today };
  }
  if (preset === RANGE_PRESET_30D) {
    return { start: dayOffset(today, -29), end: today };
  }
  if (preset === RANGE_PRESET_MONTH) {
    return { start: new Date(year, month, 1).getTime(), end: today };
  }
  if (preset === RANGE_PRESET_3M) {
    return { start: new Date(year, month - 2, 1).getTime(), end: today };
  }
  if (preset === RANGE_PRESET_6M) {
    return { start: new Date(year, month - 5, 1).getTime(), end: today };
  }
  if (preset === RANGE_PRESET_YEAR) {
    return { start: new Date(year, 0, 1).getTime(), end: today };
  }
  if (preset === RANGE_PRESET_CUSTOM) {
    if (customStart <= 0 && customEnd <= 0) {
      return allRange(records, today);
    }
    const s = customStart > 0 ? customStart : customEnd;
    const e = customEnd > 0 ? customEnd : customStart;
    return normalizeStatsRange(s, e, now);
  }
  return allRange(records, today);
}

/** 筛选区间内的记录（含首尾两天） */
export function filterRecordsInRange(records: Record[], range: StatsRange): Record[] {
  const endExclusive = dayOffset(range.end, 1);
  const list: Record[] = [];
  for (let i = 0; i < records.length; i++) {
    const ts = records[i].timestamp;
    if (ts >= range.start && ts < endExclusive) {
      list.push(records[i]);
    }
  }
  return list;
}

function round1(value: number): number {
  return Math.round(value * 10) / 10;
}

function countInWindow(records: Record[], start: number, endExclusive: number): number {
  let count = 0;
  for (let i = 0; i < records.length; i++) {
    const ts = records[i].timestamp;
    if (ts >= start && ts < endExclusive) {
      count++;
    }
  }
  return count;
}

/** 计算区间指标：次数 / 活跃天数 / 日均 / 最长连续 / 间隔 */
export function computeRangeStats(records: Record[], range: StatsRange): RangeStats {
  const endExclusive = dayOffset(range.end, 1);
  let count = 0;
  const daySet = new Set<number>();
  for (let i = 0; i < records.length; i++) {
    const ts = records[i].timestamp;
    if (ts >= range.start && ts < endExclusive) {
      count++;
      daySet.add(startOfDay(ts));
    }
  }
  const days: number[] = [];
  daySet.forEach((v: number) => {
    days.push(v);
  });
  days.sort((a: number, b: number) => a - b);

  let longestStreak = 0;
  let streak = 0;
  let maxGap = 0;
  let sumGap = 0;
  let intervalCount = 0;
  for (let i = 0; i < days.length; i++) {
    if (i === 0) {
      streak = 1;
    } else {
      const diff = Math.round((days[i] - days[i - 1]) / DAY_MS);
      if (diff === 1) {
        streak++;
      } else {
        streak = 1;
      }
      if (diff > 0) {
        intervalCount++;
        sumGap += diff;
        if (diff > maxGap) {
          maxGap = diff;
        }
      }
    }
    if (streak > longestStreak) {
      longestStreak = streak;
    }
  }
  const dayCount = countRangeDays(range.start, range.end);
  return {
    count: count,
    activeDays: days.length,
    dayCount: dayCount,
    dailyAvg: dayCount > 0 ? Math.round((count / dayCount) * 100) / 100 : 0,
    longestStreak: longestStreak,
    maxGap: maxGap,
    avgGap: intervalCount > 0 ? round1(sumGap / intervalCount) : 0,
    intervalCount: intervalCount
  };
}

/** 与当前区间紧邻、等长的上一周期 */
export function previousRangeOf(range: StatsRange): StatsRange {
  const days = countRangeDays(range.start, range.end);
  const span = days > 0 ? days : 1;
  const prevEnd = dayOffset(range.start, -1);
  const prevStart = dayOffset(prevEnd, -(span - 1));
  return { start: prevStart, end: prevEnd };
}

/** 计算当前区间与上一周期的变化 */
export function compareRangeStats(current: RangeStats, previous: RangeStats): RangeComparison {
  const delta = current.count - previous.count;
  const percent = previous.count > 0 ? round1((delta / previous.count) * 100) : null;
  return {
    currentCount: current.count,
    previousCount: previous.count,
    delta: delta,
    percent: percent,
    currentDailyAvg: current.dailyAvg,
    previousDailyAvg: previous.dailyAvg
  };
}

function buildDayTrend(records: Record[], range: StatsRange): RangeTrend {
  const buckets: TrendBucket[] = [];
  let d = range.start;
  while (d <= range.end) {
    const next = dayOffset(d, 1);
    const dt = new Date(d);
    buckets.push({
      label: `${dt.getMonth() + 1}/${dt.getDate()}`,
      count: countInWindow(records, d, next)
    });
    d = next;
  }
  return { unitLabel: '按日', buckets: buckets };
}

function buildWeekTrend(records: Record[], range: StatsRange): RangeTrend {
  const buckets: TrendBucket[] = [];
  let chunkStart = range.start;
  while (chunkStart <= range.end) {
    let chunkEnd = dayOffset(chunkStart, 6);
    if (chunkEnd > range.end) {
      chunkEnd = range.end;
    }
    const endExclusive = dayOffset(chunkEnd, 1);
    const dt = new Date(chunkStart);
    buckets.push({
      label: `${dt.getMonth() + 1}/${dt.getDate()}`,
      count: countInWindow(records, chunkStart, endExclusive)
    });
    chunkStart = endExclusive;
  }
  return { unitLabel: '按周', buckets: buckets };
}

function buildMonthTrend(records: Record[], range: StatsRange): RangeTrend {
  const buckets: TrendBucket[] = [];
  const s = new Date(range.start);
  const e = new Date(range.end);
  const crossYear = s.getFullYear() !== e.getFullYear();
  const endExclusive = dayOffset(range.end, 1);
  let year = s.getFullYear();
  let month = s.getMonth();
  while (year < e.getFullYear() || (year === e.getFullYear() && month <= e.getMonth())) {
    const monthStartMs = new Date(year, month, 1).getTime();
    const monthEndMs = new Date(year, month + 1, 1).getTime();
    const bucketStart = monthStartMs < range.start ? range.start : monthStartMs;
    const bucketEnd = monthEndMs > endExclusive ? endExclusive : monthEndMs;
    const label = crossYear ? `${String(year).slice(2)}/${month + 1}` : `${month + 1}月`;
    buckets.push({ label: label, count: countInWindow(records, bucketStart, bucketEnd) });
    month++;
    if (month > 11) {
      month = 0;
      year++;
    }
  }
  return { unitLabel: '按月', buckets: buckets };
}

function buildYearTrend(records: Record[], range: StatsRange): RangeTrend {
  const buckets: TrendBucket[] = [];
  const s = new Date(range.start);
  const e = new Date(range.end);
  const endExclusive = dayOffset(range.end, 1);
  for (let year = s.getFullYear(); year <= e.getFullYear(); year++) {
    const yearStartMs = new Date(year, 0, 1).getTime();
    const yearEndMs = new Date(year + 1, 0, 1).getTime();
    const bucketStart = yearStartMs < range.start ? range.start : yearStartMs;
    const bucketEnd = yearEndMs > endExclusive ? endExclusive : yearEndMs;
    buckets.push({ label: `${year}年`, count: countInWindow(records, bucketStart, bucketEnd) });
  }
  return { unitLabel: '按年', buckets: buckets };
}

/** 区间趋势分桶：≤14 天按日、≤56 天按周、≤730 天按月、更长按年 */
export function rangeTrend(records: Record[], range: StatsRange): RangeTrend {
  const days = countRangeDays(range.start, range.end);
  if (days <= 14) {
    return buildDayTrend(records, range);
  }
  if (days <= 56) {
    return buildWeekTrend(records, range);
  }
  if (days <= 730) {
    return buildMonthTrend(records, range);
  }
  return buildYearTrend(records, range);
}

function toPercent(count: number, total: number): number {
  return total > 0 ? Math.round((count * 100) / total) : 0;
}

/** 星期分布：周一至周日（按记录条数） */
export function weekdayDistribution(records: Record[], range: StatsRange): DistributionItem[] {
  const labels: string[] = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  const counts: number[] = [0, 0, 0, 0, 0, 0, 0];
  const endExclusive = dayOffset(range.end, 1);
  let total = 0;
  for (let i = 0; i < records.length; i++) {
    const ts = records[i].timestamp;
    if (ts >= range.start && ts < endExclusive) {
      const weekday = new Date(ts).getDay();
      const idx = (weekday + 6) % 7;
      counts[idx]++;
      total++;
    }
  }
  const result: DistributionItem[] = [];
  for (let i = 0; i < labels.length; i++) {
    result.push({ label: labels[i], emoji: '', count: counts[i], percent: toPercent(counts[i], total) });
  }
  return result;
}

/** 时段分布：凌晨 0-5 / 上午 6-11 / 下午 12-17 / 晚上 18-23 */
export function timeSlotDistribution(records: Record[], range: StatsRange): DistributionItem[] {
  const labels: string[] = ['凌晨', '上午', '下午', '晚上'];
  const counts: number[] = [0, 0, 0, 0];
  const endExclusive = dayOffset(range.end, 1);
  let total = 0;
  for (let i = 0; i < records.length; i++) {
    const ts = records[i].timestamp;
    if (ts >= range.start && ts < endExclusive) {
      const hour = new Date(ts).getHours();
      let idx = 3;
      if (hour < 6) {
        idx = 0;
      } else if (hour < 12) {
        idx = 1;
      } else if (hour < 18) {
        idx = 2;
      }
      counts[idx]++;
      total++;
    }
  }
  const result: DistributionItem[] = [];
  for (let i = 0; i < labels.length; i++) {
    result.push({ label: labels[i], emoji: '', count: counts[i], percent: toPercent(counts[i], total) });
  }
  return result;
}

/** 心情分布：沿用 5 档 MOODS 顺序 */
export function moodDistribution(records: Record[], range: StatsRange): DistributionItem[] {
  const counts: number[] = [0, 0, 0, 0, 0];
  const endExclusive = dayOffset(range.end, 1);
  let total = 0;
  for (let i = 0; i < records.length; i++) {
    const ts = records[i].timestamp;
    if (ts >= range.start && ts < endExclusive) {
      let mood = records[i].mood;
      if (mood < 0 || mood > 4) {
        continue;
      }
      counts[mood]++;
      total++;
    }
  }
  const result: DistributionItem[] = [];
  for (let i = 0; i < MOODS.length; i++) {
    const value = MOODS[i].value;
    result.push({
      label: MOODS[i].label,
      emoji: MOODS[i].emoji,
      count: counts[value],
      percent: toPercent(counts[value], total)
    });
  }
  return result;
}
