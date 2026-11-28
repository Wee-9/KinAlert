import { build } from 'esbuild';
await build({ entryPoints: ['src/nearby-map.mjs'], outfile: '../web/nearby-map.js', bundle: true, format: 'iife', target: ['safari16.4'], minify: true, legalComments: 'eof', loader: { '.png': 'dataurl' } });
await build({ entryPoints: ['src/family.mjs'], outfile: '../web/app-browser.js', bundle: true, format: 'iife', target: ['safari16.4'], minify: true, legalComments: 'eof' });
await build({ entryPoints: ['src/sw.mjs'], outfile: '../web/firebase-messaging-sw.js', bundle: true, format: 'iife', target: ['safari16.4'], minify: true, legalComments: 'eof' });
