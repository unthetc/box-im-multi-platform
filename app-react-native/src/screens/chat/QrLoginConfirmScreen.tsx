import React, { useEffect, useMemo, useState } from 'react';
import { Image, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { useNavigation, useRoute } from '@react-navigation/native';
import type { RouteProp } from '@react-navigation/native';
import type { ChatStackParamList } from '../../navigation/types';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useTranslation } from 'react-i18next';
import { NavHeader } from '../../components/common/NavHeader';
import { colors } from '../../theme/colors';
import { Toast } from '../../components/common/Toast';
import * as authApi from '../../services/api/auth';
import { ThemedTextInput } from '../../components/common/ThemedTextInput';

type Route = RouteProp<ChatStackParamList, 'QrLoginConfirm'>;

export function QrLoginConfirmScreen() {
  const insets = useSafeAreaInsets();
  const { t } = useTranslation();
  const navigation = useNavigation();
  const route = useRoute<Route>();
  const { code } = route.params;
  const [loading, setLoading] = useState<'confirm' | 'cancel' | null>(null);
  const [captchaLoading, setCaptchaLoading] = useState(false);
  const [captchaId, setCaptchaId] = useState('');
  const [captchaImage, setCaptchaImage] = useState('');
  const [captchaCode, setCaptchaCode] = useState('');

  const captchaUri = useMemo(() => {
    if (!captchaImage) return '';
    if (captchaImage.startsWith('data:image')) return captchaImage;
    return `data:image/png;base64,${captchaImage}`;
  }, [captchaImage]);

  const loadCaptcha = async () => {
    setCaptchaLoading(true);
    try {
      const res = await authApi.getCaptchaImageCode();
      if (res.code === 200 && res.data) {
        setCaptchaId(res.data.id ?? '');
        setCaptchaImage(res.data.img ?? res.data.image ?? '');
      } else {
        setCaptchaId('');
        setCaptchaImage('');
      }
    } catch {
      setCaptchaId('');
      setCaptchaImage('');
    } finally {
      setCaptchaLoading(false);
    }
  };

  useEffect(() => {
    void loadCaptcha();
  }, []);

  const onConfirm = async () => {
    if (!code || loading) return;
    const verifyCode = captchaCode.trim();
    if (!captchaId || !verifyCode) {
      Toast.show(t('auth.captcha.required'), { type: 'info' });
      return;
    }
    setLoading('confirm');
    try {
      const verifyRes = await authApi.verifyCaptchaImageCode({
        id: captchaId,
        code: verifyCode,
      });
      const verifyOk =
        verifyRes.code === 200 && verifyRes.data === true;
      if (!verifyOk) {
        Toast.show(
          verifyRes.message || t('auth.captcha.invalid'),
          { type: 'error' },
        );
        setCaptchaCode('');
        await loadCaptcha();
        return;
      }
      await authApi.confirmQrLogin(code);
      Toast.show(t('chat.list.qrLoginConfirmed'), { type: 'success' });
      navigation.goBack();
    } catch (e) {
      Toast.show(
        e instanceof Error ? e.message : t('chat.list.qrLoginConfirmFailed'),
        { type: 'error' },
      );
    } finally {
      setLoading(null);
    }
  };

  const onCancel = async () => {
    if (!code || loading) return;
    setLoading('cancel');
    try {
      await authApi.cancelQrLogin(code);
      Toast.show(t('chat.list.qrLoginCancelled'), { type: 'info' });
      navigation.goBack();
    } catch (e) {
      Toast.show(
        e instanceof Error ? e.message : t('chat.list.qrLoginCancelFailed'),
        { type: 'error' },
      );
    } finally {
      setLoading(null);
    }
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <NavHeader
        title={t('chat.list.qrLoginTitle')}
        onBack={() => navigation.goBack()}
      />
      <View style={styles.body}>
        <Text style={styles.title}>{t('chat.list.qrLoginTitle')}</Text>
        <Text style={styles.subtitle}>{t('chat.list.qrLoginPrompt')}</Text>
        <View style={styles.captchaRow}>
          <ThemedTextInput
            style={styles.captchaInput}
            value={captchaCode}
            onChangeText={setCaptchaCode}
            placeholder={t('auth.captcha.placeholder')}
            autoCapitalize="none"
            autoCorrect={false}
            maxLength={8}
            editable={loading === null && !captchaLoading}
          />
          <TouchableOpacity
            style={styles.captchaImgWrap}
            activeOpacity={0.8}
            onPress={() => {
              if (!captchaLoading) void loadCaptcha();
            }}
            disabled={captchaLoading}
          >
            {captchaUri ? (
              <Image
                source={{ uri: captchaUri }}
                style={styles.captchaImage}
                resizeMode="contain"
              />
            ) : (
              <Text style={styles.captchaReload}>
                {captchaLoading ? t('common.loading') : t('common.retry')}
              </Text>
            )}
          </TouchableOpacity>
        </View>
        <Text style={styles.captchaHint}>{t('auth.captcha.hint')}</Text>
        <TouchableOpacity
          style={[styles.btn, styles.confirmBtn, loading && styles.disabledBtn]}
          activeOpacity={0.8}
          onPress={onConfirm}
          disabled={loading !== null}
        >
          <Text style={styles.confirmText}>
            {loading === 'confirm' ? t('common.submitting') : t('common.confirm')}
          </Text>
        </TouchableOpacity>
        <TouchableOpacity
          style={[styles.btn, styles.cancelBtn, loading && styles.disabledBtn]}
          activeOpacity={0.8}
          onPress={onCancel}
          disabled={loading !== null}
        >
          <Text style={styles.cancelText}>
            {loading === 'cancel' ? t('common.submitting') : t('common.cancel')}
          </Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: colors.background },
  body: {
    flex: 1,
    paddingHorizontal: 20,
    justifyContent: 'center',
    alignItems: 'center',
  },
  title: {
    fontSize: 20,
    fontWeight: '700',
    color: colors.text,
    marginBottom: 10,
  },
  subtitle: {
    fontSize: 15,
    color: colors.textSecondary,
    textAlign: 'center',
    marginBottom: 32,
  },
  captchaRow: {
    width: '100%',
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 8,
  },
  captchaInput: {
    flex: 1,
    height: 44,
    marginRight: 10,
  },
  captchaImgWrap: {
    width: 120,
    height: 44,
    borderRadius: 8,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: colors.border,
    backgroundColor: colors.card,
    alignItems: 'center',
    justifyContent: 'center',
  },
  captchaImage: {
    width: '100%',
    height: '100%',
    borderRadius: 8,
  },
  captchaReload: {
    color: colors.textSecondary,
    fontSize: 12,
  },
  captchaHint: {
    width: '100%',
    color: colors.textSecondary,
    fontSize: 12,
    marginBottom: 20,
  },
  btn: {
    width: '100%',
    borderRadius: 10,
    paddingVertical: 12,
    alignItems: 'center',
    marginBottom: 12,
  },
  confirmBtn: { backgroundColor: colors.primary },
  cancelBtn: {
    backgroundColor: colors.card,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: colors.border,
  },
  confirmText: { color: colors.card, fontSize: 16, fontWeight: '600' },
  cancelText: { color: colors.text, fontSize: 16, fontWeight: '500' },
  disabledBtn: { opacity: 0.6 },
});

