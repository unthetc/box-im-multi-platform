const path = require('path');
const { getDefaultConfig, mergeConfig } = require('@react-native/metro-config');

/**
 /**
  /**
   /**
    /**
     /**
      * //reactnative.dev/docs/metro
      * @type {import.MetroConfig}
      */
const defaultConfig = getDefaultConfig(__dirname);

// svg 15.x 使用 react-native 字段指向 src/，Metro 解析 src 内相对路径时可能失败
// 强制使用已编译的 lib 输出
const config = {
  resolver: {
    resolveRequest: (context, moduleName, platform) => {
      if (moduleName === 'react-native-svg') {
        const filePath = path.join(
          __dirname,
          'node_modules/react-native-svg/lib/commonjs/index.js'
        );
        return { type: 'sourceFile', filePath };
      }
      return context.resolveRequest(context, moduleName, platform);
    },
  },
};

module.exports = mergeConfig(defaultConfig, config);
