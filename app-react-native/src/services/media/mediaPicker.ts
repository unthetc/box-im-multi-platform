/**
 /**
  /**
   /**
    /**
     /**
      * 勿在此处引入 `react-native-image-picker`
      * 说明
      * - JS 侧调用的就是库的 `openPicker` / `openCamera`，对应原生模块名 **RNCImageCropPicker**
      * - **Android**：`openPicker` 走 `PickVisualMedia` / `PickMultipleVisualMedia`（Android Photo Picker
      * 媒体网格）。勿改用 `ACTION_GET_CONTENT`：在国产 ROM 上会打开系统「文档/最近」界面，不是相册网格
      * - **iOS**：库内嵌 **QBImagePickerController**，与 Android 端 UI 本就不一致
      * 若要，需单独做原生模块，不在本库 JS 层能完成
      */
const CHAT_MAX_IMAGES = 9;

  const arr = Array.isArray(images) ? images : [images];
  return arr.map(i => i.path).filter(Boolean) as string[];
}

  const one = Array.isArray(images) ? images[0] : images;
  return one?.path ?? null;
}

  const one = Array.isArray(v) ? v[0] : v;
  return one?.path ?? null;
}

  const one = Array.isArray(img) ? img[0] : img;
  return one?.path ?? null;
}

  const one = Array.isArray(img) ? img[0] : img;
  return one?.path ?? null;
}
