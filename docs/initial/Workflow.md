# Workflow — Moneta

How a single use case is delivered, from picking it up to closing it out. The formal, normative version of
this process lives in the
[Development Workflow Document](../requirements/Development%20Workflow%20Document.md); this document is the
operational form an implementer follows step by step.

> **One use case = one issue = one branch per repository it touches = one pull request per branch.**

## Repositories and tracking

| Repository | Holds |
| --- | --- |
| [artur-rios/moneta-docs](https://git.techcraftsmen.net/artur-rios/moneta-docs) | The specifications in `docs/`, the backlog (every use case's issue, the milestones and the README that tracks them), and the website |
| [artur-rios/moneta-api](https://git.techcraftsmen.net/artur-rios/moneta-api) | The back end |
| [artur-rios/moneta-ui](https://git.techcraftsmen.net/artur-rios/moneta-ui) | The front end: checkout, customer area, seller area and platform admin's pages |

All three live on Forgejo; GitHub only holds mirrors. Each use case has exactly one issue, in
`moneta-docs`, whichever code repository its work is in. Many use cases touch both code repositories: the
back end and the front end are then two branches with the same name and two pull requests, both
referencing the one issue (`artur-rios/moneta-docs#<n>`). Every use case also has a branch of the same name
in `moneta-docs`, whose pull request marks it done in the README backlog and adds the use case's pages to
the website's documentation when it changes what customers, sellers or developers see.

## Invocation

Work starts when a use case is named by its identifier, for example `UC-03`. If the identifier is missing
or ambiguous, ask which one before doing anything else. One pass handles exactly one use case.

## The golden rule: pause at every stage boundary

The work is reviewed before it advances:

- **The only status change made unattended is `Todo → In Progress`**, right after the branches are created.
- **Every other stage transition requires explicit approval first.** Before moving to `Testing`, before
  opening the pull requests, and before moving to `Done`, stop, show what was done, and ask. Do not batch
  these.
- **Never merge a pull request, never self-approve, never delete a branch.** Review, merge and branch
  deletion are the owner's. An agent may prepare and push the pull requests.

The owner may explicitly authorize unattended transitions for a named run or range of use cases. Record
which transitions are authorized and the automated verification that replaces each gate before executing
them. Permission to advance stages does not imply permission to merge, self-approve, close issues or delete
branches; those need to be named in the authorization. One issue per use case and one pull request per
branch hold in unattended runs too.

When pausing, summarize what the stage completed, state what comes next, and wait for a clear go-ahead.

## Workflow overview

```text
Load specs → Refine (design → plan) → [approval] → Branches + issue In Progress
  → Implement → [approval] → issue Testing → Test until green → [approval]
  → Open PRs (back end first) → [owner review + merge + branch deletion] → [approval] → issue Done
```

---

## Step 1 — Load the specifications

Read the documents from disk, not from memory:

| File under `moneta-docs/docs/requirements/` | What to load |
| --- | --- |
| `Use Case Specification Document.md` | The target `UC-xx`: actors, preconditions, postconditions, main flow and every `AF-xx` alternative flow |
| `System Requirements Document.md` | The traced `FR-xx` requirements, the data model, the interfaces and the authorization matrix |
| `Development Workflow Document.md` | The normative stages, gates, branch pattern and Definition of Done |
| `Testing Specification Document.md` | How the tests are written, named and run |
| `Technology Stack Document.md` | The libraries, versions and patterns to build with |
| `Operations & Infrastructure Document.md` | Configuration, CI and deployment requirements that apply |

Then locate the use case's issue in `moneta-docs` and confirm its scope and dependencies.

## Step 2 — Refine the design and plan

1. **Design**: turn the traced requirements into a concrete design for both repositories: the back end's
   handlers, validators, endpoints, scheduled jobs, payment adapters and webhooks in and out; the front
   end's providers and screens; and how each alternative flow maps to an error response, a webhook event,
   an email or a message on screen. Ground it in the patterns already present: Heimdall's for the back end,
   `heimdall-ui`'s and `fortuna-ui`'s for the front end.
2. **Plan**: a written, step-by-step implementation plan, sequenced test-first per the Testing
   Specification, saying which steps happen in which repository.

**Present the design and plan, and wait for approval before writing any code.** Do not redesign an
approved business rule during implementation without naming the proposed specification change.

## Step 3 — Branch and move the issue to In Progress

Once the plan is approved, create a branch from an up-to-date `develop` in each repository the use case
touches, with the same name in each:

```text
feature/uc-##-use-case-name
```

```bash
git switch develop && git pull
git switch -c feature/uc-01-invite-a-seller
```

The example shows the naming, not the assignment of `UC-01`. Then, the one status change made without
asking, move the issue to `In Progress`.

## Step 4 — Implement

Execute the approved plan on the branches. Implement the main flow and every alternative flow. Grow the
implementation and its tests together, and commit on the branches as you go.

Use the approved libraries and the repositories' patterns. Never weaken what keeps money and data safe: no
card data reaches Moneta's servers, no secret or API key is logged or shown twice, no request reaches
another seller's data, no payment company notification is acted on unverified, and no money moves twice for
one bill.

## Step 5 — Pause for review before Testing

When the implementation is code-complete, stop and ask. Summarize what was built in each repository. Only
after approval, move the issue to `Testing`.

## Step 6 — Test until green

Following the [Testing Specification Document](../requirements/Testing%20Specification%20Document.md),
finish the tests for this use case (main flow and each applicable `AF-xx`) in every repository it touches,
run the suites, fix failures and rerun until everything passes. The intended commands, which the formal
documents confirm once the repositories are scaffolded:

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

Report the passing results and the coverage. **Do not open the pull requests yet: stop and ask.**

## Step 7 — Open the pull requests (after approval)

Push the branches and open a pull request into `develop` in each code repository, the back end's first when
the front end depends on a new API contract. Each pull request references the issue, explains the behavior,
the design choices and how it was tested, and waits for Jenkins' checks to pass. The `moneta-docs` pull
request marks the use case done in the README backlog, carries the website's documentation for it, and any
correction to the specifications the work brought up. Then hand off to the owner for review and merge.
Address review changes on the same branches and rerun the checks.

## Step 8 — Close out (after the owner merges)

After every pull request of the use case is merged and its branch deleted, ask before finishing, then
move the issue to `Done` and confirm it is closed.

---

## Branches and releases

Feature and fix branches start from `develop` and target `develop`; `develop` and `main` are protected in
all three repositories. Releases follow each repository's CONTRIBUTING.md: a CHANGELOG pull request into
`develop`, then a `release/x.y.z` branch and its pull request into `main`. Jenkins deploys a release and
waits for the owner's approval before production, then merges and tags it.

## Definition of Done

- [ ] Implemented on `feature/uc-##-use-case-name` branches from `develop`, one per repository touched.
- [ ] Main flow and every alternative flow implemented.
- [ ] Tests cover the use case at the right layers in each repository, per the Testing Specification.
- [ ] The full suites pass and `moneta-api`'s coverage stays at or above the floor.
- [ ] No card data reaches Moneta's servers, every request stays within its seller, and every payment
      notification is verified before it is acted on.
- [ ] The website's documentation covers what the use case changed for customers, sellers or developers.
- [ ] Every pull request was reviewed by the owner and merged, and its branch deleted.
- [ ] The issue is in `Done` and closed, and the README backlog shows the use case done.
