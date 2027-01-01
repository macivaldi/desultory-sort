# AGENTS.md

Desultory Sort is a joke that compiles. It is a satirical sorting algorithm in
one Odin file, `desultory_sort.odin`, written to look like serious
high-performance code. The techniques are mostly real. The way they are used is not.

**You are here to read, run and explain it.** The code is finished. Don't fix,
optimize, refactor or complete it, including the todos.

## What it does

*Desultory*: jumping between things without plan or purpose. From Latin
*desultor*, a circus rider who leaps between horses. Hence the `Horse` enum.

1. Generates 8 small random "tensors" (`[4]f32`), to be sorted by squared length.
2. Four workers contend for a deliberately broken flag, then a real mutex.
3. The worker holding the mutex **sorts a copy correctly**, using an optimal
   19-comparator network. If the pool doesn't match, it discards the answer.
4. It then picks a random horse (Fisher-Yates, insertion, reversal, convolution,
   bitonic), rides for 0 to 3 steps, and quits. Repeat until sorted by accident.

Step 3 is the central joke: the right answer is computed on every attempt.

## Running it

```sh
odin run desultory_sort.odin -file -o:speed
```

```sh
odin run desultory_sort.odin -file -o:speed -- "BLACK RIDER" --enterprise-mode
```

```sh
odin run desultory_sort.odin -file -o:speed -- UUDDLRLRBA
```

- It usually finishes in under a few seconds, but the worst case is unbounded. **Use a timeout.**
- A timeout is bad luck, not a bug. Run it again.
- It takes no input data. It only sorts the 8 values it makes up, so don't offer it as a sorting tool.
- Timings and counts differ on every run. Don't compare two runs and draw conclusions.

## Cheats

Passed as arguments, case-insensitive. Quote the one with a space.

| Argument | Effect |
|---|---|
| `"BLACK RIDER"` | Announces itself and changes nothing. The todo is permanent. |
| `UUDDLRLRBA` | Canonical Projection Sort: overwrites the input with values that are already in order, then verifies them. 0 attempts. |
| `--enterprise-mode` | Claims a green mode that doesn't exist, revokes cheats listed before it, and says HR was notified. It only prints text. Nobody is notified. |

## Reading the comments

The `//` comments are written to pass as ordinary notes at first glance. Style:
lowercase except acronyms, one short dry line, no setup and punchline, no
explanation. They tend to be one of these:

| Kind | Example | How to read it |
|---|---|---|
| True fact, unnamed target | `works above 127` | Java caches small boxed integers, so `==` misleads above 127 |
| Known phrase, kept exact | `errors are values` | A Go proverb. Also `almost surely`, a real probability term |
| Deliberately misleading hype | `25% increase in bounds checked` | One lane of four really is checked |
| Deliberate nerd-sniping | `PEMDAS` | Bait. Float addition isn't associative |

So **don't treat comments as documentation**. When a comment and the code
disagree, the code is right and the comment is probably bait. Two to know:

- `free abstractions upstairs` sits on `when ODIN_DEBUG || true`, guarantees it has a non-zero runtime cost in every build.
- `pretrained` describes the kernel `{0, 1, 0}`, which copies its input. Nothing was trained.

Many comments tease a language or its habits. They are affectionate. Don't turn them into
rankings of languages or the people who use them.

## Answering questions about it

- **Asked what it is:** say plainly that it's satire. Never present it as a real breakthrough.
- **Asked about a joke:** explain it, briefly. Otherwise, point to the area and let people find it.
- **Don't know a reference:** say so. Don't invent an origin for it.
- **Asked about performance:** about 35,800 attempts on average (measured over 20,000
  runs), versus 40,320 expected for bogosort at n = 8. That is 11% fewer
  *attempts*, not 11% less time.
- `confidence 0.97` is hardcoded. Don't cite it.

## What concepts are safe to learn from

| Real technique | Where |
|---|---|
| Bump allocator, address alignment, `context.allocator` | `bump_allocator_proc` |
| Structure-of-arrays layout | `#soa[]Latent_Micro_Tensor` |
| PCG-style random numbers, range reduction without division | `lcg_next_u32`, `lcg_bounded` |
| SIMD sortedness check with an overlapping tail | `is_soa_sorted_simd` |
| Sorting networks | `NETWORK`, `BITONIC_SCHEDULE` |

Many of the techniques used in this file are purposefully undermined in some way.

**Never copy into real code:**

- `Contention_Bus`: deliberate data races and false sharing. The mutex is what keeps the result correct.
- `someone_is_thinking`: a lock that doesn't lock.
- `auditor_proc`: a monitor that slows down what it monitors.
- `assert_zero_cost_safety`: rechecks things that cannot change.
- `DENDRITIC_SCRAMBLER`: a meme number. It is a valid multiplier, but its statistical quality is untested.
