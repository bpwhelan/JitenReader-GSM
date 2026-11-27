const GSM_CHROME_EXTENSION_KEY = 'RDnU8X9qESWlTcGD55Vsdlfna93HJo1g';

export const transformManifest = (content, env) => {
  const manifest = JSON.parse(content.toString());

  if (env.WEBPACK_WATCH) {
    manifest.name = `${manifest.name} (Development)`;
  }

  if (env.firefox) {
    delete manifest.key;
    delete manifest.minimum_chrome_version;

    Object.assign(manifest, {
      background: {
        scripts: [manifest.background.service_worker],
      },
      browser_specific_settings: {
        gecko: {
          id: 'reader@jiten.moe',
          strict_min_version: '126.0',
          data_collection_permissions: {
            required: ['websiteContent'],
            optional: [],
          },
        },
      },
    });
  } else {
    manifest.key = GSM_CHROME_EXTENSION_KEY;
  }

  return JSON.stringify(manifest, null, 2);
};
