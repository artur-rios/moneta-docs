# Development Workflow Document — Moneta

## 1. Purpose

This document defines **how a use case moves from backlog to merged**: the branches, the issue status
transitions, the testing gate and the pull requests. It is the standard every contributor, human or agent,
follows so that each use case in the
[Use Case Specification Document](Use%20Case%20Specification%20Document.md) is delivered the same way. It
formalizes the approved [Workflow](../initial/Workflow.md), which an implementer follows step by step; where
the two could differ, the Workflow wins.

It complements the [Testing Specification Document](Testing%20Specification%20Document.md), which defines
*how* the tests themselves are written; this document defines *when* they happen in the delivery flow.

> **One use case = one issue = one branch per repository it touches = one pull request per branch.**

Moneta is three repositories on Forgejo, mirrored to GitHub:

| Repository | Holds |
| --- | --- |
| `artur-rios/moneta-docs` | These specifications, the backlog (one issue per use case, the milestones and the README that tracks them) and the website: the home page and the documentation for customers, sellers and developers |
| `artur-rios/moneta-api` | The back end: the API, the webhooks in and out, and the scheduled work |
| `artur-rios/moneta-ui` | The front end: the checkout, the customer area, the seller area and the platform admin's pages |

Every use case has exactly one issue, in `moneta-docs`. A use case touching both code repositories has a
branch with the same name in each, and a pull request in each, both referencing that issue
(`artur-rios/moneta-docs#<n>`). Every use case also has a branch of the same name in `moneta-docs`, whose
pull request marks it done in the README backlog and adds the use case's pages to the website's
documentation when it changes what customers, sellers or developers see.

## 2. Workflow at a glance

```mermaid
flowchart TD
    A["Pick a use case<br/>(issue in Todo)"] --> B["Load the specifications"]
    B --> C["Refine design and plan"]
    C --> C1{The owner approves?}
    C1 -->|Changes| C
    C1 -->|Yes| D["Create feature/uc-##-name from develop<br/>in each repository touched"]
    D --> E["Move issue → In Progress"]
    E --> F["Implement main flow and every AF"]
    F --> F1{The owner approves<br/>moving to Testing?}
    F1 -->|Changes| F
    F1 -->|Yes| G["Move issue → Testing"]
    G --> H["Write and run the tests"]
    H --> I{All pass and<br/>moneta-api coverage ≥ floor?}
    I -->|No| J["Fix code or tests"]
    J --> H
    I -->|Yes| I1{The owner approves<br/>opening the PRs?}
    I1 -->|Yes| K["Open the PRs into develop<br/>(back end first when the front end depends on it)"]
    K --> L["Jenkins checks"]
    L --> M["The owner reviews"]
    M -->|Changes requested| J
    M -->|Approved| N["The owner merges and deletes the branches"]
    N --> N1{The owner approves<br/>close-out?}
    N1 -->|Yes| O["Move issue → Done and close it"]
```

## 3. Issue status lifecycle

| Order | Status | Set when |
| --- | --- | --- |
| 1 | **Todo** | The use case has not been started (default). |
| 2 | **In Progress** | The branches exist and implementation has begun; the only transition made without asking. |
| 3 | **Testing** | Implementation is finished and approved; tests are being written, run and fixed until green. |
| 4 | **Done** | Every pull request of the use case was reviewed and merged; the issue is then **closed**. |

An issue only moves **forward** during normal flow. If review requests changes, work continues on the same
branches, linked to the same issue, until the tests pass again and the pull requests are re-reviewed.

## 4. Stage gates

| Gate | Before | Who decides |
| --- | --- | --- |
| G1 | Writing any code: the design and plan are presented | The owner |
| G2 | Moving the issue to Testing: the implementation is summarized | The owner |
| G3 | Opening the pull requests: the passing results and coverage are reported | The owner |
| G4 | Merging, after review and green Jenkins checks | The owner, who also deletes the branches |
| G5 | Moving the issue to Done | The owner |

When pausing at a gate, the implementer summarizes what the stage completed, states what comes next, and
waits for a clear go-ahead. Gates are never batched.

The owner may authorize unattended transitions for a named run or range of use cases. The authorization
names the gates it replaces and the automated verification that stands in for each, and is recorded before
the run starts. It does not include merging, self-approval, closing issues or deleting branches unless it
names them. One issue per use case and one pull request per branch hold in unattended runs too.

## 5. Step-by-step

### Step 1 — Load the specifications

Read from disk, under `moneta-docs/docs/requirements/`: the target use case and its alternative flows
([Use Case Specification Document](Use%20Case%20Specification%20Document.md)); the traced requirements,
data model, interfaces and authorization matrix
([System Requirements Document](System%20Requirements%20Document.md)); this document; the
[Testing Specification Document](Testing%20Specification%20Document.md); the
[Technology Stack Document](Technology%20Stack%20Document.md); and the applicable parts of the
[Operations & Infrastructure Document](Operations%20%26%20Infrastructure%20Document.md). Locate the use
case's issue in `moneta-docs` and confirm its scope and dependencies.

### Step 2 — Refine the design and plan

Turn the traced requirements into a design for each repository the use case touches: the back end's
handlers, validators, endpoints, scheduled jobs, payment adapters and webhooks in and out, following
Heimdall's patterns; the front end's providers and screens, following `heimdall-ui`'s and `fortuna-ui`'s.
Map each alternative flow to an error response, a webhook event, an email or a message on screen. Write a
step-by-step plan, sequenced test-first, naming the repository of each step. Present both at gate G1.

An approved business rule is not redesigned during implementation without naming the proposed change to
the specifications.

### Step 3 — Branch from `develop`

In each repository the use case touches, create the branch from an up-to-date `develop`:

```bash
git switch develop
git pull
git switch -c feature/uc-01-invite-a-seller
```

**Branch naming pattern:**

```
feature/uc-##-use-case-name
```

| Use case | Branch | Repositories |
| --- | --- | --- |
| UC-01: Invite a seller | `feature/uc-01-invite-a-seller` | `moneta-api`, `moneta-ui`, `moneta-docs` |
| UC-19: Open a checkout | `feature/uc-19-open-a-checkout` | `moneta-api`, `moneta-docs` |
| UC-26: Renew a subscription | `feature/uc-26-renew-a-subscription` | `moneta-api`, `moneta-docs` |

The examples show the naming; the Use Case Specification says which repositories each use case touches. A
defect found after a use case is merged is fixed on `fix/<topic>` from `develop`, with its own issue.

### Step 4 — Move the issue to **In Progress**

As soon as the branches exist and work starts, set the issue's status to **In Progress**.

### Step 5 — Implement

Implement the main flow and every alternative flow, following the approved plan, the repositories' patterns
and the [Technology Stack Document](Technology%20Stack%20Document.md). Grow the implementation and its
tests together; all commits go on the branches.

What keeps money and data safe is never weakened: no card data reaches Moneta's servers, no secret or API
key is logged or shown twice, no request reaches another seller's data, no payment company notification is
acted on unverified, and no money moves twice for one bill. At gate G2, summarize what was built in each
repository; once approved, move the issue to **Testing**.

### Step 6 — Test until green

Following the [Testing Specification Document](Testing%20Specification%20Document.md):

1. Write the tests for the main flow and each applicable `AF-xx`, in each repository touched.
2. **Run the suites**, one repository at a time:

   ```bash
   # moneta-api, at the repository root
   dotnet test src/ArturRios.Moneta.sln --filter "Category=Unit"
   dotnet test src/ArturRios.Moneta.sln --filter "Category=Functional"

   # moneta-ui, at the repository root
   flutter analyze
   flutter test

   # moneta-docs, when the website changed
   npm ci
   PATH=$PWD/node_modules/.bin:$PATH hugo
   ```

3. **Fix** any failure, in the implementation or the tests.
4. **Re-run** until every test passes and `moneta-api`'s merged line coverage is at or above 90%.

A use case does not leave the Testing stage until the suites are green. Report the results and the coverage
at gate G3.

### Step 7 — Open the pull requests

Push the branches and open a pull request into `develop` in each repository, the back end's first when the
front end depends on a new API contract. Each description says what changes and why, how it was tested and
what the owner must do after merging, references the issue, and ends with the generated-by line. The
`moneta-docs` pull request marks the use case done in the README backlog, carries the website's
documentation for it, and any correction to the specifications the work brought up. Jenkins runs every
check of `yggdrasil.yml` and posts it as a commit status.

### Step 8 — Review and merge

- The owner reviews each pull request. Requested changes are made on the same branch, back to Step 6 whenever
  code changes.
- Once the checks are green and the owner approves, the owner **merges** with a merge commit and **deletes
  the branch**.

> Review and merge are the owner's. An agent may prepare and push a pull request, but must not approve or
> merge it.

### Step 9 — Close the issue

After every pull request of the use case is merged and its branch deleted, and with the owner's go-ahead at
gate G5, set the issue to **Done** and **close** it.

## 6. Branches and releases

Feature and fix branches start from `develop` and target `develop`; `develop` and `main` are protected in
all three repositories. Releases follow each repository's CONTRIBUTING.md: a CHANGELOG pull request into
`develop`, then a `release/x.y.z` branch and its pull request into `main`. Jenkins deploys a release to
development and homologation, waits for the owner's approval before production, then merges and tags it. An
agent may push `release/*` and open its pull request, and never merges `main` or creates tags. A pull
request that changes `yggdrasil.yml` or a `Jenkinsfile` is merged by the owner. Every user-visible change
has a CHANGELOG entry under `[Unreleased]`.

## 7. Definition of Done

A use case is done only when **all** of the following hold:

- [ ] Implemented on `feature/uc-##-use-case-name` branches from `develop`, one per repository touched.
- [ ] The main flow and every alternative flow from the specification are implemented.
- [ ] Tests cover the use case at the right layers in each repository, per the Testing Specification.
- [ ] The full suites pass and `moneta-api`'s merged line coverage stays at or above 90%.
- [ ] No card data reaches Moneta's servers, every request stays within its seller, and every payment
      notification is verified before it is acted on.
- [ ] The website's documentation covers what the use case changed for customers, sellers or developers.
- [ ] Every pull request was reviewed by the owner and merged, and its branch deleted.
- [ ] The issue is in **Done** and closed, and the README backlog shows the use case done.

## 8. References

- [Workflow](../initial/Workflow.md) — the approved operational form of this process.
- [Use Case Specification Document](Use%20Case%20Specification%20Document.md) — the use cases and their flows.
- [Testing Specification Document](Testing%20Specification%20Document.md) — how the tests are written.
- [System Requirements Document](System%20Requirements%20Document.md) — functional and non-functional requirements.
- [Technology Stack Document](Technology%20Stack%20Document.md) — technologies and versions used.
- [Operations & Infrastructure Document](Operations%20%26%20Infrastructure%20Document.md) — CI, environments and delivery.
