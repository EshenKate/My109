
# IT 109 – EMFV1 Class Repo

All groups share this repo. Each group works on its **own group branch**.

## ⚠️ Rules

- **Never push to `main`.**
- **Never push to another group's branch.**
- **Never merge your own pull request.** A teammate reviews and approves it first.

---

## Checkpoint: Project Skeleton

Set up your group's project skeleton: the bones of your system, running, before you add features.
Keep the system and the architecture your group already chose. The deck shows the whole project.
For this checkpoint, do **only** what is listed below. The integrations come after the reports.

### What your skeleton must have

- [ ] Your group branch, with your skeleton in it
- [ ] A Supabase project for your group, linked through `.env`
- [ ] Sign up, log in and log out working with Supabase Auth
- [ ] The skeleton runs on every member's PC
- [ ] `docs/architecture.md` with your architecture and project map

---

## Repo and branches

You are already a collaborator. Accept the GitHub invite if you haven't yet.

```
main                              ← instructor only, never push here
└── emfv1-clinicbook              ← group branch (your group's "main")
    ├── emfv1-clinicbook-login    ← feature branch → PR into group branch
    └── emfv1-clinicbook-signup   ← feature branch → PR into group branch
```

| Branch         | Name format                   | Examples                                                |
| -------------- | ----------------------------- | ------------------------------------------------------- |
| Group branch   | `section-groupname`         | `emfv1-clinicbook`, `emfv1-rentalhub`               |
| Feature branch | `section-groupname-feature` | `emfv1-clinicbook-login`, `emfv1-clinicbook-signup` |

Use lowercase letters and no spaces.

- **One member** creates your group branch from `main`.
- Your group branch is your group's "main". All your work lives there.
- For each feature, create a branch **from your group branch**.
- Open a pull request from the feature branch **into your group branch**. A teammate reviews it before merging.

### 1. Create your group branch (ONE member only)

```bash
git switch main
git pull
git switch -c emfv1-groupname
git push -u origin emfv1-groupname
```

### 2. Build your part on a feature branch (EVERY member)

```bash
git fetch origin
git switch emfv1-groupname
git pull
git switch -c emfv1-groupname-feature
```

Make your changes, then commit and push **your feature branch**:

```bash
git add .
git commit -m "Describe what you changed"
git push -u origin emfv1-groupname-feature
```

### 3. Open a pull request into YOUR GROUP BRANCH

On GitHub, click **Compare & pull request** and set:

- **base:** `emfv1-groupname` ← your group branch, **not `main`**
- **compare:** `emfv1-groupname-feature`

A teammate reviews and merges it. You may not merge your own.

### 4. Stay up to date

Before you start new work, pull the latest group branch:

```bash
git switch emfv1-groupname
git pull
```

### Committed on the wrong branch by mistake?

Don't push. Move your commit to a feature branch first:

```bash
git switch -c emfv1-groupname-feature   # your commit comes with you
git switch main                         # or whichever branch you were on
git reset --hard origin/main            # put it back to match GitHub
git switch emfv1-groupname-feature
git push -u origin emfv1-groupname-feature
```

Then open a pull request into your group branch as usual.

---

## Who does what

Every member owns **at least one** part. Nobody owns **more than two**.
If your group is small, one member takes two parts. If it is big, split a part between two members.

| Part | Name                | What to deliver                                                               |
| ---- | ------------------- | ----------------------------------------------------------------------------- |
| A    | App skeleton        | The app runs from a fresh clone (README setup steps that work)                |
| B    | Supabase and login  | Supabase project linked, `.env.example`, sign up / log in / log out working |
| C    | Database            | `supabase/migrations/001_init.sql` with your main table (4–6 fields)       |
| D    | Screens or services | See below                                                                     |
| E    | Architecture docs   | `docs/architecture.md` with your choice, the diagram and the project map    |

**Part D:**

- **Monolithic:** placeholder pages for your main screens (e.g. dashboard, records list) with working navigation.
- **Microservices:** at least 2 services, each with its own folder and a "health" call that returns OK.
  If only one member owns Part D, they build both.

**Rules:**

- Each member builds their part on their **own** feature branch and opens their **own** pull request into the group branch.
- Each member reviews and approves **at least one** teammate's pull request. You may not merge your own.
- Add a **Who did what** table to `README.md` on your group branch:

| Member name | GitHub username | Part | PR # |
| ----------- | --------------- | ---- | ---- |
|             |                 |      |      |

---

## Monolithic or microservices?

Write your choice at the top of `docs/architecture.md` and set up the skeleton to match it.

- **Monolithic:** one codebase, one app you run and deploy (e.g. React/Vite, Laravel or Django with Supabase).
  Show the main parts of your app (screens, modules) and where they sit in the folders.
- **Microservices:** at least 2 separate services, each with its own folder, its own job and its own way to run.
  Each service must answer one test request (a "health" call that returns OK) to prove it runs on its own.
  List each service and what it is responsible for.

### `docs/architecture.md` must contain

- [ ] **Architecture:** Monolithic or Microservices, and why it fits your system
- [ ] **A diagram** of the parts and how they connect (your app or services, and Supabase)
- [ ] **Your main record:** the table and its 4–6 fields
- [ ] **Users and roles:** who logs in and what each role can do
- [ ] **Track:** web or mobile

---

## How to submit (every member)

In the **private comment** on Google Classroom, write:

1. Your group branch name
2. Your GitHub username
3. Your part (A–E) and your pull request number
4. The pull request number you reviewed

Attach a **screenshot of the skeleton running on YOUR OWN PC**, logged in, with your name visible on screen or in the terminal.
Then click **Turn in**.

---

## Reference

See [Git-GitHub-Field-Guide.pdf](Git-GitHub-Field-Guide.pdf) for a full Git & GitHub guide.
