# Triage labels

Each role is a `Status:` line near the top of a work item's file, not a label on a tracker.

| Role in the skills | Our `Status:` line        | Meaning                                        |
| ------------------ | ------------------------- | ---------------------------------------------- |
| `needs-triage`     | `Status: needs-triage`    | Brandon hasn't looked at it yet                |
| `needs-info`       | `Status: needs-info`      | Waiting on Brandon's answer                    |
| `ready-for-agent`  | `Status: ready-for-agent` | Fully specified; a builder chat may take it    |
| `ready-for-human`  | `Status: ready-for-human` | Only Brandon can do it (permissions, his look) |
| `wontfix`          | `Status: wontfix`         | Will not be done                               |

Three more for building: `claimed`, `built <date>, <commit>` and `done <date>, <commit>` (`issue-tracker.md`).
A spec's own line is `draft` or `approved <date>: "<Brandon's words>"`.
