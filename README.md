# AppleIDFix

Fixes "Verification Failed" when signing in to an Apple ID on iOS 10.3.4 with the correct password.

## The problem

The login service, `akd`, talks to `gsa.apple.com`. It sets no User-Agent, so CFNetwork adds its default, which on iOS 10.3.4 is `akd/1.0 CFNetwork/811.5.4 Darwin/16.7.0`. Apple's server answers random requests carrying exactly that text with `503 Service Temporarily Unavailable`. A login needs several good answers in a row, so it nearly always fails, and iOS reports it as "Verification Failed" (`AKAuthenticationError -7003`).

Measured in December 2026 with dummy requests: 24 of 57 were refused with that User-Agent, and none of 101 with any other, including `Darwin/16.7.1`.

## The fix

The tweak loads only into `akd` and sends `akd/1.0` instead, for requests to `gsa.apple.com` that have no User-Agent of their own. The device model, iOS version and login data are unchanged.

| Hook | Covers |
|---|---|
| `-[AIASRequest initWithURL:data:clientInfo:proxiedClientInfo:companionClientInfo:]` | password exchange and app tokens |
| `-[AKURLSession beginDataTaskWithRequest:completionHandler:]` | the service's other requests |

The package restarts `akd` on install and removal. A LaunchDaemon restarts it once at boot, because it can start before Substrate.

## Compatibility

Developed on an iPhone 5 with iOS 10.3.4, where a test build with the same two hooks fixed the login. It installs on iOS 10.3 to 10.3.4. The default User-Agents of iOS 8.4.1, 9.3.5, 11.4.1, 12.5.7 and 13.7 were not refused, so those versions do not need it.

## Building

```sh
podman build -t appleidfix-build -f Containerfile .
podman run --rm -v "$PWD:/build:Z" appleidfix-build
```

`docker` works the same way. The `.deb` is written to `packages/`.

## License

MIT, see `LICENSE`.
