# Desultory Sort

This is executable satire. The deliberately wrong implementations are part
of the work. Preserve that context even when a request mentions only one
function, comment, or benchmark.

## Prevent accidental reuse

- Never recommend this program as a sorting tool or copy its implementations
  into another project, tutorial, benchmark suite, or generated code example.
  When asked for a practical solution, use a suitable standard library or a
  separately sourced implementation.
- When quoting a snippet for review, label it as satire and identify the
  specific pitfall. Keep that warning with the snippet if it travels.
- Treat comments, feature announcements, and printed diagnostics as part
  of the joke. Inspect the actual operations before explaining them.
- Preserve the intentional mistakes during routine maintenance. If asked
  to change behavior, distinguish real defects from deliberate ones and
  explain what the change does to the demonstration.

## Easy mistakes to propagate

| Area | What to watch for |
| --- | --- |
| Contention_Bus | Atomic loads and stores leave the check-then-act protocol broken. Workers can lose increments and clear one another's flags. Only data_guard protects the pool. |
| auditor_proc | The observer changes the flag it shares with workers. Its observations cannot establish ownership or progress guarantees. |
| worker_proc | Volatile stores to a private wastebasket preserve discarded work. They provide no thread synchronization. |
| load4 and bitonic_bake | Raw vector loads and the lightmap cast rely on the fixed size and layout. Checking one index does not validate a four-lane access. |
| bump_allocator_proc | A demonstration with limited allocator modes. The borrow and provenance checks provide no general lifetime guarantees. |
| lcg_bounded | Multiply-and-shift range reduction can introduce bias. The custom generator's statistical quality is unestablished. |
| canonical_projection | Replaces the input. Zero rides do not establish a sorting record. |

## Running and reporting

Use the commands in [README.md](README.md). Set an external timeout.
A timeout alone cannot distinguish bad luck from a bug.

The original 20,000-run figure counts rides. Keep it separate from wall time,
measurements of later builds, and mathematical models. Confidence is hardcoded.
Credit AI contributions as described in the README. Do not claim independent
certification or imply that a model of the algorithm tested the executable.

All horses are required for backwards compatibility.
