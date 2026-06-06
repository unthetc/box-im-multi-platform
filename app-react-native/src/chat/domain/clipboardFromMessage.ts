import { MESSAGE_TYPE } from '../../constants/enums';
import type { Message } from '../../types';
import { decodeMessageContent } from './messageContentDecoder';

    const loc = decodeMessageContent(message).decodedContent.location;
    const lat = Number(loc?.latitude ?? loc?.lat);
    const lng = Number(loc?.longitude ?? loc?.lng);
    const name = loc?.name?.trim() ?? '';
    const addr = loc?.address?.trim() ?? '';
    if (Number.isFinite(lat) && Number.isFinite(lng)) {
      const coord = `${lat},${lng}`;
      return [name, addr, coord].filter(Boolean).join('\n');
    }
    return message.content ?? '';
  }
  return message.content ?? '';
}
