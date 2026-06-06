export function formatChatTime(timestamp: number): string {
  const d = new Date(timestamp);
  const now = new Date();
  const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const yesterday = new Date(today.getTime() - 24 * 60 * 60 * 1000);
  if (d >= today) {
    return d.toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit' });
  }
  if (d >= yesterday) {
    return i18n.t('common.yesterday');
  }
  return d.toLocaleDateString('zh-CN', { month: '2-digit', day: '2-digit' });
}
