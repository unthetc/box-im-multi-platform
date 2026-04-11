
export class SelfDestructTimerContract {
  static readonly PREF_NAME: string = 'self_destruct_timer';
  static readonly KEY_OPTION: string = 'self_destruct_timer_option';
  static readonly KEY_CUSTOM_DAYS: string = 'self_destruct_timer_custom_days';
  static readonly KEY_EXPIRY_MS: string = 'self_destruct_timer_expiry_timestamp_ms';

  static readonly OPTION_OFF: number = 0;
  static readonly OPTION_DAY: number = 1;
  static readonly OPTION_WEEK: number = 2;
  static readonly OPTION_MONTH: number = 3;
  static readonly OPTION_CUSTOM: number = 4;
}
