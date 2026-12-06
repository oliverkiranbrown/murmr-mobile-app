# Murmr - Mobile App

A new Flutter project to make it easier to socialise with your mates in the fragmented world we all live in ❤️


## Part of Murmr

- [murmr-website](https://github.com/oliverkiranbrown/murmr-website) — the marketing + waitlist site
- [murmr-ess-backend](https://github.com/oliverkiranbrown/murmr-ess-backend) — the Matrix homeserver this app talks to, deployed on a VPS or a single-node Kubernetes cluster
- [murmr-local-dev-ess](https://github.com/oliverkiranbrown/murmr-local-dev-ess) — the backend for local development only

For local development use `murmr-local-dev-ess`; for anything real, use `murmr-ess-backend`.

## Dev Set-up

Go to the ESS readme and follow the instructions to spin up the ESS via `kubectl` on Rancher Desktop. This process will generate some certificates for this site using `mkcert`.

For development on iOS, the iPhone Emulator's default CA doesn't include `mkcert`, so the connection to the server cannot be approved. 

Run

```sh
mkcert -CAROOT
openssl x509 \
  -in "$(mkcert -CAROOT)/rootCA.pem" \
  -out ~/Desktop/mkcert-rootCA.cer \
  -outform DER
```

To grab the `mkcert` CA, convert it to an iOS compatable `.cer` file. Then drag and drop this into your emulator and check that the new cert is installed by checking Settings > General > About > Certificate Trust Settings to check that a new CA has been added. You should now be able to visit `https://murmr.localhost/` in safari without an issue and connect to ESS. 

## Spinning up dev infrastructure

Clone the [infrastructure repo](https://github.com/oliverkiranbrown/murmr-ess-backend), download [Rancher Desktop](https://rancherdesktop.io) and [K9s](https://k9scli.io) and then follow the following core steps:

### 1. Pull up terminal and k9s 

A nice TUI to view whats going on. Run `k9s -A` to view the TUI and delete the current ESS deployment with

```sh
kubectl delete namespace ess
```

You should see all the [[Docker|containers]] shut down. 

### 2. Set contexts

Run `kubectl config get-contexts` to see where you're at. You can `kubectl config` and then press tab to view, delete or set your contexts. We want `kubectl config get-contexts` and see something like


```
CURRENT   NAME              CLUSTER           AUTHINFO          NAMESPACE

rancher-desktop   rancher-desktop   rancher-desktop
```

### 3. Create namespace

```sh
kubectl create namespace ess
```

### 4. Create certs

We can use `mkcert` for local dev certifications. These need to be passed over to the emulator. See their repo for details. So run the script that's built for us. 

```
bash ./build-certs.sh demo-values/hostnames.yaml demo-values
```

### 5. Run Setup

```
cd demo-values && helm upgrade --install --namespace "ess" ess oci://ghcr.io/element-hq/ess-helm/matrix-stack -f hostnames.yaml -f tls.yaml -f auth.yaml -f mrtc.yaml --wait && cd -
```

### 6. Create Admin User

Run the following command, and select "Set the admin status", "Set Password", and then "Create the user".

```
kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- mas-cli manage register-user
```

## Troubleshooting

You may need to reset the context and restart\

```bash
kubectl config get-contexts
kubectl config use-context rancher-desktop
```

More details can be found in [backend repo](https://github.com/oliverkiranbrown/murmr-ess-backend).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for the coding and documentation
conventions, and [CLAUDE.md](CLAUDE.md) for the architecture (Matrix room types,
state-event tuples and the constraints around them).

All work happens on a `feature/<issue-number>-<short-description>` branch created
from `main` and lands via Pull Request — **never commit or merge directly to
`main`**. Every PR must pass CI (`flutter analyze --fatal-infos --fatal-warnings`,
`flutter test`, and the file-length check). Pushing to the `release` branch
triggers the iOS beta deployment.

## Deployment

We are using `fastlane` to create our deployment pipeline. Once you're ready to push a version into beta testing via TestFlight / Google Play console, you should try to build the app locally first. This will avoid wasting precious compute time with Github actions.

### iOS

On a mac, 

1. From root, `cd` into `ios`.
2. Run `bundle install` so you can manage your gems (packages on MacOS) efficiently via the `Gemfile`.
3. Run `bundle exec fastlane beta` to kick of the beta deployment pipeline locally.
4. Once this has run successfully, commit your changes and `git push`. This will trigger an automated Github actions workflow to deploy the app as a beta release on TestFlight. 