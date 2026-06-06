import { useCallback, useEffect, useMemo, useState } from 'react';
import * as authApi from '../services/api/auth';

  const [captchaRaw, setCaptchaRaw] = useState('');
  const [loading, setLoading] = useState(false);

  const loadCaptcha = useCallback(async () => {
    setLoading(true);
    try {
      const res = await authApi.getCaptchaImageCode();
      if (res.code === 200 && res.data) {
        const d = res.data;
        setCaptchaId(d.id ?? '');
        setCaptchaRaw(d.img ?? d.image ?? '');
      } else {
        setCaptchaId('');
        setCaptchaRaw('');
      }
    } catch {
      setCaptchaId('');
      setCaptchaRaw('');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadCaptcha();
  }, [loadCaptcha]);

  const captchaUri = useMemo(() => {
    if (!captchaRaw) return '';
    if (captchaRaw.startsWith('data:')) return captchaRaw;
    return `data:image/png;base64,${captchaRaw}`;
  }, [captchaRaw]);

  return { captchaId, captchaUri, loading, reloadCaptcha: loadCaptcha };
}
