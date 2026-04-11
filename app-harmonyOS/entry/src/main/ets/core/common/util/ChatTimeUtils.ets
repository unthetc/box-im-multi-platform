
function pad2(n: number): string {
  return n < 10 ? `0${n}` : `${n}`;
}

function startOfDay(d: Date): number {
  return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
}

function isSameDay(a: Date, b: Date): boolean {
  return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
}

function isYesterday(now: Date, target: Date): boolean {
  const y = new Date(now);
  y.setDate(y.getDate() - 1);
  return isSameDay(y, target);
}

function isSameWeek(now: Date, target: Date): boolean {
  const nw = new Date(now);
  const tw = new Date(target);
  nw.setHours(0, 0, 0, 0);
  tw.setHours(0, 0, 0, 0);
  const ds = (x: Date): number => {
    const day = x.getDay();
    return day === 0 ? 6 : day - 1;
  };
  const ms = nw.getTime() - ds(nw) * 86400000;
  const ts = tw.getTime() - ds(tw) * 86400000;
  return ms === ts;
}

function isSameYear(a: Date, b: Date): boolean {
  return a.getFullYear() === b.getFullYear();
}

function weekDayCn(day: number): string {
  const names = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
  return names[day] ?? '';
}


export function formatHistoryDetailTime(timestamp: number): string {
  if (timestamp <= 0) {
    return '';
  }
  const date = new Date(timestamp);
  const now = new Date();
  const hh = pad2(date.getHours());
  const mm = pad2(date.getMinutes());
  const hm = `${hh}:${mm}`;
  if (isSameDay(now, date)) {
    return hm;
  }
  if (isSameYear(now, date)) {
    return `${pad2(date.getMonth() + 1)}-${pad2(date.getDate())} ${hm}`;
  }
  return `${date.getFullYear()}-${pad2(date.getMonth() + 1)}-${pad2(date.getDate())} ${hm}`;
}

export function formatChatListTime(timestamp: number): string {
  if (timestamp <= 0) {
    return '';
  }
  const date = new Date(timestamp);
  const now = new Date();
  const hh = pad2(date.getHours());
  const mm = pad2(date.getMinutes());
  const hm = `${hh}:${mm}`;
  if (isSameDay(now, date)) {
    return hm;
  }
  if (isYesterday(now, date)) {
    return `昨天 ${hm}`;
  }
  if (isSameWeek(now, date)) {
    return `${weekDayCn(date.getDay())} ${hm}`;
  }
  const md = `${pad2(date.getMonth() + 1)}-${pad2(date.getDate())}`;
  if (isSameYear(now, date)) {
    return `${md} ${hm}`;
  }
  return `${date.getFullYear()}-${md} ${hm}`;
}
