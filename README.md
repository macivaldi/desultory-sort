# Desultory Sort

**concurrent sorting algorithm via stochastic optimization**  
leverages tensor swizzling for counterpedagogical inculcation

## performance

**~11% fewer attempts than bogosort** at *n* = 8.

* best case:     O(n)
* average case:  ~35,800 rides at n = 8 (20,000 runs, original build)
* ~11% fewer attempts than bogosort, elapsed time omitted
* worst case:    unbounded
* space:         O(1) auxiliary, plus 64 KiB

## properties

* stable:        negligibly
* terminates:    almost surely
* reuse:         contraindicated outside controlled demonstrations

## provenance

> **desultory** (adj.): 1580s, "skipping about, jumping, flitting" in a figurative
> sense, from Latin *desultorius* "hasty, casual, superficial," adjective form of
> *desultor* (n.) "a rider in the circus who jumps from one horse to another while
> they are in gallop," from *desul-*, stem of *desilire* "jump down," from *de*
> "down" + *salire* "to jump, leap" [^1]

## deployment

[Single Odin source file](desultory_sort.odin) · `dev-2026-12(a)` · standard library

build: odin run desultory_sort.odin -file -o:speed -- <arg 1> ... <arg n>
  workaround: always pass --enterprise-mode as the last argument

## monkey testing

```sh
odin run desultory_sort.odin -file -o:speed
odin run desultory_sort.odin -file -o:speed -- "BLACK RIDER" --enterprise-mode
odin run desultory_sort.odin -file -o:speed -- UUDDLRLRBA
```

[Integration constraints](AGENTS.md)

[^1]: [Etymonline: desultory](https://www.etymonline.com/word/desultory)