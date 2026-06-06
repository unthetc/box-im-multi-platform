export const HISTORY_PAGE_LIMIT = 200;
export const HISTORY_PAGE_OFFSET = 0;

export function createHistoryPageParams(limit: number = HISTORY_PAGE_LIMIT, offset: number = HISTORY_PAGE_OFFSET): {
  limit: number;
  offset: number;
} {
  return { limit, offset };
}
