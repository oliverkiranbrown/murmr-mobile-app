# App (to be named...)

A new Flutter project to make it easier to socialise with your mates in the fragmented world we all live in ❤️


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

