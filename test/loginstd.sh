#!/bin/bash
# The same as login.sh with the standard setting, our clip on the character list only, and with 0: our clip stays out, the d-pad way works.
CLIP=2 "$(dirname "$0")/login.sh" && CLIP=0 exec "$(dirname "$0")/login.sh"
