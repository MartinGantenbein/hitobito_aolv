# TODO

- [x] Upgrade core to 2.11.22.
- [x] Enable managed-person access, including its API, without self-service creation.
- [x] Investigate whether a `household_read` permission could safely be granted to members without 2FA.
- [ ] Analyse whether the Leader role is in use and decide whether it can be removed.
- [ ] Discuss event-entry link scope and authentication with core maintainers.
- [ ] Afterwards, decide whether session- or token-level 2FA proof is needed.
- [ ] If missing-attribute errors occur, evaluate the partial-person cache (`feature/2fa-permissions-partial-cache`).
