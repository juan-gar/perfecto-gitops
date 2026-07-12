# Runbook: rollback, force sync, drift

## Rollback a bad app deploy

Git revert is the rollback mechanism — the cluster follows:

```
git revert <commit that bumped the tag/overlay>   # or open a revert PR
```

For prod that's a PR like any other. `argocd app rollback` exists but creates
drift against git (selfHeal will re-apply git within minutes) — use it only
as a stopgap while the revert PR merges, and say so in the incident channel.

## Force sync / stuck app

```
argocd app sync <app> --retry-limit 3
argocd app sync <app> --force                    # last resort: replace semantics
argocd app terminate-op <app>                    # kill a wedged operation first
```

`--force` deletes+recreates on immutable-field conflicts — never blind-run it
on StatefulSets or anything with PVCs; check `argocd app diff` first.

Prod deletions: `prune` is off by design, so removed-from-git resources
linger as `OutOfSync (requires pruning)` until someone runs:

```
argocd app diff <app>            # review exactly what would be deleted
argocd app sync <app> --prune
```

## Drift

`selfHeal: true` reverts manual edits automatically in all envs, so standing
drift means one of:

- **Fields ignored by diffing** (mutating webhooks, HPA-managed replicas):
  add an `ignoreDifferences` entry in the owning ApplicationSet template
  rather than fighting the controller.
- **Orphaned resources** (created out-of-band in a tenant namespace):
  AppProjects warn on these — find them in the UI per project, delete or
  adopt them into `apps/`.
- **CRD version skew** after a chart bump: check `platform-config` apps for
  retry loops; usually fixed by syncing the chart app first.

Quick triage: `argocd app diff <app>` tells you git-vs-cluster truth;
`kubectl get events -n argocd` and the application controller logs cover the
rest.
