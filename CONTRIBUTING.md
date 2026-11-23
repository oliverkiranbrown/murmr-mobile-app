# Contribute to app

Please follow these basic principles:

## 1. Document Everything!

We are using [dartdoc](https://pub.dev/packages/dartdoc) to comment our code. This is a package that keeps the documentation with the code, making it easy to pickup and continue others work. 

You can spin up a local server to view the documentation via

```sh
$ dart pub global activate dhttpd
$ dart pub global run dhttpd --path doc/api
```

Please see the following resources for more infomation. 
- [Style Guide](https://dart.dev/effective-dart/documentation)
- [Why writing docs is important](https://blog.anmolthedeveloper.com/dear-future-me-a-flutter-devs-guide-to-writing-code-docs-without-crying-later)

## 2. UI Components

If you're creating a reusable component, please build up the `/ui` folder. We'll formalise this as soon as the app UI is more built out. 

## 3. Git Workflow

`main` must stay releasable at all times, so all work happens on short-lived
feature branches and lands via Pull Request. **Never commit or merge directly to
`main`.**

- **`main`** is the integration branch. It must always pass `flutter analyze` and
  `flutter test`.
- **`feature/<issue-number>-<short-description>`** branches are created from
  `main`, one per issue.
- **`release`** is the deployment branch: pushing to it triggers the iOS beta
  deployment (`.github/workflows/beta.yaml`). Only merge into `release` when you
  intend to ship a beta.

### Picking up an issue

Once you've identified/created a task to work on from the
[issues board](https://github.com/oliverkiranbrown/murmr-mobile-app/issues), do
the following:

1. Pull the latest changes from `main` locally

```sh
git checkout main
git pull origin main
```

2. Create a new branch for the feature

```sh
git checkout -b feature/<issue-number>-short-description
```

e.g.

```sh
git checkout -b feature/42-add-login-button
```

### Working on the branch

3. Commit the changes to your branch and push to remote to back up your work

```sh
git add .
git commit -m "feat: add login button UI"
git push -u origin feature/42-add-login-button
```

4. While you work, `main` may move. Merge `main` into your branch to stay current

```sh
git checkout main
git pull origin main
git checkout feature/42-add-login-button
git merge main
# resolve any conflicts if needed
git push
```

### Integrating your branch back into the codebase

5. Open a Pull Request targeting `main`. PRs are reviewed before merge — do
   **not** merge locally and push.

```sh
gh pr create --base main --head feature/42-add-login-button
```

6. Once the PR is approved and CI is green, merge it on GitHub, then clean up the
   branch locally and in the remote

```sh
git checkout main
git pull origin main
git branch -d feature/42-add-login-button
git push origin --delete feature/42-add-login-button
```

### Visual Representation

```mermaid
gitGraph
   commit id: "Initial commit on main"
   branch feature/42-add-login-button
   commit id: "Start login button feature"
   commit id: "Add initial UI"
   commit id: "Add validation logic"
   checkout main
   branch feature/43-add-signup
   commit id: "Start signup feature"
   commit id: "Add signup form"
   checkout main
   merge feature/42-add-login-button id: "PR #7: login button"
   merge feature/43-add-signup id: "PR #8: signup"
```

Every PR must pass CI (analyze + test + file-length check) before it can merge.

## Recommended VScode extensions

- [Pull Request Support](https://marketplace.visualstudio.com/items?itemName=GitHub.vscode-pull-request-github) - never leave the IDE!
- [Mermaid support in markdown](https://marketplace.visualstudio.com/items?itemName=bierner.markdown-mermaid)
- [Git Lens](https://marketplace.visualstudio.com/items?itemName=eamodio.gitlens) to easily see who committed what when.