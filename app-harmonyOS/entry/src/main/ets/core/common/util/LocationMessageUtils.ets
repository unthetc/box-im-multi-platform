
export interface LocationMessageInfo {
  lat: number;
  lon: number;
  accuracy?: number | null;
  placeName?: string | null;
}

function toNum(v: object | string | number | boolean | null | undefined): number | null {
  if (typeof v === 'number' && !Number.isNaN(v)) {
    return v;
  }
  if (typeof v === 'string') {
    const n = parseFloat(v);
    return Number.isNaN(n) ? null : n;
  }
  return null;
}

export function parseLocationInfo(content: string): LocationMessageInfo | null {
  const raw = (content ?? '').trim();
  if (raw.length < 2 || !raw.startsWith('{')) {
    return null;
  }
  let obj: Record<string, object | string | number | boolean | null | undefined>;
  try {
    obj = JSON.parse(raw) as Record<string, object | string | number | boolean | null | undefined>;
  } catch (_e) {
    return null;
  }
  const locObj = obj['location'] as Record<string, object | string | number | boolean | null | undefined> | undefined;
  const lat = toNum(obj['lat'] ?? locObj?.['lat']);
  const lon = toNum(obj['lon'] ?? locObj?.['lon']);
  if (lat == null || lon == null) {
    return null;
  }
  if (lat === 0 && lon === 0) {
    return null;
  }
  const accRaw = toNum(obj['accuracy'] ?? locObj?.['accuracy']);
  const accuracy = accRaw != null && accRaw > 0 ? accRaw : null;
  let placeName: string | null = null;
  const pn = obj['placeName'];
  if (typeof pn === 'string') {
    const t = pn.trim();
    placeName = t.length > 0 ? t : null;
  }
  return { lat, lon, accuracy, placeName };
}

export function buildLocationTextContent(
  lat: number,
  lon: number,
  accuracy?: number | null,
  placeName?: string | null
): string {
  const o: Record<string, number | string> = {};
  o['lat'] = lat;
  o['lon'] = lon;
  if (accuracy != null && accuracy > 0) {
    o['accuracy'] = accuracy;
  }
  if (placeName != null && placeName.trim().length > 0) {
    o['placeName'] = placeName.trim();
  }
  return JSON.stringify(o);
}

export function displayLabel(info: LocationMessageInfo): string {
  const pn = info.placeName;
  if (pn != null && pn.length > 0) {
    return pn;
  }
  return '';
}

export function displayLabelFromContent(content: string): string {
  const info = parseLocationInfo(content);
  if (info == null) {
    return '';
  }
  return displayLabel(info);
}
