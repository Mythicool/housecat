# Letter box of the agents (2026-12-24)

One line for each fault in a file of another package: owner, path:line, what happens. Struck out when it is done.

- all, `tools/env.sh` `clean_log`: a test with more than 60 lines loses its RESULT line in the output and in `shots/o_<tag>.txt` ("ended with no result line, exit 0"). The whole text lies in `shots/gd_<tag>.log`, or set `LINES_MAX=300`. (P2)
