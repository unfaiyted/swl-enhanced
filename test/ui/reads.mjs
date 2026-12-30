// Which files of the repository a scene reads itself (sources, addons), for near.mjs. To be imported before the scene.
import fs from 'node:fs'; import path from 'node:path'; import { syncBuiltinESMExports } from 'node:module'; import { fileURLToPath } from 'node:url';
export const reads = new Set(); const was = fs.readFileSync, root = process.cwd();
fs.readFileSync = (f, ...a) => { if (typeof f !== 'number') { const r = path.relative(root, path.resolve(f instanceof URL ? fileURLToPath(f) : String(f))); if (/^(ui|addons|src|docs)\//.test(r)) reads.add(r); } return was(f, ...a); }; syncBuiltinESMExports();
