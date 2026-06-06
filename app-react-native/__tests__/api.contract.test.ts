import * as stickerApi from '../src/services/api/sticker';
import * as authApi from '../src/services/api/auth';
import { api } from '../src/services/api/request';

jest.mock('../src/services/api/request', () => {
  const mockApi = {
    get: jest.fn(),
    post: jest.fn(),
    put: jest.fn(),
    delete: jest.fn(),
  };
  return {
    api: mockApi,
    setAccessToken: jest.fn(),
    setRefreshToken: jest.fn(),
  };
});

describe('API contract paths', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    (api.post as jest.Mock).mockResolvedValue({ code: 200, data: null });
    (api.delete as jest.Mock).mockResolvedValue({ code: 200, data: null });
    (api.get as jest.Mock).mockResolvedValue({ code: 200, data: null });
    (api.put as jest.Mock).mockResolvedValue({ code: 200, data: null });
  });

  it('uses expected sticker endpoints', async () => {
    await stickerApi.getStickerAlbums();
    await stickerApi.getStickersByAlbum(101);
    await stickerApi.searchStickers('hello world');
    await stickerApi.getCustomStickers();
    await stickerApi.addCustomSticker({ imageUrl: 'https://a/b.png' })


    await stickerApi.deleteCustomSticker(9);
    await stickerApi.topCustomSticker(9);

    expect(api.get).toHaveBeenCalledWith('sticker/albums');
    expect(api.get).toHaveBeenCalledWith('sticker/stickers/101');
    expect(api.get).toHaveBeenCalledWith('sticker/stickers/search?name=hello%20world');
    expect(api.get).toHaveBeenCalledWith('sticker/custom/list');
    expect(api.post).toHaveBeenCalledWith(
      'sticker/custom/add',
      expect.objectContaining({ imageUrl: 'https://a/b.png' })


    );
    expect(api.delete).toHaveBeenCalledWith('sticker/custom/delete/9');
    expect(api.put).toHaveBeenCalledWith('sticker/custom/top/9');
  });

  it('uses expected captcha and qr-login endpoints', async () => {
    await authApi.getCaptchaImageCode();
    await authApi.verifyCaptchaImageCode({ id: 'c1', code: '8888' });
    await authApi.confirmQrLogin('loginCode');
    await authApi.cancelQrLogin('loginCode');

    expect(api.post).toHaveBeenCalledWith('captcha/img/code', {});
    expect(api.get).toHaveBeenCalledWith(
      'captcha/img/vertify?id=c1&code=8888',
    );
    expect(api.post).toHaveBeenCalledWith('qrLogin/confirm', {
      code: 'loginCode',
    });
    expect(api.delete).toHaveBeenCalledWith('qrLogin/cancel', {
      code: 'loginCode',
    });
  });
});

