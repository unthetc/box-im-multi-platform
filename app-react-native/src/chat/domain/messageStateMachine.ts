import { MESSAGE_STATUS } from '../../constants/enums';

const ORDERED_STATES = [
  MESSAGE_STATUS.SENDING,
  MESSAGE_STATUS.PENDING,
  MESSAGE_STATUS.DELIVERED,
  MESSAGE_STATUS.READED,
] as const;

function getStateRank(status: number): number {
  if (status === MESSAGE_STATUS.RECALL) {
    return 999;
  }
  const idx = ORDERED_STATES.indexOf(status as (typeof ORDERED_STATES)[number]);
  return idx < 0 ? -1 : idx;
}

export function normalizeMessageStatusTransition(
  previousStatus: number | undefined,
  nextStatus: number | undefined,
): number | undefined {
  if (nextStatus == null) {
    return previousStatus;
  }
  if (previousStatus == null) {
    return nextStatus;
  }
  if (nextStatus === MESSAGE_STATUS.RECALL) {
    return nextStatus;
  }
  if (previousStatus === MESSAGE_STATUS.RECALL) {
    return previousStatus;
  }

  const previousRank = getStateRank(previousStatus);
  const nextRank = getStateRank(nextStatus);
  if (previousRank < 0 || nextRank < 0) {
    return nextStatus;
  }
  return nextRank >= previousRank ? nextStatus : previousStatus;
}
