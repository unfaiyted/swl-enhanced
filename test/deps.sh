#!/bin/bash
# What each test depends on, as a key: "ui <scene> <key>" or "wine <test> <key>", a line each. The key changes when a committed file the test uses changes, and only then. Texts (.md) never count.
# When in doubt a file belongs to all tests of its kind. usage: test/deps.sh [commit]   (from anywhere; everything must be committed)
cd "$(dirname "$0")/.." || exit 1; C=${1:-HEAD}; F=$(git ls-tree -r "$C" | awk '{t = $0; sub(/^[^\t]*/, "", t); print $1 " " $3 " 0" t}' | grep -vE '\.md$|	test/ui/(uses\.txt|near\.mjs)$'); key() { sort -u | sha1sum | cut -c1-16; }; of() { grep -E "	($1)" <<< "$F"; }
# a scene: the whole UI, the harness, and where the settings come from; of the scenes itself and those it takes something from
U=$(of 'ui/|test/ui\.sh$|src/(mapper|settings)\.h$|src/swlpad\.ini$'; of 'test/ui/' | grep -v '	test/ui/scenes/')
for f in test/ui/scenes/*.mjs; do n=$(basename "$f" .mjs); more=$(grep -oE "from '\./[a-z0-9]+\.mjs'" "$f" | sed "s/.*\///; s/'//" | paste -sd'|'); echo "ui $n $({ echo "$U"; of "test/ui/scenes/($n\.mjs${more:+|$more})\$"; [ $n != stageplay ] || of 'src/stage\.h$|tools/scenes\.txt$'; } | key)"; done
# a test of the DLL: how it is built (build.sh without its lines for the unit tests, which end up in nothing), all sources, the stand-in game with all its parts, how it is built and started; of the addons and scripts those it names
W=$(git show "$C:build.sh" | grep -v 'test/[a-z]*_test\.cpp' | sha1sum; of 'src/|third_party/|where\.sh$|test/(headless|wine)\.sh$|test/addon/'; of 'test/[^/]*$' | grep -vE '\.sh$|_test\.cpp$|	test/find|	test/unpack\.cpp$')
for t in headless menu steps light front login loginstd driverask dxfiles reload retry settings bothini chat direct place wells marks follow addons perf record stage dev shoot pointer mouse look tilt dodge autorun fresh escape rumble clicks feel looks scenes native bars typing barsmouse classicmouse desk launcher launcherextras launcherui guard crash twohooks clock logcost report reportwindow reportgame diagnose diagnoseplay findchat findwatch findini findperf findperf1 findperf2 findperf3 findtogether findbackwards finddownloads findaddon; do
  names=$(grep -oE 'addons/[a-z]+|[a-z]+\.(sh|cpp)' "test/$t.sh" | sort -u); a=$(grep '^addons/' <<< "$names" | sed 's/$/\//' | paste -sd'|'); s=$(grep -v '^addons/' <<< "$names" | sed 's/^/test\//; s/\./\\./; s/$/$/' | paste -sd'|')
  [[ $t != launcher* ]] || a='test/launch/|ui/compile\.sh$'
  case $t in diagnose|diagnoseplay|report) a="${a:+$a|}tools/(diagnose|report|swlreport\.py|swlbox\.py)\$";; esac
  case $t in stage|dev) a="$a|tools/(stage|dev|ask\.sh)\$|tools/looks/";; esac
  [ $t != shoot ] || a="$a|tools/(shoot|scenes\.txt)\$"
  case $t in findchat) a='addons/follow/';; findwatch) a='addons/perf/[a-z]*\.h$';; findini) ;; find*) a='addons/|test/find[a-z]*\.(h|cpp)$|test/findperf\.sh$';; esac; echo "wine $t $({ echo "$W"; of "test/$t\.sh\$${a:+|$a}${s:+|$s}"; } | key)"; done
