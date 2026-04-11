
export interface RegisterRequest {
  userName: string;
  password: string;
  mode?: string;   
  phone?: string | null;
  email?: string | null;
  code?: string | null;
  nickName?: string | null;
}
