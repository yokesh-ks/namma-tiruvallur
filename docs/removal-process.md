# Removal process (draft)

Target: a profile is gone from the live site within 48 hours of the request (FR-28).

1. The consent owner receives the request. No reason is needed. The contact address is not yet decided; a public issue tracker is not suitable, as it would expose the person asking.
2. Delete the person's entry from `game/data/people.json` (do not only mark it `archived`: the file is shipped with the site).
3. Commit, then rebuild and redeploy the game and the directory.
4. Check the live directory and 3D town no longer show the profile, and clear any host or CDN cache.
5. Tell the person it is done. Keep a private note of the request and removal dates.

The repository is public, so earlier versions stay in git history. If the person asks for that to be removed too, the history must be rewritten, which needs the repository owner.

Also check for expired consent once a month and remove those profiles.
