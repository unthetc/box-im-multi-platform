declare module '@react-native-clipboard/clipboard' {
  const Clipboard: {
    setString: (text: string) => void;
    getString: () => Promise<string>;
  };
  export default Clipboard;
}

declare module 'react-native-qrcode-svg' {
  import { Component } from 'react';
  interface QRCodeProps {
    value: string;
    size?: number;
    color?: string;
    backgroundColor?: string;
  }
  export default class QRCode extends Component<QRCodeProps> {}
}

declare module 'react-native-document-picker' {
  export interface DocumentPickerResponse {
    uri: string;
    fileCopyUri?: string;
    name?: string;
    type?: string;
    size?: number;
  }
  export default {
    pick: (opts?: { type?: string | string[]; copyTo?: string }) => Promise<DocumentPickerResponse[]>,
  };
}

declare module 'react-native-image-picker' {
  export interface ImagePickerResponse {
    didCancel?: boolean;
    errorCode?: string;
    errorMessage?: string;
    assets?: { uri: string; width?: number; height?: number; type?: string }[];
  }
  export function launchImageLibrary(
    options: { mediaType?: 'photo' | 'video' | 'mixed'; selectionLimit?: number },
    callback: (res: ImagePickerResponse) => void
  ): void;
  export function launchCamera(
    options: { mediaType?: 'photo' | 'video'; cameraType?: 'front' | 'back' },
    callback: (res: ImagePickerResponse) => void
  ): void;
}
