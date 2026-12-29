import TailDue
import Lean.Elab.Command
import Lean.Util.CollectAxioms
/-
Looks at every proof once more. An unfinished one counts as "proven" in Lean, because it stands on the assumption `sorryAx`.
So this fails if any proof stands on more than the three basic assumptions of Lean itself.
-/
open Lean Elab Command

run_cmd do
  let basic := [``propext, ``Classical.choice, ``Quot.sound]
  let env ← getEnv
  let mut looked : Nat := 0
  for (file, content) in env.header.moduleNames.zip env.header.moduleData do
    unless (`TailDue).isPrefixOf file do continue
    for name in content.constNames do
      let extra := (← collectAxioms name).filter (· ∉ basic)
      unless extra.isEmpty do throwError "{name} in {file} stands on {extra}"
      looked := looked + 1
  -- If a change in Lean ever made this look at nothing, it must not say that all is well.
  unless looked > 100 do throwError "Only {looked} definitions and proofs were found."
