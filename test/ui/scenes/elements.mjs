// How many elements our windows keep while nothing is open. The client goes through all of them whenever its list of moving things is out of date, several times a minute.
export default async ({ st, run, check, js, reload }) => {
  const count = async what => { const L = (await js(`p.swlcost('count')`)).split(',').map(x => x.split(' ')).map(([k, v]) => [k, +v]).sort((a, b) => b[1] - a[1]), sum = L.reduce((a, [, v]) => a + v, 0); console.log(`     ${what}: ${sum} elements; ` + L.map(x => x.join(' ')).join(', ')); return sum; };
  await run(3000); const first = await count('after the start');
  for (const m of [1, 3, 2, 4, 7, 8, 6, 18]) { st.m = m; await run(1500); st.m = 0; await run(600); } const later = await count('after eight windows were open');
  check('elements: windows that were never opened keep next to nothing', first > 0 && first < 1700); check('elements: opened windows are there', later > first);
  await reload(); // every window on its own, made but not shown
  { const N = { 1: 'settings', 2: 'bags', 4: 'quests', 6: 'teleport', 7: 'character', 8: 'abilities', 9: 'shop', 13: 'arranging', 16: 'bank', 19: 'agents', 20: 'lore', 22: 'mounts and pets', 23: 'daily', 24: 'auctions', 25: 'cabal', 26: 'crafting', 27: 'group finder', 29: 'dressing room', 30: 'inspect', 31: 'claims', 32: 'addons', 34: 'hotbar window', 35: 'controller' }, out = [];
    for (const n of Object.keys(N)) { const parts = +await js(`p.swlcost('make:${n}')`); if (parts) out.push([parts, `${N[n]} ${parts}`]); } console.log('     elements of each window before it shows anything: ' + out.sort((a, b) => b[0] - a[0]).map(x => x[1]).join(', ')); }
};
