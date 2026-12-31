/**
 * 鹿了么 - 统计逻辑单元测试（hypium）
 *
 * 覆盖 StatsCalculator 与 CalendarUtil 的纯函数。
 */
import { describe, it, expect } from '@ohos/hypium';
import { Record, moodEmoji, moodLabel, parseRecord, siteOrigin } from '../main/ets/model/RecordModel';
import {
  currentStreak,
  daysSinceLast,
  intervalStats,
  monthCounts,
  countInMonth,
  countToday,
  recordsOnDay,
  countByDayOfMonth,
  recordDays,
  startOfDay
} from '../main/ets/logic/StatsCalculator';
import { buildMonthGrid, shiftMonth, weekdayHeaders } from '../main/ets/logic/CalendarUtil';
import { annualReport } from '../main/ets/logic/AnnualReport';
import { timeReport } from '../main/ets/logic/TimeReport';
import {
  RANGE_PRESET_7D,
  RANGE_PRESET_30D,
  RANGE_PRESET_MONTH,
  RANGE_PRESET_ALL,
  RANGE_PRESET_CUSTOM,
  StatsRange,
  resolveRange,
  normalizeStatsRange,
  countRangeDays,
  computeRangeStats,
  previousRangeOf,
  compareRangeStats,
  rangeTrend,
  weekdayDistribution,
  timeSlotDistribution,
  moodDistribution
} from '../main/ets/logic/StatsRange';

interface RawRecordLike {
  id?: number;
  timestamp?: number;
  mood?: number;
  note?: string;
  site?: string;
}

function rec(ts: number): Record {
  return { id: 0, timestamp: ts, mood: 2, note: '' };
}

function recMood(ts: number, mood: number): Record {
  return { id: 0, timestamp: ts, mood: mood, note: '' };
}

function rng(startMs: number, endMs: number): StatsRange {
  return { start: startOfDay(startMs), end: startOfDay(endMs) };
}

function at(y: number, m: number, d: number, h: number = 10): number {
  return new Date(y, m, d, h, 0, 0, 0).getTime();
}

export default function lulemeUnitTest() {
  describe('currentStreak', () => {
    it('today_and_yesterday_recorded', 0, () => {
      const now = at(2025, 5, 15);
      const records = [rec(at(2025, 5, 15, 9)), rec(at(2025, 5, 14, 22)), rec(at(2025, 5, 12, 8))];
      expect(currentStreak(records, now)).assertEqual(2);
    });
    it('today_missing_but_yesterday_and_before', 0, () => {
      const now = at(2025, 5, 15);
      const records = [rec(at(2025, 5, 14, 20)), rec(at(2025, 5, 13, 8))];
      expect(currentStreak(records, now)).assertEqual(2);
    });
    it('no_recent_records', 0, () => {
      const now = at(2025, 5, 15);
      const records = [rec(at(2025, 5, 10))];
      expect(currentStreak(records, now)).assertEqual(0);
    });
    it('empty_records', 0, () => {
      expect(currentStreak([], at(2025, 5, 15))).assertEqual(0);
    });
  });

  describe('daysSinceLast', () => {
    it('gap_two_days', 0, () => {
      const now = at(2025, 5, 15);
      const records = [rec(at(2025, 5, 13))];
      expect(daysSinceLast(records, now)).assertEqual(2);
    });
    it('recorded_today', 0, () => {
      const now = at(2025, 5, 15);
      const records = [rec(at(2025, 5, 15, 8))];
      expect(daysSinceLast(records, now)).assertEqual(0);
    });
    it('empty_records_returns_null', 0, () => {
      expect(daysSinceLast([], at(2025, 5, 15))).assertNull();
    });
  });

  describe('intervalStats', () => {
    it('gaps_of_4_and_5', 0, () => {
      const now = at(2025, 6, 15);
      const records = [rec(at(2025, 6, 1)), rec(at(2025, 6, 5)), rec(at(2025, 6, 10))];
      const s = intervalStats(records, now);
      expect(s.max).assertEqual(5);
      expect(s.avg).assertEqual(4.5);
      expect(s.count).assertEqual(2);
    });
    it('single_record_zero_gaps', 0, () => {
      const records = [rec(at(2025, 6, 1))];
      const s = intervalStats(records, at(2025, 6, 15));
      expect(s.max).assertEqual(0);
      expect(s.count).assertEqual(0);
    });
  });

  describe('monthCounts', () => {
    it('six_month_window', 0, () => {
      const now = at(2025, 5, 15); // 2025年6月
      const records = [
        rec(at(2025, 5, 2)),
        rec(at(2025, 5, 10)),
        rec(at(2025, 4, 1)),
        rec(at(2025, 1, 20)),
        rec(at(2025, 2, 3))
      ];
      const counts = monthCounts(records, now, 6);
      expect(counts.length).assertEqual(6);
      // 第一个月是 2025年1月，第二个月 2025年2月，最后一个月 2025年6月
      expect(counts[0].month).assertEqual(0);
      expect(counts[0].year).assertEqual(2025);
      expect(counts[1].count).assertEqual(1);
      expect(counts[5].year).assertEqual(2025);
      expect(counts[5].month).assertEqual(5);
      expect(counts[5].count).assertEqual(2);
      expect(counts[4].count).assertEqual(1);
    });
    it('cross_year_boundary', 0, () => {
      const now = at(2025, 0, 15); // 2025年1月
      const records = [rec(at(2024, 11, 5))];
      const counts = monthCounts(records, now, 3);
      expect(counts[0].year).assertEqual(2024);
      expect(counts[0].month).assertEqual(10);
      expect(counts[0].count).assertEqual(0);
      expect(counts[1].month).assertEqual(11);
      expect(counts[1].count).assertEqual(1);
    });
  });

  describe('countInMonth', () => {
    it('counts_only_within_month', 0, () => {
      const records = [rec(at(2025, 5, 30)), rec(at(2025, 6, 1)), rec(at(2025, 6, 30, 23)), rec(at(2025, 7, 1))];
      expect(countInMonth(records, 2025, 6)).assertEqual(2);
      expect(countInMonth(records, 2025, 4)).assertEqual(0);
    });
  });

  describe('countToday', () => {
    it('counts_only_today', 0, () => {
      const now = at(2025, 6, 15, 18);
      const records = [rec(at(2025, 6, 15, 8)), rec(at(2025, 6, 15, 23)), rec(at(2025, 6, 14, 23))];
      expect(countToday(records, now)).assertEqual(2);
    });
  });

  describe('recordsOnDay', () => {
    it('filters_by_day', 0, () => {
      const records = [rec(at(2025, 6, 15, 8)), rec(at(2025, 6, 15, 20)), rec(at(2025, 6, 16, 1))];
      const day = startOfDay(at(2025, 6, 15));
      const list = recordsOnDay(records, day);
      expect(list.length).assertEqual(2);
      expect(list[0].timestamp).assertLess(list[1].timestamp);
    });
  });

  describe('countByDayOfMonth', () => {
    it('maps_day_to_count', 0, () => {
      const records = [rec(at(2025, 6, 3, 9)), rec(at(2025, 6, 3, 21)), rec(at(2025, 6, 15))];
      const map = countByDayOfMonth(records, 2025, 6);
      expect(map.get(3)).assertEqual(2);
      expect(map.get(15)).assertEqual(1);
      expect(map.get(10)).assertUndefined();
    });
  });

  describe('recordDays', () => {
    it('dedupes_and_sorts', 0, () => {
      const records = [rec(at(2025, 6, 15, 8)), rec(at(2025, 6, 14, 9)), rec(at(2025, 6, 15, 22))];
      const days = recordDays(records);
      expect(days.length).assertEqual(2);
      expect(days[0]).assertLess(days[1]);
    });
  });

  describe('buildMonthGrid', () => {
    it('june_2025_starts_on_sunday', 0, () => {
      // 2025-06-01 是星期日，getDay() = 0
      const grid = buildMonthGrid(2025, 5);
      expect(grid.length % 7).assertEqual(0);
      expect(grid[0]).assertEqual(1);
      expect(grid.length).assertEqual(35); // 30 天 + 0 前导 + 5 补齐
    });
    it('february_2024_leap_year', 0, () => {
      const grid = buildMonthGrid(2024, 1);
      let days = 0;
      for (let i = 0; i < grid.length; i++) {
        if (grid[i] !== null) {
          days++;
        }
      }
      expect(days).assertEqual(29);
      expect(grid.length % 7).assertEqual(0);
    });
    it('weekday_headers', 0, () => {
      const headers = weekdayHeaders();
      expect(headers.length).assertEqual(7);
      expect(headers[0]).assertEqual('日');
      expect(headers[6]).assertEqual('六');
    });
  });

  describe('shiftMonth', () => {
    it('backward_cross_year', 0, () => {
      const m = shiftMonth(2025, 0, -1);
      expect(m.year).assertEqual(2024);
      expect(m.month).assertEqual(11);
    });
    it('forward_cross_year', 0, () => {
      const m = shiftMonth(2025, 11, 1);
      expect(m.year).assertEqual(2026);
      expect(m.month).assertEqual(0);
    });
  });

  describe('StatsRange basics', () => {
    it('normalize_swaps_and_clamps_future', 0, () => {
      const now = at(2025, 5, 15);
      const r = normalizeStatsRange(at(2025, 5, 20), at(2025, 5, 10), now);
      expect(r.start).assertEqual(startOfDay(at(2025, 5, 10)));
      expect(r.end).assertEqual(startOfDay(at(2025, 5, 15)));
      expect(countRangeDays(r.start, r.end)).assertEqual(6);
    });
    it('count_range_days_inclusive', 0, () => {
      expect(countRangeDays(at(2025, 5, 1), at(2025, 5, 1))).assertEqual(1);
      expect(countRangeDays(at(2025, 5, 1), at(2025, 5, 10))).assertEqual(10);
      expect(countRangeDays(at(2025, 5, 10), at(2025, 5, 1))).assertEqual(0);
    });
    it('presets_7d_30d_month', 0, () => {
      const now = at(2025, 5, 15);
      const r7 = resolveRange(RANGE_PRESET_7D, 0, 0, [], now);
      expect(countRangeDays(r7.start, r7.end)).assertEqual(7);
      expect(r7.end).assertEqual(startOfDay(now));
      const r30 = resolveRange(RANGE_PRESET_30D, 0, 0, [], now);
      expect(countRangeDays(r30.start, r30.end)).assertEqual(30);
      const m = resolveRange(RANGE_PRESET_MONTH, 0, 0, [], now);
      expect(new Date(m.start).getMonth()).assertEqual(5);
      expect(new Date(m.start).getDate()).assertEqual(1);
    });
    it('all_uses_earliest_record', 0, () => {
      const now = at(2025, 5, 15);
      const records = [rec(at(2025, 5, 2)), rec(at(2024, 11, 5))];
      const r = resolveRange(RANGE_PRESET_ALL, 0, 0, records, now);
      expect(r.start).assertEqual(startOfDay(at(2024, 11, 5)));
      expect(r.end).assertEqual(startOfDay(now));
    });
    it('custom_range_and_unset_fallback', 0, () => {
      const now = at(2025, 5, 15);
      const r = resolveRange(RANGE_PRESET_CUSTOM, at(2025, 4, 1), at(2025, 4, 10), [], now);
      expect(r.start).assertEqual(startOfDay(at(2025, 4, 1)));
      expect(r.end).assertEqual(startOfDay(at(2025, 4, 10)));
      expect(countRangeDays(r.start, r.end)).assertEqual(10);
      const fallback = resolveRange(RANGE_PRESET_CUSTOM, 0, 0, [], now);
      expect(fallback.start).assertEqual(startOfDay(now));
      expect(fallback.end).assertEqual(startOfDay(now));
    });
  });

  describe('computeRangeStats', () => {
    it('boundaries_same_day_and_gaps', 0, () => {
      const range = rng(at(2025, 5, 1), at(2025, 5, 10));
      const records = [
        rec(at(2025, 4, 30, 23)),
        rec(at(2025, 5, 1, 8)),
        rec(at(2025, 5, 1, 22)),
        rec(at(2025, 5, 2, 9)),
        rec(at(2025, 5, 5, 10)),
        rec(at(2025, 5, 10, 23)),
        rec(at(2025, 5, 11, 0))
      ];
      const s = computeRangeStats(records, range);
      expect(s.count).assertEqual(5);
      expect(s.activeDays).assertEqual(4);
      expect(s.dayCount).assertEqual(10);
      expect(s.dailyAvg).assertEqual(0.5);
      expect(s.longestStreak).assertEqual(2);
      expect(s.intervalCount).assertEqual(3);
      expect(s.maxGap).assertEqual(5);
      expect(s.avgGap).assertEqual(3);
    });
    it('single_day_multiple_records', 0, () => {
      const range = rng(at(2025, 5, 10), at(2025, 5, 10));
      const records = [rec(at(2025, 5, 10, 9)), rec(at(2025, 5, 10, 20))];
      const s = computeRangeStats(records, range);
      expect(s.count).assertEqual(2);
      expect(s.activeDays).assertEqual(1);
      expect(s.dayCount).assertEqual(1);
      expect(s.dailyAvg).assertEqual(2);
      expect(s.longestStreak).assertEqual(1);
      expect(s.intervalCount).assertEqual(0);
    });
    it('empty_range_zero', 0, () => {
      const s = computeRangeStats([rec(at(2025, 4, 1))], rng(at(2025, 5, 1), at(2025, 5, 10)));
      expect(s.count).assertEqual(0);
      expect(s.activeDays).assertEqual(0);
      expect(s.longestStreak).assertEqual(0);
      expect(s.intervalCount).assertEqual(0);
    });
  });

  describe('previousRangeOf & compareRangeStats', () => {
    it('previous_range_equal_length', 0, () => {
      const prev = previousRangeOf(rng(at(2025, 5, 11), at(2025, 5, 20)));
      expect(prev.start).assertEqual(startOfDay(at(2025, 5, 1)));
      expect(prev.end).assertEqual(startOfDay(at(2025, 5, 10)));
    });
    it('compare_delta_and_percent', 0, () => {
      const range = rng(at(2025, 5, 1), at(2025, 5, 10));
      const cur = computeRangeStats([rec(at(2025, 5, 1)), rec(at(2025, 5, 2)), rec(at(2025, 5, 3)), rec(at(2025, 5, 4))], range);
      const prev = computeRangeStats([rec(at(2025, 4, 22)), rec(at(2025, 4, 23))], previousRangeOf(range));
      const cmp = compareRangeStats(cur, prev);
      expect(cmp.delta).assertEqual(2);
      expect(cmp.percent).assertEqual(100);
      const zeroPrev = compareRangeStats(cur, computeRangeStats([], range));
      expect(zeroPrev.percent).assertNull();
    });
  });

  describe('rangeTrend buckets', () => {
    it('day_week_month_year', 0, () => {
      const dayRange = rng(at(2025, 5, 1), at(2025, 5, 5));
      const dayRecords = [rec(at(2025, 5, 1, 9)), rec(at(2025, 5, 3, 9)), rec(at(2025, 5, 3, 20))];
      const dayT = rangeTrend(dayRecords, dayRange);
      expect(dayT.unitLabel).assertEqual('按日');
      expect(dayT.buckets.length).assertEqual(5);
      expect(dayT.buckets[0].label).assertEqual('6/1');
      expect(dayT.buckets[0].count).assertEqual(1);
      expect(dayT.buckets[2].count).assertEqual(2);

      const weekRange = rng(at(2025, 5, 1), at(2025, 5, 21));
      const weekT = rangeTrend([rec(at(2025, 5, 10, 9))], weekRange);
      expect(weekT.unitLabel).assertEqual('按周');
      expect(weekT.buckets.length).assertEqual(3);
      expect(weekT.buckets[1].count).assertEqual(1);

      const monthRange = rng(at(2025, 0, 1), at(2025, 11, 31));
      const monthT = rangeTrend([rec(at(2025, 5, 10, 9))], monthRange);
      expect(monthT.unitLabel).assertEqual('按月');
      expect(monthT.buckets.length).assertEqual(12);
      expect(monthT.buckets[5].label).assertEqual('6月');
      expect(monthT.buckets[5].count).assertEqual(1);

      const crossRange = rng(at(2024, 11, 1), at(2025, 1, 28));
      const crossT = rangeTrend([], crossRange);
      expect(crossT.buckets[0].label).assertEqual('24/12');
      expect(crossT.buckets[2].label).assertEqual('25/2');

      const yearRange = rng(at(2020, 0, 1), at(2024, 11, 31));
      const yearT = rangeTrend([rec(at(2022, 5, 1))], yearRange);
      expect(yearT.unitLabel).assertEqual('按年');
      expect(yearT.buckets.length).assertEqual(5);
      expect(yearT.buckets[2].label).assertEqual('2022年');
      expect(yearT.buckets[2].count).assertEqual(1);
    });
  });

  describe('distributions', () => {
    it('weekday_time_and_mood', 0, () => {
      const range = rng(at(2025, 5, 1), at(2025, 5, 30));
      // 2025-06-01 是周日，06-02 周一，06-03 周二
      const records = [
        recMood(at(2025, 5, 2, 3), 0),
        recMood(at(2025, 5, 2, 8), 2),
        recMood(at(2025, 5, 3, 14), 2),
        recMood(at(2025, 5, 9, 20), 2),
        recMood(at(2025, 5, 9, 23), 2)
      ];
      const week = weekdayDistribution(records, range);
      expect(week.length).assertEqual(7);
      expect(week[0].label).assertEqual('周一');
      expect(week[0].count).assertEqual(4);
      expect(week[1].count).assertEqual(1);
      expect(week[0].percent).assertEqual(80);

      const slots = timeSlotDistribution(records, range);
      expect(slots.length).assertEqual(4);
      expect(slots[0].count).assertEqual(1);
      expect(slots[1].count).assertEqual(1);
      expect(slots[2].count).assertEqual(1);
      expect(slots[3].count).assertEqual(2);
      expect(slots[3].percent).assertEqual(40);

      const moods = moodDistribution(records, range);
      expect(moods.length).assertEqual(5);
      expect(moods[0].label).assertEqual('愉悦');
      expect(moods[0].count).assertEqual(1);
      expect(moods[0].percent).assertEqual(20);
      expect(moods[2].label).assertEqual('兴奋');
      expect(moods[2].count).assertEqual(4);
      expect(moods[2].percent).assertEqual(80);
      expect(moods[1].count).assertEqual(0);
    });

    it('mood_minus_one_excluded_from_distribution', 0, () => {
      const range = rng(at(2025, 5, 1), at(2025, 5, 30));
      const records = [recMood(at(2025, 5, 2, 3), -1), recMood(at(2025, 5, 3, 9), 2)];
      const moods = moodDistribution(records, range);
      expect(moods[0].count).assertEqual(0);
      expect(moods[2].count).assertEqual(1);
      expect(moods[2].percent).assertEqual(100);
    });
  });

  describe('parseRecord and siteOrigin', () => {
    it('accepts_valid_backup_record_and_normalizes_site', 0, () => {
      const raw: RawRecordLike = {
        id: 7,
        timestamp: at(2026, 7, 1),
        mood: 2,
        note: 'ok',
        site: 'https://Example.org/path?x=1#top'
      };
      const parsed = parseRecord(raw);
      expect(parsed !== null).assertTrue();
      if (parsed !== null) {
        expect(parsed.id).assertEqual(7);
        expect(parsed.mood).assertEqual(2);
        expect(parsed.site).assertEqual('https://example.org');
      }
    });

    it('accepts_missing_id_and_quick_mood', 0, () => {
      const raw: RawRecordLike = { timestamp: at(2026, 7, 1), mood: -1, note: '' };
      const parsed = parseRecord(raw);
      expect(parsed !== null).assertTrue();
      if (parsed !== null) {
        expect(parsed.id).assertEqual(0);
        expect(parsed.mood).assertEqual(-1);
        expect(parsed.site).assertEqual('');
      }
      expect(moodEmoji(-1)).assertEqual('·');
      expect(moodLabel(-1)).assertEqual('');
    });

    it('rejects_fractional_mood_and_bad_shapes', 0, () => {
      const fractional: RawRecordLike = { timestamp: at(2026, 7, 1), mood: 1.5, note: 'bad' };
      expect(parseRecord(fractional)).assertNull();
      const low: RawRecordLike = { timestamp: at(2026, 7, 1), mood: -2, note: 'bad' };
      expect(parseRecord(low)).assertNull();
      const high: RawRecordLike = { timestamp: at(2026, 7, 1), mood: 5, note: 'bad' };
      expect(parseRecord(high)).assertNull();
      expect(parseRecord(null)).assertNull();
    });

    it('site_origin_validation', 0, () => {
      expect(siteOrigin('https://Example.org/path?q=1#x')).assertEqual('https://example.org');
      expect(siteOrigin('  https://sub.example.org  ')).assertEqual('https://sub.example.org');
      expect(siteOrigin('http://example.org')).assertEqual('');
      expect(siteOrigin('https://u:p@example.org/')).assertEqual('');
      expect(siteOrigin('https://example.org:8443/')).assertEqual('');
      expect(siteOrigin('example.org')).assertEqual('');
    });
  });

  describe('annualReport and timeReport', () => {
    // 2026 年 8 月 1 日是周六，8 月 2 日是周日
    const t2025 = new Date(2025, 11, 31, 23, 59, 59).getTime();
    const tAug1Late = new Date(2026, 7, 1, 23, 59, 45).getTime();
    const tAug2Start = new Date(2026, 7, 2, 0, 0, 15).getTime();
    const tAug2Morning = new Date(2026, 7, 2, 7, 15, 0).getTime();
    const tAug1Evening = new Date(2026, 7, 1, 19, 30, 0).getTime();
    const t2027 = new Date(2027, 0, 1, 0, 0, 0).getTime();
    const list: Record[] = [
      { id: 1, timestamp: t2025, mood: -1, note: 'private-note', site: 'https://example.org' },
      { id: 2, timestamp: tAug1Late, mood: 1, note: 'private-note', site: 'https://example.org' },
      { id: 3, timestamp: tAug2Start, mood: -1, note: 'private-note', site: 'https://example.org' },
      { id: 4, timestamp: tAug2Morning, mood: -1, note: 'private-note', site: 'https://example.org' },
      { id: 5, timestamp: tAug1Evening, mood: -1, note: 'private-note', site: 'https://example.org' },
      { id: 6, timestamp: t2027, mood: -1, note: 'private-note', site: 'https://example.org' }
    ];

    it('builds_eleven_chapters_for_year', 0, () => {
      const report = annualReport(list, 2026);
      expect(report.length).assertEqual(11);
      expect(report[1].title).assertEqual('8 月 1 日');
      expect(report[2].title).assertEqual('4 次');
      expect(report[2].detail.indexOf('2 个日子') >= 0).assertTrue();
      expect(report[3].counts.length).assertEqual(24);
      expect(report[4].counts[5]).assertEqual(2);
      expect(report[4].counts[6]).assertEqual(2);
      expect(report[5].counts[7]).assertEqual(4);
      expect(report[6].title).assertEqual('7.2 小时');
      expect(report[7].title).assertEqual('放松');
      expect(report[8].title).assertEqual('林间初遇');
      expect(report[9].detail.indexOf('00:00:15') >= 0).assertTrue();
      expect(report[9].detail.indexOf('23:59:45') >= 0).assertTrue();
      expect(report[9].detail.indexOf('2 天并列') >= 0).assertTrue();
      expect(report[9].detail.indexOf('30 秒') >= 0).assertTrue();
      const serialized = JSON.stringify(report);
      expect(serialized.indexOf('private-note')).assertEqual(-1);
      expect(serialized.indexOf('example.org')).assertEqual(-1);
      expect(serialized.indexOf('2025')).assertEqual(-1);
      expect(serialized.indexOf('2027')).assertEqual(-1);
    });

    it('handles_empty_and_single_record_years', 0, () => {
      const empty = annualReport(list, 2024);
      expect(empty[8].title).assertEqual('等待启程');
      const single = annualReport(list, 2025);
      expect(single[1].title).assertEqual('12 月 31 日');
      expect(single[7].title).assertEqual('未填写');
      expect(single[9].detail.indexOf('两条') >= 0).assertTrue();
    });

    it('handles_empty_and_duplicate_timestamps', 0, () => {
      expect(timeReport([]).length).assertEqual(1);
      expect(timeReport([])[0]).assertEqual('所选时段暂无记录');
      const dup = timeReport([list[1], list[1]]);
      expect(dup.length).assertEqual(4);
      expect(dup[3].indexOf('0 时 0 分 0 秒') >= 0).assertTrue();
    });
  });
}
