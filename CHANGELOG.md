# Changelog

## [0.1.10](https://github.com/shqear93/rbzk/compare/rbzk-v0.1.9...rbzk/v0.1.10) (2026-12-15)


### Features

* adopt release-please workflow for automated gem releases ([73e378d](https://github.com/shqear93/rbzk/commit/73e378da9b1b984a290d28b04f284059a17f3712))


### Bug Fixes

* cut and pad user text fields by bytes, not characters ([34990d3](https://github.com/shqear93/rbzk/commit/34990d3e4d587fd27cdc7e14e21f8332369d435b))
* keep user records the right size with multi-byte names ([b2426c8](https://github.com/shqear93/rbzk/commit/b2426c823927590c7b0c852876ec0e9ca53ada41))
* write the 28-byte user record as 28 bytes ([f8f020d](https://github.com/shqear93/rbzk/commit/f8f020d5b16fb5735a2109e5c8c2f13e049cedf6))

## [0.1.0] - 2023-05-04

- Initial release
- Basic ZK protocol implementation
- Support for connecting to ZK devices (both UDP and TCP)
- Support for getting users and attendance logs
- Support for getting fingerprint templates
- Support for basic device operations (restart, poweroff, test voice)
- Support for getting and setting device time
- Support for clearing data and attendance logs
- Connection status checking with connected? method
