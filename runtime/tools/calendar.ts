export type MonthConfig = {
  year: number;
  month: number;
  stage1Start: number;
  start: number;
  end: number;
  stage3End: number;
};

const formatter = (timeZone: string) => new Intl.DateTimeFormat('en-US', {
  timeZone, year: 'numeric', month: '2-digit', day: '2-digit',
  hour: '2-digit', minute: '2-digit', second: '2-digit', hourCycle: 'h23',
});

function localMidnightUtc(timeZone: string, year: number, month: number, day: number): number {
  const format = formatter(timeZone);
  const targetAsUtc = Date.UTC(year, month - 1, day, 0, 0, 0);
  let guess = targetAsUtc;
  for (let i = 0; i < 5; i++) {
    const parts = Object.fromEntries(format.formatToParts(new Date(guess)).map(part => [part.type, part.value]));
    const representedAsUtc = Date.UTC(Number(parts.year), Number(parts.month) - 1, Number(parts.day), Number(parts.hour), Number(parts.minute), Number(parts.second));
    const correction = targetAsUtc - representedAsUtc;
    guess += correction;
    if (correction === 0) break;
  }
  return Math.floor(guess / 1000);
}

/** Emit exact local-midnight boundaries for contiguous calendar months. */
export function generateCalendar(timeZone: string, fromYear: number, fromMonth: number, count = 24): MonthConfig[] {
  // Validate the IANA zone before doing any date math.
  formatter(timeZone);
  if (!Number.isInteger(fromYear) || fromYear < 1 || fromYear > 9999 || !Number.isInteger(fromMonth) || fromMonth < 1 || fromMonth > 12 || !Number.isInteger(count) || count < 1) {
    throw new Error('Invalid calendar range');
  }
  const result: MonthConfig[] = [];
  let year = fromYear; let month = fromMonth;
  for (let i = 0; i < count; i++) {
    const start = localMidnightUtc(timeZone, year, month, 1);
    const nextYear = month === 12 ? year + 1 : year;
    const nextMonth = month === 12 ? 1 : month + 1;
    const end = localMidnightUtc(timeZone, nextYear, nextMonth, 1);
    const stage1Date = new Date(Date.UTC(year, month - 1, 1 - 3));
    const stage3Date = new Date(Date.UTC(nextYear, nextMonth - 1, 1 + 3));
    result.push({
      year, month,
      stage1Start: localMidnightUtc(timeZone, stage1Date.getUTCFullYear(), stage1Date.getUTCMonth() + 1, stage1Date.getUTCDate()),
      start, end,
      stage3End: localMidnightUtc(timeZone, stage3Date.getUTCFullYear(), stage3Date.getUTCMonth() + 1, stage3Date.getUTCDate()),
    });
    year = nextYear; month = nextMonth;
  }
  return result;
}
