import { Record } from '../model/RecordModel';

function pair(n: number): string { return String(n).padStart(2,'0'); }
function calendarDay(ms: number): string {
  const d = new Date(ms);
  return d.getFullYear() + '-' + pair(d.getMonth()+1) + '-' + pair(d.getDate());
}
function clock(ms: number): string {
  const d = new Date(ms);
  return pair(d.getHours()) + ':' + pair(d.getMinutes()) + ':' + pair(d.getSeconds());
}
function stamp(ms: number): string { return calendarDay(ms) + ' ' + clock(ms); }

export function timeReport(records: Record[]): string[] {
  if (!records.length) return ['所选时段暂无记录'];
  const times = records.map((r: Record) => r.timestamp).sort((a: number,b: number) => a-b);
  const counts = new Map<string,number>();
  let early = times[0];
  let late = early;
  let gap = Number.MAX_VALUE;
  let index = 0;
  let peak = '';
  let n = 0;
  for (let i = 0; i < times.length; i++) {
    const t = times[i];
    if (clock(t) < clock(early)) early = t;
    if (clock(t) > clock(late)) late = t;
    const date = calendarDay(t);
    const count = (counts.get(date) ?? 0) + 1;
    counts.set(date,count);
    if (count > n) { n = count; peak = date; }
    if (i && t-times[i-1] < gap) { gap = t-times[i-1]; index = i; }
  }
  let ties = 0;
  counts.forEach((v: number) => { if (v === n) ties++; });
  const seconds = Math.floor(gap/1000);
  const duration = Math.floor(seconds/3600) + ' 时 ' + Math.floor(seconds/60)%60 + ' 分 ' + seconds%60 + ' 秒';
  return ['最早时刻　' + stamp(early), '最晚时刻　' + stamp(late),
    '单日最多　' + peak + ' · ' + n + ' 次' + (ties>1 ? '（共 '+ties+' 天并列）' : ''),
    index === 0 ? '最短间隔　至少需要两条记录' :
    '最短间隔　' + duration + '\n' + stamp(times[index-1]) + ' 至 ' + stamp(times[index])];
}
