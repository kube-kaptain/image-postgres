# Image Postgres

The official Postgres image retagged for stable use within projects and a
predictable chooseable and visible upgrade path.


## Rationale

Docker pushes an upstream tag such as `18.7-trixie` again whenever it rebuilds
the image. Projects that try to pin that tag with a digest and verify the two
actually match fail on a mismatch every day or two. This slows development
progress and introduces supply chain risk and layer caching issues in end use.


## Versioning

The version is Postgres's own, from `sourceTag` in `KaptainPM.yaml`, plus a
build counter: `18.7` produces `18.7.1`, `18.7.2`, etc.

`sourceTag` is the upstream tag with the digest of the image to retag on the
end of it. To take in what upstream has rebuilt, set that digest to the one
the tag names now. To move to a newer Postgres, change the tag and the digest
together.


## Consumption

As with all publicly available images, it is okay to use this when getting
started. Once up and running, mirror it yourself, or fork this repo and build
it under your own control.
