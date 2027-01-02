// List of characters, making one, and back to the list: our clip must be there each time. The client's rules for it (docs/login.md) are played here with the criteria of our own Modules.xml.
import fs from 'node:fs';
export default async ({ st, logs, press, run, shot, check, saw, fire }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', front = () => (last('front ').match(/^front \d+ (\d)$/) || [])[1], seen = () => last('login screens: sees ').slice(20), starts = () => logs.filter(l => l.startsWith('login screens: started')).length;
  const xml = fs.readFileSync('ui/SwlPad/Modules.xml', 'utf8'), crit = (xml.match(/"SwlPadLogin"[^>]*?criteria\s*=\s*"([^"]*)"/) || [])[1].replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>');
  const LAUNCHER = 4, CREATE = 8, rule = new Function('guimode', 'login_state', 'GUIMODEFLAGS_LAUNCHER', 'GUIMODEFLAGS_CHARCREATE', 'LoginStateWaitingToEnterGame', `return !!(${crit})`);
  let gui = 0, state = 0, truth = false, on = false, open = false;
  const show = async v => { if (v === open) return; open = v; await fire(v ? 'before:start' : 'before:gone'); };
  const look = async () => { const t = rule(gui, state, LAUNCHER, CREATE, 6); if (t === truth) return; truth = t; const may = t && !(gui & LAUNCHER && state !== 6); if (may === on) return; on = may; await show(on); }; // only a change makes the client look; early.h lets us in at the list alone
  const mode = async g => { if (g & LAUNCHER && !(gui & LAUNCHER)) await show(false); gui = g; await look(); }; // the login screens begin: every clip is closed, the modules stay marked as on
  const to = async s => { state = s; await look(); if (s <= 7) await mode(gui | LAUNCHER); else if (gui & LAUNCHER) await mode(gui & ~LAUNCHER); };
  for (const s of [1, 2, 3, 4, 5]) { await to(s); if (open) check(`back: not in state ${s}, where the password may be`, false); }
  await to(6); check('back: our clip comes with the list', open); await fire('before:list'); st.l = 2; await run(700); check('back: and has the controller there', front() === '1' && seen() === 'characters'); await shot('240-list');
  await to(7); check('back: it goes with the list', !open && front() === '0'); for (const s of [8, 9, 10, 12]) await to(s); await mode(gui | CREATE); check('back: it comes for making a character', open); await fire('before:creator:start'); await run(700); check('back: and has the controller there, too', front() === '5' && seen() === 'creation, faction');
  const n = starts(); await to(15); for (const s of [4, 5]) { await to(s); check(`back: closed in state ${s}`, !open); } await fire('before:create:0'); await to(6); await mode(gui & ~CREATE); check('back: it comes again with the second list', open);
  if (open) await fire('before:list'); await run(700); check('back: started anew, and has the controller', starts() === n + 1 && front() === '1' && seen() === 'characters'); await shot('241-list-again');
  await press('cross'); check('back: the first Cross plays', last('PRESSED') === 'PRESSED m_NextButton with 1');
};
