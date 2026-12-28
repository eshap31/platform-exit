# Landing zone

The AWS landing zone in Terraform and Terragrunt. One repository holds both parts:

| Folder | What it is | It changes when |
|---|---|---|
| [`catalog/`](catalog) | All the logic: modules, units and stacks. Released with version tags | The platform's behaviour changes |
| [`live/`](live) | One folder per AWS account. Data, plus one short stack file | An account changes |

`live/` never uses the catalog by relative path. It fetches a tag from this repository, and `live/rings.yaml` says which tag each ring of accounts uses. Merging a catalog change therefore reaches no account until its ring is moved to a new tag.

**This is demo code.** Account IDs, emails, group names and the `example` prefix are made up. Replace them before you run anything against AWS.

## Catalog

```
catalog/
├── modules/                      # plain Terraform with tests, no Terragrunt
│   ├── organization/             # OUs and accounts, created or imported
│   ├── access-roles/             # StackSet with the pipeline's roles for every account
│   ├── permission-sets/          # Identity Center permission sets
│   ├── account-access/           # who gets which set in one account
│   ├── account-defaults/         # alias, budget, shared IAM policies
│   ├── regions/                  # opt-in regions, default VPC removal
│   ├── log-forwarding/           # sends an account's logs to the log archive
│   ├── log-archive/              # receives them (not in a stack yet)
│   ├── stack-deployment/         # one CloudFormation StackSet and its targets
│   ├── cloudformation-artifacts/ # buckets for templates and Lambda code
│   └── developer-access/         # default developer access, plus exceptions
├── units/                        # one thin terragrunt.hcl per module
└── stacks/
    ├── management-account/
    ├── identity-account/
    ├── member-account/
    ├── cloudformation/           # for the platform account, not used in the demo
    └── developer-access/         # for the developer access repository, not used in the demo
```

## Live

```
live/
├── root.hcl                      # state and provider, written once
├── settings.yaml                 # facts that several accounts share
├── rings.yaml                    # catalog version per ring
├── schemas/                      # what a valid YAML file looks like
└── accounts/
    ├── management/
    │   ├── account.yaml
    │   ├── terragrunt.stack.hcl
    │   └── permission-sets/      # used only in the management account
    ├── identity/
    │   ├── account.yaml
    │   ├── terragrunt.stack.hcl
    │   ├── default-access.yaml.tftpl  # access that every other account gets
    │   └── permission-sets/      # a .json file is the inline policy of the set with the same name
    └── payments-prod/
        ├── account.yaml          # ID, email, OU, ring, extra access
        ├── terragrunt.stack.hcl
        └── overrides.hcl         # where it differs from the catalog's defaults
```

The three accounts produce 13 units:

| Account | Units |
|---|---|
| management | `organization`, `access-roles`, `regions`, `permission-sets`, `account-access` |
| identity | `account-defaults`, `regions`, `permission-sets`, and `account-access` once for each account |
| payments-prod | `account-defaults`, `regions`, `log-forwarding` |

## Where to start reading

1. `live/accounts/payments-prod/`: everything there is to say about one account.
2. `catalog/stacks/member-account/`: how that becomes three units, and how overrides are checked and merged.
3. `catalog/units/account-defaults/` and `catalog/modules/account-defaults/`: one unit and its module.
4. `live/accounts/identity/` and `catalog/stacks/identity-account/`: how access is worked out for each account.
5. `live/accounts/management/` and `catalog/modules/organization/`: how accounts and OUs are created or imported.

## Running it

Tool versions are in `mise.toml`. Run Terragrunt from `live/`, not from the repository root, because the files in `catalog/` only work once a stack passes them values.

```bash
cd live

# See exactly what will run
terragrunt stack generate

# Plan everything
terragrunt run --all -- plan
```

`PLATFORM_ROLE` picks the role in each account: `platform-plan` by default, `platform-apply` to apply.

To try a catalog change before it has a tag, push it to a branch and put the branch name in `rings.yaml` for one ring.

### Only what changed

A pipeline plans and applies only the units that a commit affects. It must check out `live/` alone first. Otherwise Terragrunt also tries to read the catalog's stacks on their own, and stops with `There is no variable named "values"`.

```bash
git sparse-checkout set live
cd live

# Pull request
terragrunt run --all --filter-affected -- plan -lock=false

# After merge, from the last commit that applied cleanly
terragrunt run --all --filter '[applied...HEAD]' -- apply
```

On your own machine, `git sparse-checkout disable` brings the other folders back.

### Order of the first apply

Apply `management`, then the member accounts, then `identity`. A permission set can name IAM policies that `account-defaults` creates, so those have to exist first.

## Releasing the catalog

1. Merge the catalog change and tag it, for example `v0.2.0`.
2. Move one ring at a time to the new tag in `live/rings.yaml`, one pull request each: canary, nonprod, prod, core.

A new tag and the ring that uses it can't be in the same pull request, because the tag only exists after the merge.

## Before the first run

These are done once by hand, because everything else depends on them:

1. In the platform account, create the state bucket named in `settings.yaml`, with versioning on, and the roles `pipeline-plan` and `pipeline-apply`.
2. In the management account, turn on trusted access for CloudFormation StackSets and make the identity account the delegated administrator for IAM Identity Center.
3. In the management account, deploy `catalog/modules/access-roles/roles.yaml` as an ordinary CloudFormation stack. The StackSet can't reach that account. Every other account gets its roles from the `access-roles` unit.
4. In Identity Center, create the groups and users that the demo names.
5. For `log-forwarding`, the log archive account needs the `log-archive` module applied. Until then, turn the unit off in `overrides.hcl` with `log-forwarding = { enabled = false }`.

The machine that applies needs Python 3 with `boto3`, for the script that deletes default VPCs.

## Tests

```bash
cd catalog/modules/organization
tofu init && tofu test
```

The module tests use a mocked AWS provider and need no account.

## Not here yet

- CI workflows
- A stack for the log archive account, and the organization's CloudTrail trail
- The platform account, which will hold the CloudFormation deployments
- Provider lock files
