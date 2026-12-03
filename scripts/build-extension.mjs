import { build } from 'esbuild';
import { mkdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const source = path.join(root, 'SafariExtension', 'src');
const output = path.join(root, 'SafariExtension', 'Resources');
const banner = { js: '/* ClearFlow iOS. Upstream KeepXClean engine Copyright (c) 2026 KeepXClean contributors. MIT License. */' };
await mkdir(path.join(root, '.build'), { recursive: true });

for (const entry of ['page', 'content', 'background', 'popup']) {
  await build({
    entryPoints: [path.join(source, `${entry}.ts`)],
    outfile: path.join(output, `${entry}.js`),
    bundle: true,
    format: 'iife',
    platform: 'browser',
    target: ['safari15'],
    minify: true,
    legalComments: 'eof',
    banner,
  });
}

const rulesBundle = path.join(root, '.build', 'builtin-rules.mjs');
await build({
  entryPoints: [path.join(source, 'export-rules.ts')],
  outfile: rulesBundle,
  bundle: true,
  format: 'esm',
  platform: 'node',
  target: ['node20'],
  minify: true,
});
const { rules } = await import(`${pathToFileURL(rulesBundle).href}?v=${Date.now()}`);
await writeFile(
  path.join(root, 'KeepXClean', 'Resources', 'BuiltinRules.json'),
  `${JSON.stringify(rules, null, 2)}\n`,
);
console.log(`Built Safari extension and exported ${rules.length} built-in rules.`);
