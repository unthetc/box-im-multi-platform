import { api } from './request';
import type { SystemConfig } from '../../types/system';

export function getSystemConfig() {
  return api.get<SystemConfig>('system/config');
}

