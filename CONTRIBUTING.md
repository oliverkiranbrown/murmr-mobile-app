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

## 2. No slop code!

When writing code, don't offload your thinking and understanding to an LLM. Sure, asking questions is helpful, but don't just copy-paste code [or use Github Copilot](https://news.ycombinator.com/item?id=44127739). Make sure you write every line yourself. 'Vibe coding' this project will result in a terrible, bug-ridden nightmare. Be creative! Think! It's good for the soul. 

## 3. UI Components

If you're creating a reusable component, please build up the `/ui` folder. We'll formalise this as soon as the app UI is more built out. 

## 4. Git Workflow

Whilst in development, we'll use a simple branching methodology. 
- **Main branch** (`main`) is the only permanent branch.
- **Feature branches** are created from `main` for each issue/feature.
- Feature branches are merged back into `main` when complete.
- There is no `dev` branch; all work is branched directly from `main`.

### Picking up an issue

Once you've identified/created a task to work on from the [issues board](https://github.com/oliverkiranbrown/app-to-be-named), do the following:

1. Pull the latest changes from `main` locally

```sh
git checkout main
git pull origin main
```

2. Create a new branch for the feature either directly from the issue board, or in the command line via

```sh
git checkout -b feature/<issue-number>-short-description
```

e.g.

```sh
git checkout -b feature/42-add-login-button
```
### Working on the branch

2. Commit the changes to your branch and push to remote to backup your work

```sh
git add .
git commit -m "Add initial login button UI"
git push -u origin feature/42-add-login-button
```

3. ![Important] While working `main` may be updated. To sync your branch, run

```sh
git checkout main 
git pull origin main
git checkout feature/42-add-login-button
git merge main
# resolve any conflicts if needed
git push
```

### Integrating your branch back into the codebase

4. Once the feature is complete, merge back into main

```sh
git checkout main
git pull origin main
git merge feature/42-add-login-button
git push origin main
```

5. To keep the workspace clean, delete your feature branch locally and in the remote

```sh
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
   commit id: "Hotfix on main"
   merge feature/42-add-login-button id: "Merge login button feature"
   branch feature/43-add-signup
   commit id: "Start signup feature"
   commit id: "Add signup form"
   checkout main
   merge feature/43-add-signup id: "Merge signup feature"

```

## Recommended VScode extensions

- [Pull Request Support](https://marketplace.visualstudio.com/items?itemName=GitHub.vscode-pull-request-github) - never leave the IDE!
- [Mermaid support in markdown](https://marketplace.visualstudio.com/items?itemName=bierner.markdown-mermaid)
- [Git Lens](https://marketplace.visualstudio.com/items?itemName=eamodio.gitlens) to easily see who committed what when.