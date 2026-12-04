# Archive — closed design records

Every file here is a **closed record**: the work it proposed has shipped (or was decided
against), nothing in it is open, and nothing in it describes how the tree works _now_.
They are kept because the reasoning is worth having, and because `CHANGELOG.md`, issues
and code comments cite them by section (`§7(3)`, `§4.6` …).

| File                                                           | What it decided                                                       |
| -------------------------------------------------------------- | --------------------------------------------------------------------- |
| [`V5-PROPOSAL.md`](V5-PROPOSAL.md)                             | The OS layer becomes a contract — shipped as `v6.0.0`                 |
| [`V8-PROPOSAL.md`](V8-PROPOSAL.md)                             | The OS repo stops carrying code Core owns — shipped as minors         |
| [`NON-MUTABLE-HOST-PROPOSAL.md`](NON-MUTABLE-HOST-PROPOSAL.md) | Atomic, transactional and declarative hosts — `v7.6.0`–`v7.9.0`       |
| [`NVIM-SPLIT-PROPOSAL.md`](NVIM-SPLIT-PROPOSAL.md)             | The editor moves to `dotfiles-nvim`, vendored back in by `nvim.lock`  |
| [`GITHUB-APP-MIGRATION.md`](GITHUB-APP-MIGRATION.md)           | Retiring the cross-repo PATs — live reference is `GITHUB-APP-AUTH.md` |

When a claim here drifts from `RELEASE-STRATEGY.md`, `CONTRIBUTING.md` or
`ARCHITECTURE.md`, **those win**. Do not update these files to track the tree; a new
design gets a new proposal at the repo root, and moves here when it closes.
