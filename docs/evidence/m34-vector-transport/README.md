# M3.4 Vector Fields transport

Run `TMPDIR=/private/tmp/ CREATIVE_MATH_ARTIFACTS=$PWD/docs/evidence/m34-vector-transport ./scripts/verify.sh check`.

All four fields × Euler/RK4 reproduced the entire manual time and position history after pause, step and catch-up beyond the limit. Swift Testing reported 111 tests, 8 skipped (Metal unavailable), zero failures. Release packaging and strict signature passed. Command Line Tools only. No desktop, animation or sustained timing review.
