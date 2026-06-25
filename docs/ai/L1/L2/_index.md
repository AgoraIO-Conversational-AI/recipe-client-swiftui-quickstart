# Deep Dives Index

| Document                                                  | Summary                                                                                      | Load When                                                                         |
| --------------------------------------------------------- | -------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------- |
| [session_lifecycle.md](session_lifecycle.md)              | Full iOS connect sequence: `getConfig` → RTC join → RTM login → toolkit subscribe → `startAgent` → teardown | Touching AgoraSession, RTM subscription ordering, or connect/disconnect flow     |
| [spm_dependency_setup.md](spm_dependency_setup.md)        | Why the local `AgoraRtm` SPM package exists, the `aosl` name clash, and how to update it     | Upgrading Agora SDKs, adding a new SPM dependency, or debugging xcodebuild errors |
