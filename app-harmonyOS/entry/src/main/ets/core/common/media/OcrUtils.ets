import http from '@ohos.net.http';
import image from '@ohos.multimedia.image';


type JsonValue = string | number | boolean | null;

export async function ocrTextFromImageUrl(url: string): Promise<string> {
  const u = (url ?? '').trim();
  if (u.length === 0) return '';

  
  
  void http.createHttp(); 
  void image.createImageSource(new ArrayBuffer(0));
  throw new Error('ocr_not_supported');
}

