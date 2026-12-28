// The parts of docs/style.md on one sheet, and the fade-in of a window.
export default async ({ logs, run, shot, check, js }) => {
  await js('p.swlgallery()'); const l = () => logs.filter(x => x.startsWith('GALLERY')).pop() || ''; await run(400); await shot('240-style');
  check('style: a long text is cut with dots and fits', /^GALLERY This .+\.\.\.\|true\|/.test(l())); check('style: a window starts almost clear', Number(l().split('|')[2]) < 40);
};
