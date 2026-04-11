

export function buildQrImageUrl(data: string, sizePx: number = 240): string {
  const content = (data ?? '').trim();
  if (content.length === 0) {
    return '';
  }
  const encoded = encodeURIComponent(content);
  const s = sizePx > 0 ? sizePx : 240;
  
  return `https://api.qrserver.com/v1/create-qr-code/?size=${s}x${s}&data=${encoded}`;
}

