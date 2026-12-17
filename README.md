# Hybrid Identity Infrastructure

Barry Akintade · Microsoft 365 and Azure · Offline PowerShell lab

This exercise models one AD DS forest and one Microsoft Entra tenant using Entra Connect Sync with password hash synchronisation (PHS). A second server imports and synchronises in staging mode. The assessor reads a local snapshot only. It never collects password hashes, contacts a directory or changes policy.

## Reference architecture

~~~mermaid
flowchart TD
    AD["AD DS and internal DNS"] -->|Scoped import| A["Active Connect Sync"]
    AD -->|Scoped import| S["Staging Connect Sync"]
    A -->|Directory exports and PHS| E["Microsoft Entra ID"]
    E -->|Import| S
    E -->|Cloud sign-in| M["Microsoft 365"]
    A -.->|Operator records evidence| R["Offline assessment"]
    S -.->|Operator records evidence| R
    G["DNS, GPO and pilot checks"] --> R
~~~

## Quick start

From the project root in PowerShell 7.2 or newer, run the following.

~~~powershell
./tests/Test.ps1
$r = ./Assess.ps1
$r
Invoke-Item $r.Report
~~~

The example should return HOLD with three findings. A02 has an unverified UPN suffix and shares an SMTP address with A01. The PHS pilot has no evidence. Compare both identities before proposing any correction. The test suite demonstrates a corrected fixture.

Each run writes Review.html and Findings.csv under reports. A clean result means human review is still required. HOLD does not change the process exit code. Malformed inputs can throw errors. Use the Decision field for any automated decision.

## Evidence contract

Copy sample/lab.json to a private path outside Git. Use pseudonymous IDs. Supply plain SMTP addresses without SMTP: prefixes, include every in-scope user and list only verified cloud suffixes. The order of users determines which object is shown as the first owner. Use Boolean values for staging, scheduler, phsConfigured and exportHealthy. The staging server may have PHS configured but does not perform active PHS in staging. Export health is evaluated only on active servers.

Set evidence flags true only after the checks in [the runbook](docs/RUNBOOK.md). Missing, false or non-Boolean evidence triggers review. Supply private paths to both -Snapshot and -OutputRoot. Do not commit real snapshots or exported reports.

The checks cover supplied users only. They do not validate all directory naming rules, contacts, groups, source anchors, tenant matching, effective policies, actual synchronisation or password freshness. The two-server and PHS requirements are specific to this lab.

## Validation status

All ten offline tests passed on Linux using PowerShell 7.4.19. Verify Windows and Ubuntu workflow results before tagging a release candidate. Live infrastructure deployment and production readiness are outside this exercise.

## Before and after remediation

| Synthetic snapshot | Decision | Findings | Sample report |
| --- | --- | --- | --- |
| Original | HOLD | 3 | [Before](docs/before.html) |
| Remediated | HUMAN REVIEW | 0 | [After](docs/after.html) |

A02 uses kim@woodland.example for sign-in and email in the revised snapshot. The exercise also marks the password hash synchronisation pilot as completed in the sample data. This is simulated evidence only. No actual directory, server or password changes occur. Open the HTML files locally to view the reports.

Run from the extracted project root in PowerShell 7.2 or later. The remediation script overwrites sample/remediated.json and preserves sample/lab.json.

```powershell
./Assess.ps1
./Remediate-Lab.ps1
./Assess.ps1 -Snapshot ./sample/remediated.json
```
