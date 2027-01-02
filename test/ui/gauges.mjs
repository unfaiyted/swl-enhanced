// How much room the game's displays round the hotbar need, in their own measure, and what lies on what. For the scenes edges, places and placesdesk; where they stand is in stubs/GaugeStub.as.
// For each weapon what of its display stands still, measured in the game's LeftWeaponStatus.swf and RightWeaponStatus.swf; short flashes reach further
export const WEAPONS = { rifle: [-75, 0, 220, 65], blade: [0, -3, 235, 61], blood: [-5, -4, 231, 63], chaos: [-27, -14, 235, 78], elemental: [0, 0, 224, 60], fists: [0, -10, 229, 72], hammer: [-11, -2, 220, 61], pistols: [0, -8, 222, 64], shotgun: [0, 0, 220, 60] };
// The energy of both weapons, health with one line of effects above it, the cast bars with the name above (only with mouse and keyboard; with the controller we have our own)
export const OTHERS = { LeftEnergy: [0, 0, 152, 20], RightEnergy: [0, 0, 152, 20], PlayerInfo: [0, -58, 303, 13], TargetInfo: [0, -51, 303, 46], PlayerCastBar: [0, -23, 170, 8], TargetCastBar: [0, -23, 170, 9] };
const box = (name, [n, x, y, k], [a, b, c, d]) => [name, ...[+x + a * k / 1000, +y + b * k / 1000, +x + c * k / 1000, +y + d * k / 1000].map(Math.round)];
// told: the line of gauges:tell. [name, left, top, right, bottom]: every weapon on both sides, and with others the rest
export const displays = (told, others) => told.slice(7).split('|')[0].split(';').map(s => s.split(',')).flatMap(m => /WeaponStatus/.test(m[0]) ? Object.entries(WEAPONS).map(([n, r]) => box(`${m[0].startsWith('L') ? 'left' : 'right'}weapon.${n}`, m, r)) : others ? [box(m[0], m, OTHERS[m[0]])] : []);
export const boxes = s => s.split(' ').filter(Boolean).map(x => { const [n, r] = x.split(':'); return [n, ...r.split(',').map(Number)]; });
export const of = n => n.split('.')[0];
// every two that lie on each other by more than a point, but not parts of the same thing. ours: at least one of the two has to be one of these. Of the nine weapons on one side the first is named
export const overlaps = (b, ours) => { const bad = new Map(); b.forEach(([m, x1, y1, x2, y2], i) => b.slice(0, i).forEach(([k, u1, v1, u2, v2]) => { const key = of(k) + ' ' + of(m); if (of(m) !== of(k) && x1 < u2 - 1 && u1 < x2 - 1 && y1 < v2 - 1 && v1 < y2 - 1 && (!ours || ours(k) || ours(m)) && !bad.has(key)) bad.set(key, `${k} ${[u1, v1, u2, v2]} and ${m} ${[x1, y1, x2, y2]}`); })); return [...bad.values()]; };
export const outside = (b, w, h) => b.filter(([, x1, y1, x2, y2]) => x1 < -1 || y1 < -1 || x2 > w + 1 || y2 > h + 1).map(x => x.join(' '));
