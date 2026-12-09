# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/)
and this project adheres to [Semantic Versioning](https://semver.org/).

## [2.1.117] - 2026-12-09

### Bug fixes

- make the hook scripts clean under shellcheck 0.12.0 (#1766)

### CI

- move to the dev container images (temporary) (#1767)

### Documentation

- drop mypy from the standards example (#1764)

### Features

- produce and keep visuals by default (#1729)
- regenerate the task graph in the draft (#1730)

## [2.1.116] - 2026-12-08

### Bug fixes

- deny writes to a worktree's own .git in the write guard (#1741)
- harden the fallback command matchers (#1698) (#1744)

### CI

- drop the run-codeql false input from the security job (#1738)

### Chores

- sync the managed files with the released templates (#1759)

### Documentation

- sweep the docs for the superpowers-adoption epic (#1689) (#1725)
- document how a repo's own CLAUDE.md reaches agents (#1727)
- add the Mermaid fence and the pinned runtime override (#1733)
- rename the old plugin name in repository-standards (#1734)
- require the Agent tool where skills dispatch sub-agents (#1739)
- relay the time of the human's answer with each ruling (#1691)
- find watchdog transcripts without assuming HOME (#1625)
- state how a blocked round's scratch copy is removed (#1703) (#1743)
- accept a hand-dispatched ops run for check 2 (#1746)
- prompt a session reset after each review round (#1735)
- end by handing the human back to epic-implement (#1737)
- run the writer ledger commands in the worktree (#1748)
- require a release group for co-shipped same-repo code tasks (#1612) (#1750)
- allow ad hoc commits to a local repository (#1751)
- define the live-change mode (#1752)
- dispatch live-change tasks to the owner (#1753)

### Features

- show the token count in agent rows and keep a working run off done (#1742)
- sync security records when a validation or deployment task closes (#1745)

## [2.1.115] - 2026-12-04

### Bug fixes

- refuse an operations epic in epic-implement and epic-rebase (#1669)
- run vrg-trusted-authors drift in the hoshin daily review (#1628)

### Features

- name the repo in the batch task-run description forms (#1705)
- judge changes against repo_steering (#1648) (#1716)
- append the task repo's steering to task-run and writer prompts (#1718)
- use vrg-design-round for the round scratch copy and the orphan check in epic-create (#1627)

### Refactoring

- move the batch, open-PR fix and resume sections into reference files (#1710)
- move the resume, watchdog, handoff and adhoc sections into reference files (#1714)
- move the per-mode sections into reference files (#1686) (#1715)
- move fixture-run's learned conditions and templates into reference files (#1719)
- move pr-repair's resume and repair detail into reference files (#1720)

## [2.1.114] - 2026-12-04

### Bug fixes

- rebuild the frontmatter check on yq and quote every skill description (#1696)

### Documentation

- add the Superpowers usage policy and point the skills-architecture description guidance at it (#1694)
- rewrite the epic and issue skill descriptions to say when to use them (#1680) (#1699)
- rewrite the remaining skill descriptions to say when to use them (#1700)

### Refactoring

- move conditional issue-implement detail into reference files (#1697)
- move the agent tools and model checks onto the parsed frontmatter (#1701)
- move the design review rounds and operational tasks into reference files (#1704)

## [2.1.113] - 2026-12-04

### Bug fixes

- rebase a security epic under the public-wording rule instead of refusing it (#1664)

### Chores

- sync the managed files with the released templates (#1665)

### Documentation

- name epic-rebase beside the epic lifecycle (#1656)
- list issue-coordinated-release among the task-run skills and quote its hand-off refs (#1658)
- bind issue-coordinated-release to the create-issues rule (#1659)
- name issue-coordinated-release in the operational state-directory row (#1661)
- rename the plugin site to Vergil Claude plugin (#1662)
- describe the operations mode and the hoshin hand-off (#1670)

### Features

- add the operations review mode (#1666)
- read the chorei open ops queue from vrg-queue operations (#1667)
- state the session labels in epic-create, epic-implement and epic-retrospective (#1671)
- run the transcript sweep in hoshin start (#1672)

## [2.1.112] - 2026-12-03

### Chores

- sync the managed files with the released templates (#1643)

### Documentation

- state the full security-fix exception scope (#1641) (#1642)
- note that epic-rebase may rewrite the plan in place (#1644)

### Features

- add the epic-rebase skill and the tracking-issue doctrine (#1645)

## [2.1.111] - 2026-12-02

### Documentation

- name vrg-security-record show in epic-review, epic-create and issue-implement (#1637)

## [2.1.110] - 2026-12-01

### Documentation

- describe triage tiers, tally and design-source guard (#1610) (#1624)
- use the repeatable --issue in the batch check 5 prose (#1587)
- leave the Branch as reviewed line to the close tool (#1588)
- say when rerunning a failed job is the reconciliation (#1598)
- report security records opened and closed since the last entry (#1523) (#1629)
- check plugin reloads with vrg-plugin-loaded in issue-deploy (#1470) (#1630)
- hold coordinated-release tasks at report-ready and dispatch their run skill (#1453) (#1631)
- plan and file coordinated release tasks (#1454)
- list owned repos in the daily review (#1455)

### Features

- add the issue-coordinated-release run skill (#1632)

## [2.1.109] - 2026-12-01

### Documentation

- settle non-review items by ruling lines and records (#1605)
- triage writer notes in the driver and the task runner (#1606)
- widen the reviewer's scope to the design sources and post Tier C items (#1607)
- gate, plan evolution and triage roll-up for tiered task-run triage (#1608)

## [2.1.108] - 2026-11-29

### Bug fixes

- broaden the agent-merge hook's matching (#1583)
- deny a write inside a git directory in the worktree write guard (#1584)
- post the round comment before deleting the scratch copy and detect a committed round with no comment (#1595)

### Documentation

- name chain drift in three more vrg-epic-audit exit-1 passages (#1416)
- name the batch marker in the issue-implement directory bullet (#1429)
- post a refreshed brief when a Tool: none yet check changes (#1424)
- find each repo's latest scheduled Ops run without the filtered run list (#1522)
- use vrg-writer-ledger and vrg-non-review-item in the writer and watch skills (#1582)
- read a diff split into diff_parts (#1589)
- a batch record covers its own commit; the gate chains the order (#1590)
- bring the site docs up to the model-tiering epic (#1591)
- report leading prose in the step comment (#1592)
- name the batch marker in the only-your-own-files exception (#1596)
- reword the remaining watcher framing around pr-repair (#1597)

### Features

- accept letter-prefixed task IDs and doc-review in the row label (#1593)

### Refactoring

- rename the pr-watch skill to pr-repair (#1575) (#1594)

## [2.1.107] - 2026-11-29

### Bug fixes

- keep a run's long gates in the foreground (#1532)
- write the ledger line first and give every non-review item an ID (#1548)
- keep a task run's shell in the main clone (#1569)

### Documentation

- name the run watchdog's transcript layout and the unknown-layout failure (#1568)
- say how the watchdog finds the runner ID and project directory (#1572)
- create the design-review state directory with vrg-state-dir (#1574)

### Features

- add a run watchdog for a stalled dispatched run (#1565)

## [2.1.106] - 2026-11-29

### Bug fixes

- turn on the reload-plugins reminder (#1550)
- run vrg-submit-pr in a subshell so the shell keeps its exit status (#1557)
- draft a scope change when a ruling changes the prescribed approach (#1559)

### Build

- markdownlint the skill files through [markdownlint].paths (#1549)

### Documentation

- end the one-release acceptance of the old Diff read form (#1547)
- align batch-stop, rules and record-scope wording (#1553)
- say vrg-ruling respond marks open-request.json (#1554)
- create the hoshin and design-review state directories with vrg-state-dir (#1555)

## [2.1.105] - 2026-11-28

### Bug fixes

- make the writer and task runner finish their background work before replying (#1533)
- make the writer's fixup and note rules mechanical (#1536)
- abort and account for commits on a driver rebase (#1537)
- name vrg-issue-read --pr for the post-merge comment check (#1541)

### Documentation

- note the release order for a paired protocol change (#1531)
- state that the adhoc mode's gate has no reset recommendation (#1370) (#1539)

### Features

- add a Reset points section to every epic-create plan, checked in plan pushback and alignment (#1368)
- recommend /clear resets at recorded gates and record each batch's rationale at dispatch (#1369)

## [2.1.104] - 2026-11-28

### Bug fixes

- resolve GHSA-8mqc-j6w7-2fxp and GHSA-94p8-hq6c-5r6h (#1513)
- judge a marked fix commit against the fix it was meant to make (#1516)
- diagnose a stale agent definition mid-session and state the compatibility rule (#1520)
- accept the Read phantom line in the coverage check (#1515) (#1524)

### Documentation

- state how an unbatch starts each issue and removes the batch worktree (#1503)
- drop the --base instruction for a batch member's review (#1504)

### Features

- handle the release lock's exit 7 and the wait flag in the submit skills (#1521)

## [2.1.103] - 2026-11-28

### Bug fixes

- count the merge reviewer's diff lines as wc -l does (#1506)

## [2.1.102] - 2026-11-28

### Bug fixes

- keep the implementer inside the change it is given (#1485)
- create the writer-commits ledger directory at mode 700 (#1486) (#1487)
- run vrg-finalize-pr from the main clone (#1481)
- stop writer notes beyond the issue at the non-review gate (#1482)
- name the commit a fold landed in, from tool output, in task reports (#1484)
- create the screen terms directory at mode 700 (#1490) (#1494)
- make the merge reviewer's reply shape unmissable (#1495)

### Documentation

- dispatch release groups as batches (#1493)
- batch by release group in issue-implement and pr-watch (#1496)
- list the hoshin state directory in section 1.5 (#1499)

### Features

- a review that did not read the whole diff cannot close eligible (#1489)
- plan release groups and record them in file-tasks (#1445) (#1492)

## [2.1.101] - 2026-11-28

### Bug fixes

- refuse a task run worded outside the task-run forms (#1468)
- narrow the task-dispatch guard's issue-reference rule (#1472)
- refuse any off-form vergil:task-runner dispatch description (#1473)

### Documentation

- pick a rollback dependency that can actually move back (#1465)
- count a hand-run config-sync PR in the validation recipe (#1474)
- catch driver-written tracked changes before merge review (#1476)

### Features

- refuse a per-invocation model on a first-try implementer dispatch (#1467)

## [2.1.100] - 2026-11-28

### Chores

- sync the managed files with the released templates (#1459)

### Documentation

- re-run the watch on held by release (#1457)
- re-review after a batch rewrite and a clean rebase before handoff (#1458)

## [2.1.99] - 2026-11-27

### Documentation

- name each dispatched task and its issues in the Agent description (#1425)
- say the rebase section's plain push covers a branch with no PR yet (#1428)
- hand every tracked-file change to the implementer writer (#1439)
- route merge-review's fix step and pr-watch's fixes through the writer under an issue-implement driver (#1447)
- name the model of every other helper dispatch, and pin design-review delegates to Opus (#1448)

### Features

- add the task-runner and implementer agents, the agent model guard and the model map (#1438)
- refuse task runs not dispatched as vergil:task-runner, and dispatch every task run as one in epic-implement (#1440)

### Refactoring

- retire the protected-branch commit hook (#1426)

## [2.1.98] - 2026-11-27

### Bug fixes

- share the gh api call matchers between the pull-request hooks (#1419)

### Chores

- sync the managed files with the released templates (#1399)
- declare the published docs site in vergil.toml (#1390)

### Documentation

- describe chained epics and the closed-proxy refusal in three skills (#1411)
- give the documentation task a scope body at bootstrap (#1412)
- name chain items and chain drift for vrg-epic-audit --epic in four more passages (#1415)
- keep a child with open blockers off the runnable frontier (#1388)
- file follow-on operational tasks with their sections, not empty scaffolds (#1389)
- say that an operational close refuses without a trusted Outcome: SUCCESS comment (#1394)
- hand human-run steps as separate copy-paste blocks, without the ! prefix (#1403)
- push fixes to an open PR with vrg-submit-pr --push (#1418)

### Features

- name exact plugin and tooling versions when validating a plugin release (#1413)

## [2.1.97] - 2026-11-25

### Bug fixes

- screen every reviewer reply for security content before posting it
- write security details on resume after the screen

### Documentation

- file operational tasks runnable, with their sections in a --body-file (#1125)
- order overlapping fixture runs, a run under way first, then by filing (#1258)
- create the operational state directory with vrg-state-dir (#1315)
- refuse an ops issue at Preflight, not only at report-ready (#1340)
- define what a human-gated release covers, so plans stop scheduling redundant installs (#1391)

### Features

- label each subagent's agent-panel row with its task and issues (#1393)
- read a task's epic and kind with vrg-epic-parent, so a task in a chained epic is judged by its epic (#1395)

## [2.1.96] - 2026-11-25

### Documentation

- the hoshin run submits its own logbook PR (#1381)

## [2.1.95] - 2026-11-25

### Documentation

- describe the agent-submitted PR boundary across the plugin docs (#1375)
- say that a closed proxy is refused, not reopened, and that the agent stops for the human (#1376)

## [2.1.94] - 2026-11-24

### Chores

- sync the managed files with the released templates (#1362)

### Documentation

- update the ready-to-start conditions from the six fixture runs (#1364)

## [2.1.93] - 2026-11-24

### Features

- the implementer owns the PR to merge (#1357)
- agents submit epic and fixture PRs (#1358)

## [2.1.92] - 2026-11-24

### Documentation

- treat an empty state directory as absent at a session's first round (#1353)

## [2.1.91] - 2026-11-24

### Documentation

- name the release's runs in the validation scaffold's precondition (#1331)
- say the daily review reads the operations queue (#1339)
- record the security-run answer, a no included, and read it back on resume (#1341)
- add the plan's Blocked-by refs when keying an existing task (#1342)
- key a convention-titled bookend without asking (#1343)
- say which parts of the brainstorming skill's ending apply in the brainstorm stage (#1344)
- state the documentation-review bookend's title when filing it (#1348)

### Features

- the daily agent audit (#1338)

## [2.1.90] - 2026-11-24

### Documentation

- describe the checkpointed, restartable epic-create in the skill and site docs (#1325)

### Features

- remove the protected-change approval (#1327)

## [2.1.89] - 2026-11-24

### Documentation

- require an ops run after the release when the change touches ops workflows (#1302)
- name the release runs to check instead of the runs the tag started (#1303)
- say when a human-run step may be recorded without pasted output (#1304)

### Features

- restructure epic-create into checkpointed stages (#1319)
- key filed tasks, reconcile skew and adopt in-flight runs (#1320)
- abandon a bootstrapped skeleton before deferring or dropping a planning item (#1321)

## [2.1.88] - 2026-11-24

### Bug fixes

- point agents at vrg-submit-pr (#1298)

### CI

- pass the App secrets to the shared docs workflows (#1294)
- read the automation App secrets from the automation environment (#1311)

### Chores

- sync the managed files with the released templates (#1310)

### Documentation

- point the doctrine and docs to vrg-issue-read (#1300)
- fix the markdownlint errors in the scorecard snapshots (#1301)
- file human-identity steps as human-run in operational tasks (#1288)

### Features

- read the agent audit as a security signal (#1299)
- records, protected-change approvals and exemptions (#1306)
- docs and logbook PRs run merge review (#1312)

## [2.1.87] - 2026-11-23

### Bug fixes

- create the operational state directory at mode 700 before every write (#1265)
- make the stale-plugin hook warn and carry on instead of stopping the agent (#1260)

### Documentation

- drop the opened-to-closed span from §0 now that the header has a Span table (#1287)
- read failures from the operations queue in the daily review (#1289)

## [2.1.86] - 2026-11-23

### Bug fixes

- confirm the capture with vrg-merge-review-check instead of shasum (#1134)
- fix logbook PRs like any other, skipping merge review for them (#1277) (#1279)
- read task bodies and comments through vrg-issue-read (#1281)
- read queue and planning content through vrg-issue-read (#1242)

### Documentation

- ask no confirmation for an absent state directory in a session's first round (#1119)
- mention the ad-hoc to planning route now that vrg-intake-route allows it (#1133)
- put agent-refused deploy steps under Human-run steps (#1177)
- run the TypeScript rollback's npm commands in the container (#1186)
- render the header's Span as a table of windows with readable dates and elapsed time (#1257)
- remove the private-home branches from the epic skills (#1276)
- treat an epic drift exit of 1 as an audit problem (#1280)

### Features

- review the outsider report and the configuration audit each morning (#1243)

## [2.1.85] - 2026-11-23

### CI

- stop granting actions: read to the security job (#1254)

### Documentation

- describe always-finalizing submit and the release-record check (#1252)
- say vrg-submit-pr always finalizes in four remaining places (#1253)
- keep a security failure's effect and onset, and the kind of finding, out of public entries (#1268)
- name no cause in rule 4's example and list the real examples in the reference table (#1269)

### Features

- report every repo by name (#1249)

## [2.1.84] - 2026-11-22

### Documentation

- describe proxy epics in the epic-implement, epic-retrospective and issue-implement docs (#1231)
- name the derived category label in the epic-create skill (#1235)
- read release evidence with vrg-release-record check (#1245)

### Features

- push a fix whose only merge-review stop was a ruling that left the branch as reviewed (#1237)

## [2.1.83] - 2026-11-20

### Refactoring

- retire the Logbook: title skip now that logbook tasks have their own epic (#1226)

## [2.1.82] - 2026-11-20

### CI

- pass the automation App secrets to the release (#1193)

### Documentation

- check release contents with git ancestry in deployment tasks (#1221)
- let the agent run pr-watch on a PR the human reports did not merge (#1222)

### Features

- file and read logbook tasks under the hoshin epic (#1217)
- drive proxy tasks from the primary epic (#1218)
- take a proxy task's design sources from its primary (#1219)
- place cross-org work under proxy epics (#1220)

## [2.1.81] - 2026-11-19

### Features

- hand advisories on with retarget --from (#1189)

## [2.1.80] - 2026-11-19

### Features

- check for a security run at step 0 and gate its first publication on the human (#1181)
- turn on the TypeScript dependency rollback (#1182)

## [2.1.79] - 2026-11-18

### Features

- add the hoshin skill's run procedure, calendar, logbook and security rules (#1172)
- add the checklists and checks for each review level (#1173)

## [2.1.78] - 2026-11-18

### Documentation

- handle check_cancelled and failed: cancelled by re-running the cancelled checks (#1161)

### Features

- check the TypeScript audit on develop before a change; allow a dated exception (#1162)
- ask the human before filing an audit-exception tracking issue (#1165)

## [2.1.77] - 2026-11-18

### Documentation

- describe merge-review's open-PR entry and the auto-merge submit and finalize flow (#1154)
- close the planning issue from the docs PR; file tasks before handoff (#1155)

## [2.1.76] - 2026-11-18

### Bug fixes

- wait on vrg-pr-await in the background so a long CI run is not cut off (#1148)

### Documentation

- describe submit-time auto-merge in skills and the agent-merge hook (#1145)

### Features

- watch PRs that auto-merge (#1143)
- warn when a vergil skill is served from a stale plugin version (#1144)
- wait on vrg-pr-await's merge contract: exit 0 merged, exit 1 cannot merge (#1146)

## [2.1.75] - 2026-11-17

### Documentation

- say that a one-off clears an item's epic size (#1114)
- close a task only after its result comment has posted (#1115)
- add the managed-files-in-sync learned condition (#1116)
- seed a CD-build validation when an epic needs fresh dev images (#1126)
- tell the review delegate to fetch nothing in its reality check (#1118)
- require one fresh invocation per acceptance check (#1124)
- say how to check that a release tag contains a merge (#1128)
- forbid a code fence around the reviewer's reply (#1130)

### Features

- review a fix to an open PR as a whole branch (#1127)
- judge each batch PR commit against its own issue's scope (#1135)

## [2.1.74] - 2026-11-16

### Features

- add the TypeScript fixtures and per-gap known-gap records (#1107)
- retire the Rust known gaps and turn on the Rust dependency rollback (#1108)
- size planning items in epic-review and read vrg-queue exit 2 (#1109)

## [2.1.73] - 2026-11-16

### Bug fixes

- remove the batch worktree when an extraction leaves it with no work (#1098)
- read the reviewer's reply from the captured result, never the escaped completion notice (#1099)

### Chores

- sync the managed files with the released templates (#1096)

### Documentation

- document fixture-run seeding, hook script modes and validate-custom's checks (#1095)
- add an accept ruling word for a proposal adopted as written (#1097)

## [2.1.72] - 2026-11-15

### Documentation

- present deploy tasks waiting on human-run steps at the gate (#1076)
- record documentation left for the sweep on the epic's documentation-review bookend (#1008)
- name repo-config update over apply and the retired sync tools (#1086)
- stop saying auto-merge is disabled fleet-wide (#1087)
- narrow the Rust evidence-bundle known gap to the quality gate (#1089)

## [2.1.71] - 2026-11-14

### Bug fixes

- warn only on bare container-tool calls and drop the host-tool deny (#1078)

### Documentation

- document closing a documentation review that changes nothing (#998)
- name --repo in the queue refusal for a self-homed private repo (#1055)

### Features

- hand human-identity deploy steps to the human, then verify them (#1077)

## [2.1.70] - 2026-11-14

### CI

- move the nightly ops cron to the 01:xx UTC hour (#1068)

### Documentation

- state exactly what a check's fix_status covers (#1072)

### Features

- capture the reviewer's reply byte for byte and publish it in the step comment (#1070)
- fail when a hook script is not executable (#1071)

## [2.1.69] - 2026-11-14

### Chores

- sync the managed files with the released templates (#1060)

### Documentation

- count epic-review among the epic-* skills in the lifecycle note (#1059)

### Features

- fixture-run recipe and the epic-create seeding rule (#1061)

## [2.1.68] - 2026-11-13

### Features

- add the adhoc mode (#1054)

## [2.1.67] - 2026-11-13

### Features

- add epic-review and retire the three queue review skills (#1048)

## [2.1.66] - 2026-11-12

### Documentation

- seed the retrospective bookend with --kind retrospective (#997) (#1029)
- describe batch support in the skills index and README (#1031)
- add the batch-stop choices to the ruling words (#1032)

## [2.1.65] - 2026-11-12

### Features

- batch independent ready tasks and resume batches (#1021)
- resume the last issue of a collapsed batch from the batch worktree (#1023)

## [2.1.64] - 2026-11-12

### Build

- set [publish].release = true so the plugin can be released (#1017)

### Chores

- sync the managed .claude/settings.json (#1004)

### Features

- review one issue of a batch against the previous issue's commit (#1010) (#1013)
- fold fixups into the owning issue's commit on a batch PR (#1014)
- accept a list of issues and implement them as one batch PR (#1015)

## [2.1.63] - 2026-11-09

### Chores

- shellcheck every shell file and sync the hook guard shim (#994)
- drop the Java and Ruby test commands from the deprecation-warning hook (#996)

## [2.1.62] - 2026-11-08

### Bug fixes

- stop writing the issue body and epic tasks for the request builder (#984)
- draft a scope change when a deferred-review one-off revival changes scope (#985)
- clear the shellcheck findings in hooks/ (#989)

## [2.1.61] - 2026-11-07

### Bug fixes

- make the non-review gate hard to skip (#973)
- make the report format match the checks (#975)
- draft scope changes for vrg-scope-change instead of posting them as the agent (#977)

### Documentation

- record agentic-review as dropped and mark unused paad skills considered, not integrated (#972)

### Features

- pass the human's issue comments to the reviewer as scope amendments (#976)

## [2.1.60] - 2026-11-07

### Bug fixes

- undo a bad rebase with commands vrg-git allows (#943)
- use GitHub's double-hyphen anchor for the execution-doctrine link (#946)
- harden path resolution in the audit write guard (#955)
- remove the retired standards-and-conventions check (#961)

### Documentation

- drop the manual force-push for a re-report after unfreeze (#941)
- state the append-only plan-evolution rule (#944)
- retire starting-work-on-an-issue.md in favour of issue-implement (#947)
- name the human spec review in the short pipeline chains (#948)
- retire docs/standards-and-conventions.md (#950)
- name the vergil-tooling CLIs vrg-* instead of st-* (#951)
- record decisions for agentic-a11y, vibe, makefile and paad-help (#952)
- split a task too big for one PR into lettered sub-tasks (#953)
- ask the human to undo a completed rebase instead of switch -C (#956)
- compare vrg-whoami --mode in the shell in skill preflights (#959)
- check the epic body against the spec and plan whenever they change (#960)
- ask the human to restore a moved branch after a failed round check (#962)
- leave deleting the private directory to issue-implement (#963)

### Features

- merge-reviewer agent, read-only (#933)
- start brainstorming from inherited design docs (#940)
- merge-review skill (#942)
- run merge-review from issue-implement and resume through epic-implement (#958)

### Refactoring

- remove the migrate-repo skill and a stale host tool entry (#932)

## [2.1.59] - 2026-11-05

### Documentation

- install paad from the fork's develop branch (#924)

## [2.1.58] - 2026-11-04

### Features

- remove the agentic-review gate (#920)

## [2.1.57] - 2026-11-03

### Documentation

- drop the paad version check (#911)

### Features

- epic-create and epic-retrospective keep the epic Documents section current (#912)

## [2.1.56] - 2026-11-02

### Documentation

- sweep the docs for paad unattended mode (#892)

### Features

- allow Write and Edit anywhere in the main clone's ignored build/ (#896)

## [2.1.55] - 2026-11-02

### Documentation

- require paad-delegate for every review round and remove the fallback path (#885)
- check the counts line against the findings and decode the notice's entities (#887)
- list and count the security discard lines in the delegate result (#888)

## [2.1.54] - 2026-11-02

### Documentation

- add the paad-delegate path, with today's path as fallback (#878)

## [2.1.53] - 2026-11-01

### Documentation

- warn that changing an existing marketplace ref needs the switching procedure (#871)
- cover picking up a release or a v2.1 rollback in Update and Verify (#872)
- sweep plugin-distribution docs for the v2.1 tag, rollback and verified refresh (#873)

### Features

- creating an issue needs the human's approval (#870)

## [2.1.52] - 2026-10-31

### Bug fixes

- state directories and their guards for the review gate (#859)
- mode 2 findings that need the human pause the round, and every fix is reviewed (#862)

### Documentation

- show the design-review rounds in the epic-create skills row (#822)
- record child F's decisions on the remaining paad skills (#826)
- sync the template's build/ exception line (#855)
- consumers follow the floating v2.1 tag (#863)

## [2.1.51] - 2026-10-29

### Documentation

- move the marketplace definition to user-level settings (#810)
- make the mode 1 reviewer's security failure signal unambiguous (#815)
- brief the brainstorm from the planning issue and never skip it implicitly (#816)

## [2.1.50] - 2026-10-28

### Documentation

- doctrine section 3 for agentic review in issue-implement, and the paad policy to match (#803)

### Features

- sweep the epic for review findings that were never tracked (#804)
- add the agentic-review gate, and list paused and split-out tasks in epic-implement (#805)

## [2.1.49] - 2026-10-28

### Features

- human-gated design-review rounds (mode 1) (#799)

## [2.1.48] - 2026-10-28

### Chores

- sync the vergil-managed .gitignore block (#794)

### Documentation

- add the paad review doctrine (common core and mode 1) (#795)

## [2.1.47] - 2026-10-28

### Documentation

- drop the parenthesised plural in the operational-task diagram (#785)
- steering and settings sweep (epic 558) (#788)
- file follow-ups immediately instead of carrying them in context (#789)

## [2.1.46] - 2026-10-28

### Bug fixes

- fail closed when a hook script can't parse its input (#777)

### Documentation

- say the task or tasks that fix it in the advisory handoff (#775)

## [2.1.45] - 2026-10-27

### Features

- remove the deprecated memory-init, memory-audit and handoff skills (#769)
- add the steering-audit skill (#770)

## [2.1.44] - 2026-10-27

### Documentation

- list the queue skills and deferred entry points in the README and catalogue (#749)
- note the epic-create security advisory handoff in the catalogue (#751)
- quote the corrected planning hold note in step 10 (#765)

### Features

- hand off every security advisory at step 9 (#757)

## [2.1.43] - 2026-10-26

### Chores

- sync the vergil-managed .gitignore block (#742)

### Documentation

- name vergil:handoff with its prefix and note paad:handoff (#744)

### Features

- hand a security planning issue's advisory to its fix tasks (#740)

## [2.1.42] - 2026-10-26

### Documentation

- note that validate-custom runs in PR CI as quality / custom (#726)
- add paad usage policy and deviations register (#736)

### Features

- route deferrals to the deferred queue in intake-review, epic-create and issue-implement (#733)
- add the deferred-review skill (#734)
- add planning-review skill to pick what to plan next (#735)

## [2.1.41] - 2026-10-25

### Bug fixes

- enumerate the DoD gate with vrg-epic-audit and stop on failed output (#718)
- stop matching vrg-commit in block-protected-branch-work (#719)

### Chores

- stop tracking generated changelog/releases docs (#720)

## [2.1.40] - 2026-10-25

### Chores

- sync the vergil-managed .gitignore block (#711)

### Documentation

- document that report-ready publishes the branch (#714)

### Features

- refuse epic/archive issues in preflight (#713)

## [2.1.39] - 2026-10-23

### Bug fixes

- emit required docs / docs check via reusable ci-docs.yml (#679)

### Chores

- reconcile .gitignore to baseline + add ops.yml (#684) (#685)
- sync .gitignore to the canonical baseline (#687)
- sync the vergil-managed .gitignore block (#689)
- turn off Claude Code co-author attribution (#698)
- add the report-only dependabot.yml (#702)

### Documentation

- complete the site skills catalogue (#676)
- identify the retrospective task by label, not title (#680)
- clarify PR batching is per-repository (#681)
- capture subagent sandbox-bypass finding as a report (#682)
- capture OpenSSF Scorecard as dated snapshot docs (#683)
- drop stale v2.1 Transition note (#693)
- repoint links off the deleted git-hooks-and-validation page (#700)

### Features

- replace triage skills with intake-capture and intake-review; track epic-create through planning issues (#704)

### Refactoring

- drop the hardcoded matrix inputs from ci.yml (#691)

## [2.1.38] - 2026-07-25

### Documentation

- add epic-create/epic-retrospective to the catalogue; retrospective as terminal gate (#669)

## [2.1.37] - 2026-07-25

### Documentation

- route closing bookends through the retrospective terminal gate (#665)

## [2.1.36] - 2026-07-24

### Bug fixes

- drop secrets: inherit from cd.yml (no publish, needs no secrets) (#657)

### Features

- add terminal finishing skill for the epic lifecycle (#661)

## [2.1.35] - 2026-07-15

### Documentation

- retire issue-localize and reconcile the cloud-boundary contract (#651)

## [2.1.34] - 2026-07-14

### Bug fixes

- grant actions:read so CD starts with cd-release@v2.1 (#645)

### Documentation

- reflect epic-implement skill and Trusted Execution doctrine in site docs (#639)
- docs-review bookend spans repos, spawns per-repo tasks (#642)
- encode the post-report-ready freeze contract in workflow skills (#646)

## [2.1.33] - 2026-07-10

### Documentation

- reverse oversight doctrine — encourage sub-agents, trust and escalate (#632)
- reverse oversight doctrine — encourage sub-agents, trust and escalate (#633)
- reverse oversight doctrine in issue-validate/issue-deploy; keep never-fabricate (#634)
- state Front-Loaded Judgment, Trusted Execution as canonical invariant (#635)

### Features

- add epic-implement driver skill (#631)

## [2.1.32] - 2026-07-09

### Documentation

- teach epic-create/migrate-repo the resolved epic home (#621)

## [2.1.31] - 2026-07-09

### Features

- add skill to reconstruct a remote branch's submit-ready state locally (#617)

## [2.1.30] - 2026-07-09

### Documentation

- state same-repo placement law; file doc-review bookend in member repo (#613)

## [2.1.29] - 2026-07-09

### Documentation

- extract shared operational lifecycle; record SUCCESS (#602)
- generalize doctrine to operational tasks (+ deployment) (#604)
- redirect deployment issues to issue-deploy; discover deploy needs (#607)

### Features

- add the issue-deploy skill (#603)

## [2.1.28] - 2026-07-08

### Documentation

- add post-merge validation doctrine (#592)
- discover/create validation follow-ons + redirect (#593)

### Features

- add issue-validate skill (#594)

## [2.1.27] - 2026-07-05

### Features

- align migrate-repo to the ad-hoc model in .github (#576) (#585)

## [2.1.26] - 2026-07-04

### Features

- route intake to .github with --kind (triage-capture, memory-audit) (#575) (#581)

## [2.1.25] - 2026-07-04

### CI

- add on: issues.closed caller for event-driven epic rollup (#571)

### Chores

- relicense to MIT (#573)

### Features

- make epic-create the orchestrating outer workflow (#574) (#577)

## [2.1.24] - 2026-07-01

### Bug fixes

- update issue-create references to the new vrg-* creation commands (#567)

### Documentation

- document the single released-channel distribution model (#45) (#563)
- fix stale install config + namespace; single-channel model (#45) (#564)

## [2.1.23] - 2026-06-30

### Documentation

- capture the plan-evolution-addendum convention (#40) (#557)

## [2.1.22] - 2026-06-30

### Chores

- point plugin marketplace at main (single released channel, #45) (#552)

## [2.1.21] - 2026-06-30

### Features

- epic-create — promote a brainstormed spec into a finite epic (#547)

## [2.1.20] - 2026-06-29

### Features

- migrate-repo — enrich retro-epics from existing specs (current-work, reference-only) (#542)

## [2.1.19] - 2026-06-29

### Features

- migrate-repo — guided backlog migration into the epic/task framework (#535)

## [2.1.18] - 2026-06-29

### Features

- triage intake — capture + review skills (#530)

## [2.1.17] - 2026-06-29

### Documentation

- epic/task convention on-ramp + linkage/namespace fixes (#525)

## [2.1.15] - 2026-06-25

### Refactoring

- simplify pr-watch to USER-only (#517)

## [2.1.14] - 2026-06-25

### Refactoring

- collapse issue-implement to run-and-done; remove issue-audit (#512)

## [2.1.13] - 2026-06-25

### Documentation

- update live references to vergil-containers (#506) (#507)

## [2.1.12] - 2026-06-18

### Chores

- pin own marketplace ref to develop for release compliance (#501) (#502)

### Documentation

- state that vrg-pr-workflow / vrg-pr-await are blocking request-reply calls (#499) (#500)

## [2.1.11] - 2026-06-12

### Chores

- convert consumer-refresh from slash commands to CLI (#495)

## [2.1.10] - 2026-06-12

### Documentation

- rewrite skill descriptions to lead with invocation triggers (#489) (#490)

## [2.1.9] - 2026-06-11

### Documentation

- document base-branch conflict resolution in issue-implement (#481) (#485)

## [2.1.8] - 2026-06-11

### Chores

- re-trigger CI to pick up PR body issue linkage
- remove legacy implement/audit skills; keep only the issue-* pair (#479) (#480)

### Release

- 2.1.7 (#477)

## [2.1.7] - 2026-06-10

### Documentation

- default issue-implement to no-audit; make audit opt-in (#474) (#475)

## [2.1.6] - 2026-06-09

### Documentation

- add dual-agent audit test kit design (vergil-tooling#1563) (#468)
- add dual-agent audit test runbook (vergil-tooling#1563) (#470)

### Features

- sequential handshake: issue-audit takes a worktree path; transparent loops (vergil-tooling#1572) (#469)

## [2.1.5] - 2026-06-08

### Features

- add issue-implement and issue-audit oracle-loop skills (#464)

## [2.1.4] - 2026-06-08

### Bug fixes

- grant actions: read to the security job (#457)

### Documentation

- clarify pr-template fields and supported YAML (#459)

## [2.1.3] - 2026-06-05

### Bug fixes

- match raw-git-commit fallback against quote-stripped text
- match pr-create tool-name predicates against stripped text
- match agent-merge tool-name predicates against stripped text
- match host-container-split loops against stripped text
- match deprecation test-command predicate against stripped text
- match protected-branch gating predicate against stripped text
- anchor autoclose-linkage tool predicate on stripped text
- match contents-api invocation detection against stripped text
- match associative-array predicate against stripped text

### Build

- wire hook test suites into vrg-validate via validate-custom

### Documentation

- add command-matcher quoting design (#450)
- fold pushback resolutions into command-matcher quoting design
- verify canonical vectors empirically; correct table verdicts
- add #450 matcher-quoting implementation plan
- document quote-stripped command matching
- link the filed vergil-tooling sub-issue in the matcher spec

### Features

- add shared quote-stripping helper for command matchers

### Testing

- add failing stripper tests for command matchers
- add failing matcher tests encoding the canonical case table

## [2.1.2] - 2026-06-05

### Bug fixes

- restore host-container guard after vrg-container-run rename
- simplify block-agent-merge to unconditional deny
- reword autoclose-linkage rationale for the 2.1 workflow
- contents-api deny message: template handoff, human submits
- host tool list: drop vrg-finalize-repo, add 2.1 tools

### Chores

- migrate vergil pin and workflow refs to v2.1
- gitignore agent workspace, build output, local settings

### Documentation

- fix stale tool names and missing chore branch type
- add hooks/2.1 workflow reconciliation design
- fold pushback resolutions into hooks/2.1 reconciliation design
- record filed companion issue numbers in appendix A
- add #441 drift-repair implementation plan
- repoint teardown to vrg-finalize-pr; document live hooks; mark lifecycles superseded
- add #442 audit write-guard implementation plan
- document guard-audit-writes
- repository-standards: issues close via human finalization

### Features

- add AUDIT identity write-guard
- register guard-audit-writes for Write/Edit/NotebookEdit

### Refactoring

- retire remind-finalize hook

### Testing

- add failing table-driven tests for the audit write-guard

## [2.1.1] - 2026-06-04

### Bug fixes

- track latest main release via relative-path plugin source

## [2.1.0] - 2026-06-04

### Bug fixes

- fix MD012 in site skills catalog after dependency-update removal

### Documentation

- add 2.1 workflow and skill rationalization design
- fold pushback resolutions into 2.1 design
- add #427 plugin skill rationalization implementation plan
- define .vergil/audit-feedback.yml channel format
- reconcile deprecation-triage and handoff with the 2.1 model

### Features

- add implement skill (USER local loop)
- add audit skill (AUDIT local loop)
- add pr-watch skill (post-PR loop)

### Refactoring

- retire pr-workflow skill; repoint active refs to the 2.1 model
- retire dependency-update skill (mechanized in vergil-tooling)

## [2.0.16] - 2026-05-28

### Chores

- revert container-prefix dev workaround

## [2.0.13] - 2026-05-28

### Chores

- bump to 2.0.12, skip failed 2.0.11
- switch CI/CD container prefix from prod to dev
- force CI re-resolution after v2.0 tag rollback
- bump to 2.0.13

## [2.0.11] - 2026-05-27

### Bug fixes

- replace /dev/stdin with cat in block-heredoc hook
- replace vestigial post-merge config with hardcoded cd.yml monitoring
- align template section with vrg-container-run rename

### Chores

- bump version to 2.0.11
- remove legacy .githooks and invalid primary-language
- replace .githooks with Claude Code hook guard
- add missing container parameters and fix stale standards doc

## [2.0.10] - 2026-05-21

### Bug fixes

- correct marketplace name to vergil-marketplace throughout

### Chores

- bump version to 2.0.10

## [2.0.9] - 2026-05-21

### Chores

- bump version to 2.0.9
- add consumer-refresh config to vergil.toml

## [2.0.8] - 2026-05-21

### Bug fixes

- align CLAUDE.md with consumer template for repo-config audit compliance
- replace stale pre-commit hook (ST_COMMIT_CONTEXT → VRG_COMMIT_CONTEXT)
- sync VERSION file with plugin.json (2.0.0 → 2.0.7)

### Chores

- bump version to 2.0.7
- remove publish skill — workflow moved to vrg-publish CLI
- add label to version selector in site header
- bump version to 2.0.8

## [2.0.6] - 2026-05-18

### Bug fixes

- replace stale gh auth token preflight with vrg-gh credential model

### Chores

- bump version to 2.0.6
- remove co-authors section, normalize vergil dep to v2.0

## [2.0.5] - 2026-05-18

### Chores

- bump version to 2.0.5
- add GPL-3 LICENSE file
- remove per-repo templates in favor of org defaults
- add integration test marker for #340
- rename vrg-github-config to vrg-github-repo-config

### Features

- deploy permission model and update hook messages
- deploy deny rules to project-level settings

## [2.0.4] - 2026-05-14

### Bug fixes

- use release/ branch prefix for bump PR polling

### Chores

- bump version to 2.0.4

## [2.0.3] - 2026-05-14

### Chores

- bump version to 2.0.3
- remove redundant vergil-tooling key from vergil.toml
- pin vergil to minor version and drop redundant vergil-tooling key

### Reverts

- restore vergil-tooling key pending vergil-tooling#755

## [2.0.2] - 2026-05-13

### Bug fixes

- correct marketplace name in consumer-refresh sequence

### Chores

- bump version to 2.0.2

## [2.0.1] - 2026-05-13

### Bug fixes

- add vergil-tooling key to vergil.toml dependencies (#308)

### CI

- update vergil-actions refs from v1.5 to v2.0

### Chores

- bump version to 1.4.26
- update plugin identity to vergil-marketplace

### Features

- rename to vergil-claude-plugin under vergil-project org (#305)

## [1.4.24] - 2026-05-11

### Chores

- bump version to 1.4.24

### Refactoring

- align skill with template redesign
- align PR and issue templates with standard-tooling

## [1.4.23] - 2026-05-09

### Bug fixes

- pass boolean to ci-security reusable workflow inputs

### Chores

- prepare release 1.4.22
- bump version to 1.4.23
- fleet-wide config and workflow cleanup
- shorten issue template header comments to fit yamllint line-length
- migrate to reusable publish/docs workflows
- trigger CI re-run

### Features

- block Write/Edit to main worktree and GitHub Contents API writes
- adopt CI/CD workflow convention (#383)

## [1.4.22] - 2026-05-08

### Bug fixes

- remove unnecessary uv run prefix from st-docker-run invocations
- correct enforcement attribution for auto-close keyword ban

### Chores

- prepare release 1.4.21
- bump version to 1.4.22
- decommission st-validate-local remnants
- remove deprecated project-issue skill references
- adopt chore(release) convention and document required --scope

### Features

- require full triage of all st-finalize-repo errors and warnings

## [1.4.21] - 2026-05-07

### Chores

- prepare release 1.4.20
- bump version to 1.4.21

### Features

- add GitHub config compliance check to PR and publish workflow preflight

## [1.4.20] - 2026-05-06

### Bug fixes

- set primary-language to claude-plugin and use reusable ci-release workflow
- use claude-plugin as language consistently across all workflow calls

### Chores

- prepare release 1.4.19
- bump version to 1.4.20

## [1.4.19] - 2026-05-06

### Bug fixes

- add container-suffix to ci-quality workflow call

### Chores

- prepare release 1.4.18
- bump version to 1.4.19

## [1.4.18] - 2026-05-05

### Chores

- prepare release 1.4.17
- bump version to 1.4.18
- remove project-issue skill
- upgrade to standard-actions v1.5 and add ci config for enforcement

### Documentation

- add fleet rollout design spec and implementation plan

### Features

- add operational summary section to pr-workflow and publish skills

## [1.4.17] - 2026-05-01

### Bug fixes

- fix markdown lint error in hooks index
- update managed-repo detection to use standard-tooling.toml
- update error messages to reference standard-tooling.toml
- update skill and agent instructions to read standard-tooling.toml
- remove st-validate-local from HOST_TOOLS

### Chores

- prepare release 1.4.16
- bump version to 1.4.17
- remove phantom block-memory-writes hook references
- update gating comments to reference standard-tooling.toml

### Documentation

- add design spec for human-routed memory writes
- apply pushback review resolutions to design spec
- add implementation plan for human-routed memory writes
- replace memory ban with managed-memory policy
- add memory policy exemption note
- update documentation to reference standard-tooling.toml

### Features

- add memory-init skill
- add memory-audit skill

## [1.4.16] - 2026-05-01

### Bug fixes

- remove 'Locating standard-tooling host commands' section — just run commands from PATH

### Chores

- prepare release 1.4.15
- bump version to 1.4.16
- remove command -v st-docker-run tool-presence guard

## [1.4.15] - 2026-05-01

### Bug fixes

- block gh api equivalents of blocked gh subcommands (pr create, pr merge, pr review) (#217)
- change 'stop and fix' to 'stop and report' in failure handling (#222)

### Chores

- prepare release 1.4.14
- bump version to 1.4.15
- remove legacy st-config.toml (#215)

## [1.4.14] - 2026-04-30

### Chores

- prepare release 1.4.13
- bump version to 1.4.14

### Features

- add handoff skill for session-to-session continuity

## [1.4.13] - 2026-04-30

### Bug fixes

- tighten Phase 3 bump-PR polling to ban ad-hoc shell scripts
- read consumer-refresh sequence from standard-tooling.toml instead of hardcoding
- update consumer-refresh to note reload-plugins bug and require session restart

### Chores

- prepare release 1.4.12
- bump version to 1.4.13
- remove stale cross-repo docker rebuild verification from publish skill

## [1.4.12] - 2026-04-30

### Bug fixes

- remove uv from HOST_TOOLS to unblock st-docker-run -- uv run

### Chores

- prepare release 1.4.11
- bump version to 1.4.12
- seed standard-tooling.toml
- strip config sections from repository-standards.md

### Documentation

- add v2.0 skill rearchitecture spec and pushback review
- add TDD testing harness design spec for skill testing
- revise TDD harness spec with pushback resolutions
- add TDD testing harness pilot implementation plan
- align spec and plan with alignment review resolutions

### Features

- use st-wait-until-green in pr-workflow, add to host tools

## [1.4.11] - 2026-04-29

### Bug fixes

- make Phase 7 hand-off display-only, fix stale three-step reference
- fix line-length violations in block-agent-merge plan

### Chores

- prepare release 1.4.10
- bump version to 1.4.11

## [1.4.10] - 2026-04-29

### Bug fixes

- redirect container-tool warning to st-validate-local abstraction layer

### Chores

- prepare release 1.4.9
- bump version to 1.4.10
- bootstrap st-config.toml for cache-first docker workflow
- remove duplicate ci: markdownlint job

### Documentation

- add spec for blocking agent merge of non-release PRs
- update block-agent-merge spec with pushback resolutions
- add implementation plan and alignment review for block-agent-merge
- add Phase 5 dep-update PR to agent-merge policy

### Features

- add block-agent-merge PreToolUse hook
- add st-docker-cache and st-config.toml support to workflows

## [1.4.9] - 2026-04-28

### Bug fixes

- strengthen issue-closure step in pr-workflow so agents stop skipping it

### Chores

- prepare release 1.4.8
- bump version to 1.4.9

## [1.4.8] - 2026-04-28

### Bug fixes

- remove non-existent /plugin update command from consumer-refresh sequence
- require explicit version extraction from publish.yml in preflight

### Chores

- prepare release 1.4.7
- bump version to 1.4.8

## [1.4.7] - 2026-04-28

### Chores

- prepare release 1.4.6
- bump version to 1.4.7

### Documentation

- remove include directives and downgrade standards-and-conventions refs

### Features

- publish: verify bump PR issue linkage before merge
- forbid auto-close linkage, require Ref and explicit issue closure

## [1.4.6] - 2026-04-28

### Bug fixes

- shorten mkdocs.yml site_description and drop stale commands reference

### Chores

- prepare release 1.4.5
- bump version to 1.4.6
- bump CI action pins for next cycle
- upgrade standard-actions from @v1.3 to @v1.4

### Documentation

- align docs tree with post-audit codebase state

## [1.4.5] - 2026-04-28

### Chores

- prepare release 1.4.4
- bump version to 1.4.5
- migrate standard-actions refs from @develop to @v1.3
- remove st-list-project-repos and st-set-project-field from host tools list

### Documentation

- audit: rationalize skill catalog as a coherent dev+deploy toolkit
- publish + pr-workflow: docs.yml verification, Phase 6 closure, Phase 7 hand-off
- summarize: keep three-mode unified skill; SOC mode is canonical for the fleet
- complete audit steps 6-7, align host/container routing (#96)

### Features

- pr-workflow: verify post-merge async workflows from repository profile
- enforce host-vs-container tool routing per #96
- publish: verify cross-repo image rebuild for standard-tooling releases

### Refactoring

- eliminate branch-workflow skill; extract substance to starting-work-on-an-issue.md
- rewrite pr-workflow for worktree convention + humans-review posture
- project-issue: strip GitHub Projects integration, remove add-to-project workflow

## [1.4.4] - 2026-04-27

### Chores

- prepare release 1.4.3
- bump version to 1.4.4
- delete ci-push.yml (Tier 2 redundant with validate-local)

### Documentation

- document plugin update sequence in README and CLAUDE.md

### Features

- gate enforcement hooks on managed-repo detection

## [1.4.3] - 2026-04-27

### Bug fixes

- resolve session cwd and main repo root for worktree commits

### Chores

- prepare release 1.4.2
- bump version to 1.4.3
- vendor .githooks gate + .yamllint (#89)

### Documentation

- split tool routing: release/git tools on host, validators in container

### Features

- remove per-edit validate-* hooks; rely on st-validate-local at PR time

## [1.4.2] - 2026-04-24

### Chores

- prepare release 1.4.1

## [1.4.1] - 2026-04-24

### Bug fixes

- pass version-replacement to version-bump-pr composite; bump 1.4.1

### Chores

- merge main into release/1.4.0
- prepare release 1.4.0

### Documentation

- reorder publish skill phases so bump PR merge runs in parallel with slow publish

### Release

- 1.3.0 (#62)
- 1.3.1 (#67)

## [1.4.0] - 2026-04-24

### Features

- rewrite publish skill for poll-and-merge; bump composite pins to v1.2; plugin 1.4.0 (#70)

## [1.3.1] - 2026-04-23

### Bug fixes

- pin consumers to main ref in marketplace.json (#65)

## [1.3.0] - 2026-04-23

### Bug fixes

- use markdown-standards in validate-markdown.sh for CI parity (#14)
- fix markdownlint and structural check failures (#16)
- skip Cargo.toml and Cargo.lock in generic TOML validation (#18)
- add PreToolUse hook to block bash associative arrays (#29)
- fix marketplace.json source schema and resolve markdownlint errors (#31)
- update skills, hooks, and bootstrap for container-first execution via st-docker-run (#37)

### CI

- use dev-docs container for docs CI (#27)

### Chores

- bootstrap repository scaffold
- add .markdownlintignore for auto-generated files (#190) (#9)
- install standard-tooling-plugin in its own repo (#22)
- ban MEMORY.md usage in CLAUDE.md (#23)
- use st-markdown-standards instead of legacy bare wrapper (#25)
- remove taplo TOML validation from hooks (#34)
- rename dev-docs container reference to dev-base (#39)
- remove block-memory-writes.sh (anachronism from polyglot era) (#44)
- plugin cleanup and docs refresh for v1.3.0 release prep (#60)

### Documentation

- cross-ref git-workflow guide and refresh hook entries (block-memory-writes removed, block-protected-branch-work now worktree-aware) (#48)

### Features

- add 5 core PreToolUse guardrail hooks (#1)
- add bootstrap session-start agent (#2)
- migrate 8 skills from standards-and-conventions (#3)
- add 3 post-action hooks for finalization, deprecation, and stop guard (#4)
- add self-hosted marketplace for plugin distribution (#5)
- add MkDocs site scaffold, changelog infrastructure, and CI workflows (#7)
- add PostToolUse file validation on Write|Edit (#12)
- add CI workflows and rulesets (#19)
- adopt git worktree convention for parallel AI agent development (#43)
- make block-protected-branch-work.sh worktree-aware (opt-in via .gitignore signal) (#45)
