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

When writing code, don't offload your thinking and understanding to an LLM. Sure, asking questions is helpful, but don't just copy-paste code [or use Github Copilot](https://news.ycombinator.com/item?id=44127739). 'Vibe coding' this project will result in a terrible, bug-ridden nightmare. Be creative! Think! It's good for the soul. 

## 3. UI Components

If you're creating a reusable component, please build up the `/ui` folder. We'll formalise this as soon as the app UI is more built out. 