---
name: implement-quest
description: Implement the quest system in a given programming language, from research through independent review and documentation.
argument-hint: <language> [focus]
disable-model-invocation: true
---

# Implement the quest system in a new language

The developer names a target language, and optionally a focus such as a
feature to explore. If no language was given, ask for one.

Paths are relative to the repository root. Read `CLAUDE.md` first. Its
behavioral contract (rules R1, R2, ...) is mandatory, its priorities decide
trade-offs, and its repository boundaries apply throughout.

Design from the contract alone. Until stage 4, do not open `c/`, any other
implementation, or the root `README.md`, which describes existing designs.

Start in a fresh session where possible, since earlier conversations about
other implementations undermine an independent design. If this session already
has such context, tell the developer before starting and recommend a new one.

## 1. Research

- Pick a conventional directory name (C++ becomes `cpp`). If it already
  exists, stop and ask.
- Check the installed toolchain and its version. If it is missing, ask before
  installing anything.
- Using official documentation for that version, study the language's idioms,
  standard library, testing facilities, and distinctive features. Keep the
  links that matter.
- Do not guess at syntax or capabilities. Compile a small probe, outside the
  repository, for any feature you are unsure of.

## 2. Design

- Find the simplest idiomatic design that satisfies the contract. Justify each
  type, layer, or indirection beyond it. Estimate the length of the core, and
  explain anything well beyond 100 lines.
- Show the core types and operations, how callers distinguish rejection from
  success (R14), and which rules the compiler enforces and which are checked at
  run time. If an operation consumes its input, show how the quest survives
  rejection.
- Mention an alternative only if a reader would seriously consider it.
- Propose an experiment only if it teaches something specific to this language
  that the core cannot show, in a small separate file. Usually that means one
  or none. If a distinctive feature does not suit this problem, say so: that is
  worth learning too.
- **Stop here.** Present the design and wait for the developer to approve it
  and any experiment.

## 3. Implementation

- Build the approved quest and a short runnable demo. Use the language's usual
  tooling, but no project files or structure that something this small does not
  need.
- Keep the core in one file where that is natural, without presentation code.
  It must not depend on an experiment.
- Mark an experiment with a short comment starting `Experiment:` that names the
  conventional alternative.
- Ignore build artifacts in a `.gitignore` in the language directory.
- Before finishing, reread the core and remove whatever does not earn its
  place.
- If the approved design turns out not to work, return to the developer
  before replacing it with a substantially different one.

## 4. Verification

Write readable automated tests with the language's native facilities, or the
nearest equivalent, and cite the rule IDs they cover. Include:

- the name and initial state
- invalid names being rejected: empty, and only whitespace, including spaces,
  tabs, and newlines
- a valid name with surrounding whitespace being kept unchanged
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

Where the compiler rules out a violation, a run-time test is not needed. Check
that the forbidden code fails to compile, automatically if that is simple, and
otherwise once by hand.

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
- Fix contract violations, bugs, and false statements in comments or
  documentation, then repeat stage 4. Have the reviewer verify the fixes.
- Report other suggestions to the developer without applying them. If you
  disagree with a finding, say why.

## 6. Documentation

Write a `README.md` in the language directory, usually under 60 lines:

- the toolchain version, and how to run and test
- the few things about the design that are genuinely interesting for this
  language, with links to sources
- which rules the compiler enforces, which are checked at run time, and what is
  left to the caller
- the experiment, if there is one

Leave out whatever the code already says, and the history of how it was made.
Add the language to the table in the root `README.md`.

Finish by reporting what changed, the length of the core, the actual
verification results, which kind of review took place, open findings, and any
ambiguities found in the contract. Do not commit.
