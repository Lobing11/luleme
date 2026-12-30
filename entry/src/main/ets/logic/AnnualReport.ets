import { Record, moodLabel } from '../model/RecordModel';
import { timeReport } from './TimeReport';

export interface Chapter {
  name: string;
  title: string;
  detail: string;
  counts: number[];
  labels: string[];
}

function chapter(name: string, title: string, detail: string,
  counts: number[] = [], labels: string[] = []): Chapter {
  return { name, title, detail, counts, labels };
}

function monthDay(t: number): string {
  const d = new Date(t);
  return (d.getMonth() + 1) + ' 月 ' + d.getDate() + ' 日';
}

function distribution(name: string, bins: number[], labels: string[]): Chapter {
  const max = Math.max(...bins);
  const tied = labels.filter((label: string, i: number) => bins[i] === max);
  return chapter(name, max ? tied[0] : '留白', max ?
    (tied.length > 1 ? tied.join('、') + ' 并列，各 ' : '记录最多，共 ') + max + ' 次' :
    '这一页等待你的下一次记录。', bins, labels);
}

export function annualReport(all: Record[], year: number): Chapter[] {
  const records = all.filter((r: Record) => new Date(r.timestamp).getFullYear() === year)
    .sort((a: Record, b: Record) => a.timestamp - b.timestamp);
  const hours = new Array<number>(24).fill(0);
  const weeks = new Array<number>(7).fill(0);
  const months = new Array<number>(12).fill(0);
  const moods = new Array<number>(5).fill(0);
  const days = new Set<string>();
  let longest = -1;
  let end = 0;
  const n = records.length;
  for (let i = 0; i < n; i++) {
    const r = records[i];
    const d = new Date(r.timestamp);
    hours[d.getHours()]++;
    weeks[(d.getDay() + 6) % 7]++;
    months[d.getMonth()]++;
    days.add(monthDay(r.timestamp));
    if (Number.isInteger(r.mood) && r.mood >= 0 && r.mood < moods.length) moods[r.mood]++;
    if (i && r.timestamp - records[i-1].timestamp > longest) {
      longest = r.timestamp - records[i-1].timestamp;
      end = i;
    }
  }
  const hits = Math.max(...hours);
  const hour = hours.indexOf(hits);
  const avg = n > 1 ? (records[n-1].timestamp - records[0].timestamp) / (n-1) / 86400000 : 0;
  let persona = '随性旅人';
  if (!n) persona = '等待启程';
  else if (n < 5) persona = '林间初遇';
  else if ((weeks[5] + weeks[6]) / n > 0.6) persona = '周末限定';
  else if (hour < 5) persona = '夜行旅人';
  else if (hour >= 22) persona = '午夜诗人';
  else if (hits / n > 0.35) persona = '生物钟大师';
  else if (avg > 7) persona = '佛系隐士';
  const gap = longest < 0 ? '留白' : longest < 60000 ? Math.floor(longest/1000) + ' 秒' :
    longest < 3600000 ? Math.floor(longest/60000) + ' 分钟' :
    longest < 86400000 ? (longest/3600000).toFixed(1) + ' 小时' : (longest/86400000).toFixed(1) + ' 天';
  return [
    chapter('序章', '鹿过的时光', year + ' 年  ·  林间日记'),
    chapter('相遇', n ? monthDay(records[0].timestamp) : '留白', n ? '这一年的第一条记录写在这一天。' : '这一年还没有记录。'),
    chapter('足迹', n + ' 次', '散落在 ' + days.size + ' 个日子里。'),
    distribution('昼夜', hours, hours.map((v: number, i: number) => String(i).padStart(2, '0') + ':00')),
    distribution('一周', weeks, ['星期一','星期二','星期三','星期四','星期五','星期六','星期日']),
    distribution('四季', months, months.map((v: number, i: number) => (i + 1) + ' 月')),
    chapter('间隔', gap, end ? monthDay(records[end-1].timestamp) + ' 至 ' + monthDay(records[end].timestamp) +
      '，是最长的一段间隔。' : '至少两条记录才能计算间隔。'),
    Math.max(...moods) ? distribution('心情', moods, moods.map((v: number, i: number) => moodLabel(i))) :
      chapter('心情', '未填写', '速记不会替你选择心情。'),
    chapter('林间称号', persona, '从这一年的记录中，选一个小小的纪念。'),
    chapter('时间印记', '那些时刻', timeReport(records).join('\n\n')),
    chapter('尾声', persona, n + ' 次记录  ·  ' + days.size + ' 个日子')
  ];
}
