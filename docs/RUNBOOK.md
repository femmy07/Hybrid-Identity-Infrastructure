# Operator runbook

Use an isolated, authorised lab. Record the owner, snapshot time, forest and target tenant in a private change record. Use synthetic identities in public examples.

## Before synchronisation

1. DNS resolution — From both Connect hosts, verify internal DNS, AD domain controller discovery and required Microsoft endpoint connectivity. Record the tested names and timestamps. Set dnsResolution only after both hosts pass.
2. Identity scope — Compare verified domains with AD UPN suffixes. Check proposed OU filters, UPN and SMTP uniqueness across users, contacts and groups. Confirm source anchor and matching decisions before including a pilot OU. Review proposed adds, updates and deletions. Record approval in scopeApproved.
3. Group Policy — Review resultant computer policy on both servers with an authorised local administrator. Compare applied policies with the approved baseline for service logon, restricted administration, proxy and connectivity. Keep reports private. Set gpoReview after resolving differences.
4. Staging parity — Compare versions, filters, rules and connectors. Confirm the standby remains in staging mode, its scheduler is enabled and imports are recent. Preview pending exports. Record stagingParity. This is a manual check.
5. Password hash synchronisation — In the approved test tenant, verify the intended authentication path and PHS health. Use a dedicated pilot account and confirm fresh cloud authentication after an authorised test password change. Correlate with synchronisation diagnostics before recording phsPilot. Never store credentials or hashes in reports.

## Troubleshooting

| Symptom | First checks | Hold point |
| --- | --- | --- |
| Missing user | OU scope, connector imports and matching | Do not create a replacement identity until ownership is known |
| Duplicate address | Compare on-premises and cloud recipients | Identify the correct owner before editing aliases |
| Failed export | Inspect run history and pending changes | Stop on unexplained deletions or mass changes |
| Sign-in failure | Check UPN, authentication method, PHS health and cloud sign-in logs | Do not assume successful object export proves PHS health |

## Controlled recovery

Obtain change approval and preserve configuration evidence. If the active host is unavailable, establish that it cannot resume exports before promoting another. If accessible, place the original server into staging first. Verify standby scope, recent imports and pending exports against baseline. Pause on unexplained differences. Follow Microsoft's supported wizard to activate only one server. Validate exports and pilot sign-in, allowing for PHS catch-up. Monitor unexpected changes and document acceptance.

For failback, first ensure the replacement cannot export. Reconcile rules, imports and pending changes on the original host before restoring its active role. Switching servers does not undo directory changes. Escalate unintended changes through the approved recovery process.

## References

- [Microsoft Entra Connect prerequisites](https://learn.microsoft.com/entra/identity/hybrid/connect/how-to-connect-install-prerequisites)
- [Staging mode and recovery](https://learn.microsoft.com/entra/identity/hybrid/connect/how-to-connect-sync-staging-server)
- [Duplicate attribute resiliency](https://learn.microsoft.com/entra/identity/hybrid/connect/how-to-connect-syncservice-duplicate-attribute-resiliency)
