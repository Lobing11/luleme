// Run with Node 24+ from any directory. No device data or external dependencies.
import { stripTypeScriptTypes } from 'node:module'
import { readFileSync } from 'node:fs'
import assert from 'node:assert/strict'
const source = ['model/RecordModel', 'logic/TimeReport', 'logic/AnnualReport'].map(name =>
  readFileSync(new URL('../entry/src/main/ets/' + name + '.ets', import.meta.url), 'utf8')
    .replace(/^import .*$/gm, '')).join('\n')
const { annualReport, timeReport, siteOrigin } = await import('data:text/javascript;base64,' +
  Buffer.from(stripTypeScriptTypes(source)).toString('base64'))
const list = ['2025-12-31T23:59:59','2026-08-01T23:59:45','2026-08-02T00:00:15',
  '2026-08-02T07:15:00','2026-08-01T19:30:00','2027-01-01T00:00:00']
  .map((date, id) => ({ id, timestamp: +new Date(date), mood: id === 1 ? 1 : -1,
    note: 'private-note', site: 'https://example.org' })).reverse()
const report = annualReport(list, 2026)
assert.equal(report.length, 11)
assert.equal(report[1].title, '8 月 1 日')
assert.equal(report[2].title, '4 次')
assert.match(report[2].detail, /2 个日子/)
assert.equal(report[3].counts.length, 24)
assert.deepEqual(report[4].counts, [0,0,0,0,0,2,2])
assert.equal(report[5].counts[7], 4)
assert.equal(report[6].title, '7.2 小时')
assert.equal(report[7].title, '放松')
assert.equal(report[8].title, '林间初遇')
for (const match of [/00:00:15/, /23:59:45/, /2 天并列/, /30 秒/]) assert.match(report[9].detail, match)
assert.doesNotMatch(JSON.stringify(report), /private-note|example.org|2025|2027/)
assert.equal(annualReport(list, 2024)[8].title, '等待启程')
assert.equal(annualReport(list, 2025)[7].title, '未填写')
assert.match(annualReport(list, 2025)[9].detail, /两条/)
assert.match(timeReport([list[1],list[1]])[3], /0 时 0 分 0 秒/)
assert.equal(siteOrigin('https://example.org/page?a=1'), 'https://example.org')
assert.equal(siteOrigin('https://u:p@example.org/'), '')
console.log('Annual report, time records and site privacy tests passed')
