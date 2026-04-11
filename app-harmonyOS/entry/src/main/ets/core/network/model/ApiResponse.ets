
export interface ApiResponse<T> {
  code: number;
  message: string;
  data?: T | null;
}

export function isApiSuccess<T>(r: ApiResponse<T>): boolean {
  return r.code === 200;
}
