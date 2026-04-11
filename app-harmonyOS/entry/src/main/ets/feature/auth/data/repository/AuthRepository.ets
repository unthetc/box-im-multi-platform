import type { LoginResponse, UserInfoResponse } from '../model/LoginResponse';
import type { RegisterRequest } from '../model/RegisterRequest';

export interface AuthResult {
  success: boolean;
  message?: string;
  data?: LoginResponse;
}

export interface AuthRepository {
  login(userName: string, password: string): Promise<AuthResult>;
  register(req: RegisterRequest): Promise<AuthResult>;
  logout(): void;
  refreshToken(): Promise<boolean>;
  getUserInfo(): Promise<UserInfoResponse | null>;
}
