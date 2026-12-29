// How many elements our windows keep while nothing is open. The client goes through all of them whenever its list of moving things is out of date, several times a minute.
export default async ({ st, run, check, js }) => {
  const count = async what => { const L = (await js(`p.swlcost('count')`)).split(',').map(x => x.split(' ')).map(([k, v]) => [k, +v]).sort((a, b) => b[1] - a[1]), sum = L.reduce((a, [, v]) => a + v, 0); console.log(`     ${what}: ${sum} elements; ` + L.map(x => x.join(' ')).join(', ')); return sum; };
  await run(3000); const first = await count('after the start');
  for (const m of [1, 3, 2, 4, 7, 8, 6, 18]) { st.m = m; await run(1500); st.m = 0; await run(600); } const later = await count('after eight windows were open');
  check('elements: windows that were never opened keep next to nothing', first > 0 && first < 3500); check('elements: opened windows are there', later > first);
};
