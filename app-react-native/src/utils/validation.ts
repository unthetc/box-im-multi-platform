const USER_NAME_PATTERN = /^[a-zA-Z0-9_]{4,10}$/;

export function validateUserName(userName: string): boolean {
  return USER_NAME_PATTERN.test(userName.trim());
}

export function trimmedLength(value: string): number {
  return value.trim().length;
}

export function isWithinTrimmedRange(
  value: string,
  minLength: number,
  maxLength: number,
): boolean {
  const length = trimmedLength(value);
  return length >= minLength && length <= maxLength;
}

export function isWithinTrimmedMax(value: string, maxLength: number): boolean {
  return trimmedLength(value) <= maxLength;
}
