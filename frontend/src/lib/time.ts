const relative = new Intl.RelativeTimeFormat('ja', { numeric: 'auto' })
const dateOnly = new Intl.DateTimeFormat('ja', { year: 'numeric', month: '2-digit', day: '2-digit' })
const dateTime = new Intl.DateTimeFormat('ja', { dateStyle: 'medium', timeStyle: 'short' })

const MINUTE = 60
const HOUR = 60 * MINUTE
const DAY = 24 * HOUR

// 受け取ってからの時間（「たった今」「15 分前」「2 時間前」「昨日」「3 日前」）。30日より前は日付
export function formatElapsed(date: Date, now: Date = new Date()): string {
  const seconds = Math.floor((now.getTime() - date.getTime()) / 1000)
  if (seconds < MINUTE) return 'たった今'
  if (seconds < HOUR) return relative.format(-Math.floor(seconds / MINUTE), 'minute')
  if (seconds < DAY) return relative.format(-Math.floor(seconds / HOUR), 'hour')
  if (seconds < 30 * DAY) return relative.format(-Math.floor(seconds / DAY), 'day')
  return dateOnly.format(date)
}

// マウスを乗せたときに出す正確な日時（ブラウザの時間帯で表示する）
export function formatDateTime(date: Date): string {
  return dateTime.format(date)
}
