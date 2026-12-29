#!/bin/zsh
# Lets Lean check the proofs about the app's rules, and then checks that the app follows the rules that were proven.
# Lean is only needed for this, never for the app. Get version 4.37.1 from https://github.com/leanprover/lean4/releases
# and unpack it in ~/.local/share/lean, or have `lake` on the path.
cd "$(dirname "$0")/.."
bin=(~/.local/share/lean/lean-4.37.1-*/bin(N))
(( $#bin )) && export PATH="$bin[1]:$PATH"
command -v lake > /dev/null || { echo "Lean is not on this Mac. The first lines of this script say where to get it."; exit 1; }
cases="$(mktemp -d)/cases.json"
trap 'rm -rf "${cases:h}"' EXIT

# Both at the same time, because they have nothing to do with each other.
(cd TailDueKit && TAILDUE_PROOF_CASES="$cases" swift test --filter ProofComparison > "$cases.log" 2>&1) & asking=$!
(cd proofs && lake build --quiet && lake env lean Audit.lean) || { wait $asking; echo "A proof does not hold."; exit 1; }
wait $asking && [[ -s "$cases" ]] || { cat "$cases.log"; echo "The app's own rules could not be asked."; exit 1; }
proofs/.lake/build/bin/compare "$cases" || { echo "The app and the proofs do not follow the same rules."; exit 1; }
echo "Every proof holds, and the app gave the same answer every time."
