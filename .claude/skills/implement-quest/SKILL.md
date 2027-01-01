---
name: implement-quest
description: Implement the quest system in a given programming language, from research through independent review and documentation.
argument-hint: <language> [focus]
disable-model-invocation: true
---

# Implement the quest system in a new language

The developer names a target language, and optionally a focus such as a
feature to explore. If no language was given, ask for one.

Paths are relative to the repository root. Read `CLAUDE.md` first: its
behavioral contract (rules R1, R2, ...) is mandatory and its repository
boundaries apply throughout.

Design from the contract alone. Until stage 4, do not open `c/`, any other
implementation, or the root `README.md`, which describes existing designs.

Start in a fresh session where possible. Context from an earlier conversation,
especially one that has read or discussed another implementation, undermines
an independent design. If this session already has such context, tell the
developer before starting stage 1 and recommend a new session. If they prefer
to continue, record it in the documentation.

Label every notable decision as one of:

- **Contract**: required by a rule. Cite its ID.
- **Idiom**: what an experienced user of this language would normally do.
- **Experiment**: chosen for its teaching value. Name the conventional
  alternative.

## 1. Research

- Pick a conventional directory name (C++ becomes `cpp`). If it already
  exists, stop and ask.
- Check the installed toolchain and its version. If it is missing, ask before
  installing anything.
- Using official documentation for that version, study the language's design
  philosophy, idioms, standard library, testing facilities, and distinctive
  features. Keep the links.
- Do not guess at syntax or capabilities. Compile a small probe, outside the
  repository, for any feature you are unsure of.

## 2. Design

- Explore how the language could model the quest. Where alternatives differ
  in a way worth learning from, compare them. Do not invent weak ones to fill
  out a comparison.
- Start from the simplest idiomatic design and justify each addition to it.
  Estimate the length of the primary implementation, and explain anything well
  beyond 100 lines.
- Recommend a design. Show its core types and operations, how callers
  distinguish rejection from success (R14), and which rules are enforced at
  compile time and which at run time.
- Enforce the name and initial state (R1, R2) as `CLAUDE.md` describes.
- If an operation consumes its input, show how the quest survives rejection.
- Propose experiments that would teach something specific to this language.
  There is no quota, and none is a valid answer. An experiment may be
  impractical in production, but must teach enough to justify its complexity.
  Say whether it fits in the primary implementation or belongs in a separate
  file. Mention tempting features that you left out, and why.
- **Stop here.** Present the design and wait for the developer to approve it
  and choose the experiments.

## 3. Implementation

- Build the approved quest module and a runnable demo, using the language's
  usual project layout and tooling. Keep presentation out of the core model
  where that is natural.
- Keep the primary implementation in one file where that is natural. It must
  not depend on separate experiments.
- Mark each experiment in the code with a short comment starting
  `Experiment:`.
- Ignore build artifacts in a `.gitignore` in the language directory.
- If the approved design turns out not to work, return to the developer
  before replacing it with a substantially different one.

## 4. Verification

Write automated tests with the language's native facilities, or the nearest
equivalent, and cite the rule IDs they cover. Include:

- the name and initial state
- every normal progression
- skipped, backward, and same-state transitions
- setting Botched directly
- botching from every allowed state, and recovery to the exact prior state
- botching a botched quest, and unbotching one that is not botched, both after
  an earlier botch and when it was never botched
- blocked progress while botched
- every operation on a completed quest
- rejection being distinguishable, and leaving the quest unchanged
- independence of multiple quests

Where the language makes a violation unrepresentable, show that the forbidden
code fails to compile, if practical, instead of writing a run-time test.

Break several rules on purpose in a temporary copy, with its own build
directory, and confirm that the tests notice.

Run the formatter, compiler or linter, tests, and demo. Then read `c/` and
compare observable behavior. If C and the contract disagree, follow the
contract and report the difference.

## 5. Independent review

- Prefer a review in a new session, separate from this one. Give it the
  instructions in `.claude/agents/quest-reviewer.md`, the language, and the
  directory, but not your reasoning or the developer's requests.
- Starting a fresh agent from this session is the next best choice. Make sure
  that it does not inherit this conversation.
- If you can do neither, ask the developer to start the review. Do not review
  your own work and call it independent.
- Report which kind of review took place, and any context that the reviewer
  turned out to have.
- Fix contract violations, bugs, and false statements in comments or
  documentation, then repeat stage 4. Report other suggestions to the
  developer without applying them. If you disagree with a finding, say why.

## 6. Documentation

Write a `README.md` in the language directory covering:

- the toolchain version, and how to build, run, and test
- a tour of the design and its noteworthy language features, with sources
- how each contract rule is enforced: by construction, at run time, or by
  convention
- idioms and experiments, listed separately
- alternatives considered, where they are instructive

Keep it short, usually under 80 lines. Explain decisions, not what the code
already says.

Add the language to the table in the root `README.md`.

Finish by reporting what changed, the actual verification results, open
review findings, and any ambiguities found in the contract. Do not commit.
