// 显式指定 Android 包名，与 build.gradle 的 namespace 一致；否则 autolinking 会按项目名推导出 com.boximrn，导致 PackageList.java 编译报错
// 图标字体：将 iconfont.ttf 拷贝到 assets/fonts/ 后取消下行注释并执行 npx react-native-asset
module.exports = {
  project: {
    android: {
      packageName: 'com.boxim',
    },
  },
  // assets: ['./assets/fonts/'],
};
