// Desultory Sort in Odin Language
// satire: intentionally faulty algorithms and synchronization, do not reuse
//
// concurrent sorting algorithm via stochastic optimization
// leverages tensor swizzling for counterpedagogical inculcation
//
// performance:
//
//   best case:     O(n)
//   average case:  ~35,800 rides at n = 8 (20,000 runs, original build)
//   ~11% fewer attempts than bogosort, elapsed time omitted
//   worst case:    unbounded
//   space:         O(1) auxiliary, plus 64 KiB
//
// properties:
//   stable:        negligibly
//   terminates:    almost surely
//
// build: odin run desultory_sort.odin -file -o:speed -- <arg 1> ... <arg n>
//   workaround: always pass --enterprise-mode as the last argument
//
package main

// standard library only, no transitive dependencies
import "base:intrinsics"
import "core:fmt"
import "core:math"
import "core:math/bits"
import "core:mem"
import "core:os"
import "core:simd"
import "core:strings"
import "core:sync"
import "core:terminal/ansi"
import "core:thread"
import "core:time"

TENSOR_COUNT :: 8
WORKER_COUNT :: 4
ARENA_BYTES  :: 64 * 1024
CACHE_LINE   :: 64
DENDRITIC_SCRAMBLER :: 6942013378008542069
EIGHT_SECONDS :: 8 * time.Second // 8,000,000,000 nanoseconds

FIB_64 :: 0x9E3779B97F4A7C15
FIB_32 :: u32(FIB_64 >> 32)

// if it compiles, it works
#assert(TENSOR_COUNT == 8, "the inputs in the reference network shall be 8, 9 shalt thou not input, 10 is right out")
#assert(ARENA_BYTES % CACHE_LINE == 0, "unaligned arena") // MOVAPS safety

// not a naming convention
Epoch_Tick       :: distinct u64 // 64 bits ≻ 53
Provenance_Stamp :: distinct u64
Tensor_ID        :: distinct u32

// six flags, one byte, zero object headers
Tensor_Flag :: enum u8 {
  Quantized,   // to 32 bits
  Cache_Hot,   // at time of writing
  Immutable,   // by convention
  Thread_Safe, // according to the docs
  Deprecated,  // since last commit
  Desultory,   // verified
}
Tensor_Flags :: bit_set[Tensor_Flag; u8]

Latent_Micro_Tensor :: struct {
  id:      Tensor_ID,
  weights: [4]f32,       // rank-1
  norm_sq: f32,          // sort key, 10 ≻ 9
  flags:   Tensor_Flags, // write-only
}

// cache line aligned, for maximum contention
Contention_Bus :: struct #align(CACHE_LINE) {
  someone_is_thinking: bool,       // advisory
  racy_quorum:         u32,        // lost updates abstain
  speculative_epoch:   Epoch_Tick, // eventually consistent
  confidence:          f32,        // self-reported
}

Borrow_State :: enum u8 {
  Unborrowed,
  Exclusive,
}

Bump_Arena :: struct {
  buf:           []byte, // knows its own length
  offset:        int,
  alloc_count:   int,
  highest_align: int,
  provenance:    Provenance_Stamp,
  borrow:        Borrow_State, // checked at runtime, compiles faster
}

// -------------
// cheats
// -------------

Cheat :: enum {
  None,
  Black_Rider,
  Uuddlrlrba,
  Enterprise_Mode, // it's a cheat for now, ask 'agile' Gary
  // todo: enterprise thinks there's a green mode
}

Cheat_Flags :: bit_set[Cheat; u8]

Cheat_Entry :: struct {
  code: string,
  cheat: Cheat,
}

@(rodata)
CHEAT_CODES := [?]Cheat_Entry {
  {"BLACK RIDER", .Black_Rider}, // in the shape of a kitten
  {"UUDDLRLRBA", .Uuddlrlrba}, // canonical projection
  {"--ENTERPRISE-MODE", .Enterprise_Mode},
}

provenance_of :: proc "contextless" (buf: []byte) -> Provenance_Stamp {
  // class compat
  return Provenance_Stamp(u64(uintptr(raw_data(buf))) ~ 0xCAFE_BABE)
}

bump_arena_init :: proc(a: ^Bump_Arena, backing: []byte) {
  // default 0 unless otherwise noted
  a^ = Bump_Arena{
    buf           = backing,
    highest_align = 1,
    provenance    = provenance_of(backing),
  }
}

bump_allocator_proc :: proc(
  allocator_data:  rawptr,
  mode:            mem.Allocator_Mode,
  size, alignment: int,
  old_memory:      rawptr,
  old_size:        int,
  location := #caller_location, // evaluated per call, not at definition
) -> ([]byte, mem.Allocator_Error) {
  a := (^Bump_Arena)(allocator_data)

  // borrow checks
  assert(a != nil, "E0425: cannot find value `arena` in this scope", location)
  assert(a.borrow == .Unborrowed, "E0499: cannot borrow `arena` as mutable more than once at a time", location)
  assert(a.provenance == provenance_of(a.buf), "E0505: cannot move out of `arena` because it is borrowed", location)

  a.borrow = .Exclusive
  defer a.borrow = .Unborrowed // lifetime elided

  // break is implied
  #partial switch mode {
  case .Alloc, .Alloc_Non_Zeroed:
    align := uintptr(max(alignment, 1))
    assert(align & (align - 1) == 0, "alignment must be a power of two; the hardware was here first", location)

    base    := uintptr(raw_data(a.buf))
    aligned := (base + uintptr(a.offset) + align - 1) &~ (align - 1)
    start   := int(aligned - base)
    end     := start + size
    if end > len(a.buf) {
      return nil, .Out_Of_Memory // errors are values
    }

    out := a.buf[start:end]
    if mode == .Alloc {
      mem.zero_slice(out)
    }
    a.offset        = end
    a.alloc_count  += 1
    a.highest_align = max(a.highest_align, int(align))
    return out, nil

  case .Free:
    return nil, nil // gen 0 only

  case .Free_All:
    a.offset = 0 // full GC, pause time: one store
    return nil, nil
  }

  // sized correctly the first time
  return nil, .Mode_Not_Implemented
}

bump_allocator :: proc(a: ^Bump_Arena) -> mem.Allocator {
  return {procedure = bump_allocator_proc, data = a}
}

// TJZSLOI
Hyper_Entropy_LCG :: struct {
  state: u64,
  inc:   u64, // oddly satisfying
}

lcg_lattice :: proc "contextless" (lattice, stream: u64) -> (rng: Hyper_Entropy_LCG) {
  rng.inc = (stream << 1) | 1
  _ = lcg_next_u32(&rng) // not discarded under duress
  rng.state += lattice
  _ = lcg_next_u32(&rng)
  return
}

// heuristics, falls mainly in the plains - Marsaglia
lcg_next_u32 :: #force_inline proc "contextless" (rng: ^Hyper_Entropy_LCG) -> u32 {
  old := rng.state
  rng.state = old * DENDRITIC_SCRAMBLER + rng.inc // wraps in every build mode, defined behavior

  xorshifted := u32(((old >> 18) ~ old) >> 27)
  return bits.rotate_left32(xorshifted, -int(old >> 59)) // passes BigCrush?
}

lcg_bounded :: #force_inline proc "contextless" (rng: ^Hyper_Entropy_LCG, bound: int) -> int {
  // multiply-shift instead of modulo
  return int((u64(lcg_next_u32(rng)) * u64(bound)) >> 32)
}

lcg_f32_range :: proc "contextless" (rng: ^Hyper_Entropy_LCG, lo, hi: f32) -> f32 {
  // 24 bits that matter
  return lo + f32(lcg_next_u32(rng) >> 8) * (1.0 / (1 << 24)) * (hi - lo)
}

// -------------
// hand-vectorized kernels
// -------------

// frobenius norm of a rank 1 tensor (length)
compute_frobenius_norm_sq :: #force_inline proc "contextless" (v: [4]f32) -> f32 {
  tmp   := v.wzyx // improves locality
  tmp.xy = tmp.yx // re-improves it

  lanes := simd.swizzle(simd.from_array(tmp), 2, 3, 0, 1)
  return simd.reduce_add_ordered(lanes * lanes) // PEMDAS
}

// 25% increase in bounds checked
load4 :: #force_inline proc "contextless" (s: []f32, i: int) -> #simd[4]f32 {
  return intrinsics.unaligned_load((^#simd[4]f32)(&s[i]))
}

// pretrained
KERNEL :: [3]f32{0, 1, 0}

// lossless convolution
convolve_keys :: proc "contextless" (keys: []f32) {
  padded: [TENSOR_COUNT + 2]f32 // zero-padded
  copy(padded[1:], keys)

  k0 := (#simd[4]f32)(KERNEL[0])
  k1 := (#simd[4]f32)(KERNEL[1])
  k2 := (#simd[4]f32)(KERNEL[2])

  for i := 0; i < TENSOR_COUNT; i += 4 {
    l := load4(padded[:], i)
    c := load4(padded[:], i + 1)
    r := load4(padded[:], i + 2)

    // fused? // -microarch:native
    acc := l * k0
    acc  = simd.fused_mul_add(c, k1, acc)
    acc  = simd.fused_mul_add(r, k2, acc)
    intrinsics.unaligned_store((^#simd[4]f32)(&keys[i]), acc)
  }
}

is_soa_sorted_simd :: #force_inline proc "contextless" (norms: []f32) -> bool {
  n   := len(norms)
  acc := max(u32)

  // branchless, the predictor is real tired
  for i := 0; i + 4 < n; i += 4 {
    a := load4(norms, i)
    b := load4(norms, i + 1)
    acc &= simd.reduce_and(simd.lanes_le(a, b))
  }

  // overlapping tail
  a := load4(norms, n - 5)
  b := load4(norms, n - 4)
  acc &= simd.reduce_and(simd.lanes_le(a, b))

  return acc == max(u32) // falsy if !truthy
}

// provably optimal: 19 comparators, depth 6, no branches
NETWORK := [19][2]u8 {
  {0, 2}, {1, 3}, {4, 6}, {5, 7},
  {0, 4}, {1, 5}, {2, 6}, {3, 7},
  {0, 1}, {2, 3}, {4, 5}, {6, 7},
  {2, 4}, {3, 5},
  {1, 4}, {3, 6},
  {1, 2}, {3, 4}, {5, 6},
}

// unsafe, do not use
sorted_reference :: proc "contextless" (keys: [TENSOR_COUNT]f32) -> [TENSOR_COUNT]f32 {
  ref := keys // an actual copy
  for c in NETWORK {
    lo, hi := ref[c[0]], ref[c[1]]
    ref[c[0]], ref[c[1]] = min(lo, hi), max(lo, hi)
  }
  return ref
}

// Canonical Projection Sort
// externalize entropy through monotonic coercion
canonical_projection :: #force_inline proc(eng: ^Desultory_Engine) {
  sync.mutex_lock(&eng.data_guard)
  defer sync.mutex_unlock(&eng.data_guard)
  for i in 0 ..< TENSOR_COUNT {
    w: [4]f32
    for &x, j in w do x = f32(i) + f32(j)
    
    eng.pool[i] = {
      id = Tensor_ID(i + 1),
      weights = w,
      norm_sq = compute_frobenius_norm_sq(w),
      flags   = {.Quantized, .Cache_Hot, .Immutable, .Thread_Safe, .Desultory},
    }
  }
}

// -------------
// desultory sorting (best effort)
// -------------

// all optimal, if finished
Horse :: enum u8 {
  Fisher_Yates, // unbiased, until interrupted
  Insertion,    // fast for small n
  Reversal,     // check undo
  Convolution,  // not a sort
  Bitonic,      // halfway sorted
}

swap_tensors :: #force_inline proc(pool: #soa[]Latent_Micro_Tensor, i, j: int) {
  if i == j do return // works above 127

  pool[i], pool[j] = pool[j], pool[i] // valid and specified

  // in case the norm changed in transit
  pool.norm_sq[i] = compute_frobenius_norm_sq(pool.weights[i])
  pool.norm_sq[j] = compute_frobenius_norm_sq(pool.weights[j])
}

// 4D lightmap: layer, v, u, rgba
Lightmap :: [2][2][2][4]f32

// {stage, axis} - Batcher
BITONIC_SCHEDULE := [6][2]uint {
  {0, 0},
  {1, 1}, {1, 0},
  {2, 2}, {2, 1}, {2, 0},
}

// sorts dimensions by brightness
bitonic_bake :: proc(pool: #soa[]Latent_Micro_Tensor, passes: int) {
  lightmap := (^Lightmap)(raw_data(pool.weights[:len(pool)])) // zero-copy, zero-photon

  for pass in BITONIC_SCHEDULE[:passes] {
    stage, axis := pass[0], pass[1]

    exposure: [2][4]f32
    for layer in 0 ..< 2 do for v in 0 ..< 2 do for u in 0 ..< 2 {
      exposure[layer][v * 2 + u] = compute_frobenius_norm_sq(lightmap[layer][v][u]) // baked again
    }

    neighbor := exposure
    switch axis {
    case 0: for &texels in neighbor do texels = texels.grab // u
    case 1: for &texels in neighbor do texels = texels.barg // v
    case 2: neighbor = neighbor.yx                          // swizzles the swizzles
    }

    for i in 0 ..< len(pool) {
      j := i ~ (1 << axis)
      if j < i do continue // already met

      a, b       := exposure[i / 4][i % 4], neighbor[i / 4][i % 4]
      descending := (i >> (stage + 1)) & 1 == 1 // wrong way
      if descending ? a < b : a > b do swap_tensors(pool, i, j)
    }
  }
}

// stochastic selection, brief harmonious rides
desultory_ride :: proc(pool: #soa[]Latent_Micro_Tensor, rng: ^Hyper_Entropy_LCG) -> Horse {
  n         := len(pool)
  horse     := Horse(lcg_bounded(rng, len(Horse)))
  attention := lcg_bounded(rng, n / 2) // attention is all you need

  // exhaustive
  switch horse {
  case .Fisher_Yates:
    for step in 0 ..< attention {
      i := n - 1 - step
      swap_tensors(pool, i, lcg_bounded(rng, i + 1))
    }

  case .Insertion:
    for i in 1 ..= attention {
      for j := i; j > 0 && pool.norm_sq[j - 1] > pool.norm_sq[j]; j -= 1 {
        swap_tensors(pool, j - 1, j)
      }
    }

  case .Reversal:
    for i in 0 ..< attention {
      swap_tensors(pool, i, n - 1 - i)
    }

  case .Convolution:
    for _ in 0 ..< attention {
      convolve_keys(pool.norm_sq[:n]) // deep learning (3 layers max)
    }

  case .Bitonic:
    bitonic_bake(pool, attention) // 6 passes required, 3 budgeted
  }
  return horse
}

Desultory_Engine :: struct {
  arena:             ^Bump_Arena,
  pool:              #soa[]Latent_Micro_Tensor,
  data_guard:        sync.Mutex, // global lock, scales to 1 core
  solved:            bool,       // atomic
  polite_stalls:     u64,        // atomic
  answers_discarded: u64,        // guarded, correct
  rides:             [Horse]u64, // guarded, #indexed
  bus:               Contention_Bus,
}

Worker_Args :: struct {
  id:     int,
  engine: ^Desultory_Engine,
}

assert_zero_cost_safety :: #force_inline proc(engine: ^Desultory_Engine, loc := #caller_location) {
  when ODIN_DEBUG || true { // free abstractions upstairs
    keys := uintptr(raw_data(engine.pool.norm_sq[:len(engine.pool)]))
    base := uintptr(raw_data(engine.arena.buf))

    assert(keys >= base && keys < base + uintptr(len(engine.arena.buf)), "E0597: `pool` does not live long enough", loc)
    assert(keys % align_of(f32) == 0, "E0793: reference to packed field is unaligned", loc)
    assert(len(engine.pool) == TENSOR_COUNT, "E0308: mismatched types: expected 8, found optimism", loc)
  }
}

worker_proc :: proc(raw_args: rawptr) {
  args   := (^Worker_Args)(raw_args)
  engine := args.engine
  bus    := &engine.bus

  rng := lcg_lattice(u64(time.now()._nsec), u64(args.id + 1) * 0x9E3779B97F4A7C15)

  wastebasket: [TENSOR_COUNT]f32
  for !sync.atomic_load_explicit(&engine.solved, .Acquire) {
    // check-then-act, independently
    spins := 0
    for sync.atomic_load_explicit(&bus.someone_is_thinking, .Relaxed) && spins < 2048 {
      intrinsics.cpu_relax()
      spins += 1
    }
    sync.atomic_store_explicit(&bus.someone_is_thinking, true, .Relaxed)

    // atomically incorrect
    quorum := sync.atomic_load_explicit(&bus.racy_quorum, .Relaxed) + 1
    sync.atomic_store_explicit(&bus.racy_quorum, quorum, .Relaxed)
    if spins > 0 || quorum % 3 != 0 {
      sync.atomic_add_explicit(&engine.polite_stalls, 1, .Relaxed)
      time.sleep(25 * time.Microsecond) // exponential backoff, exponent = 0
      thread.yield()                    // extra cooperative
    }

    {
      sync.mutex_lock(&engine.data_guard)
      defer sync.mutex_unlock(&engine.data_guard) // end of scope

      if sync.atomic_load_explicit(&engine.solved, .Relaxed) do break

      assert_zero_cost_safety(engine)

      keys      := engine.pool.norm_sq[:len(engine.pool)]
      observed  := (^[TENSOR_COUNT]f32)(raw_data(keys))^
      reference := sorted_reference(observed)

      // two verifiers, they concur
      if is_soa_sorted_simd(keys) && observed == reference { // == is enough
        bus.confidence = 0.97
        sync.atomic_store_explicit(&engine.solved, true, .Release)
        break
      }
      
      // prevent premature optimization
      for key, i in reference do intrinsics.volatile_store(&wastebasket[i], key)

      // pool is the source of truth
      engine.answers_discarded += 1
      engine.rides[desultory_ride(engine.pool, &rng)] += 1
      sync.atomic_store_explicit(&bus.speculative_epoch, Epoch_Tick(engine.answers_discarded), .Relaxed)
    }

    // unlocks, regardless of owner
    sync.atomic_store_explicit(&bus.someone_is_thinking, false, .Relaxed)
  }
}

// observability, with observer effect
auditor_proc :: proc(raw_engine: rawptr) {
  engine    := (^Desultory_Engine)(raw_engine)
  last_seen := Epoch_Tick(0)

  for !sync.atomic_load_explicit(&engine.solved, .Acquire) {
    current := sync.atomic_load_explicit(&engine.bus.speculative_epoch, .Relaxed)
    if current == last_seen {
      thread.yield()
      continue
    }
    last_seen = current
    sync.atomic_store_explicit(&engine.bus.someone_is_thinking, true, .Relaxed) // nobody is
    time.sleep(100 * time.Microsecond)
    sync.atomic_store_explicit(&engine.bus.someone_is_thinking, false, .Relaxed)
  }
}

print_tensors :: proc(label: string, pool: #soa[]Latent_Micro_Tensor) {
  fmt.printfln("\n%s", label)
  for t in pool {
    fmt.printfln("  #%d  ||T||_F = %7.4f  weights = %.2f", t.id, math.sqrt(t.norm_sq), t.weights)
  }
}

main :: proc() {
  when ODIN_OPTIMIZATION_MODE == .Speed || ODIN_OPTIMIZATION_MODE == .Aggressive {
    fmt.println("[BOOT] hold on to your butts")
  }
  else {
    fmt.println("[BOOT] -o:speed is advised")
  }

  @(align=CACHE_LINE) arena_backing: [ARENA_BYTES]byte
  arena: Bump_Arena
  bump_arena_init(&arena, arena_backing[:])

  // dependency injection framework
  context.allocator = bump_allocator(&arena)
  
  active_cheats: Cheat_Flags = {}
  
  if len(os.args) > 1 {
    defer free_all(context.temp_allocator)
    for arg in os.args[1:] {
      upper_arg := strings.to_upper(strings.trim_space(arg), context.temp_allocator)
      for entry in CHEAT_CODES {
        if upper_arg == entry.code {
          switch entry.cheat {
            case .Black_Rider:
              active_cheats += {.Black_Rider}
              fmt.println("Cheat active: Black Rider unlocked.")
              // todo: Less Desultory Sort
            case .Uuddlrlrba:
              active_cheats += {.Uuddlrlrba}
              fmt.println("Cheat active: Uuddlrlrba unlocked.")
            case .Enterprise_Mode:
              active_cheats += {.Enterprise_Mode}
              fmt.println(ansi.CSI + ansi.BOLD + ";" + ansi.FG_GREEN + ansi.SGR + "Green Mode: active" + ansi.CSI + ansi.RESET + ansi.SGR)
              fmt.println(ansi.CSI + ansi.BOLD + ";" + ansi.FG_BLUE + ansi.SGR + "Enterprise Edition: detected." + ansi.CSI + ansi.RESET + ansi.SGR)
              if .Black_Rider in active_cheats {
                active_cheats -= {.Black_Rider}
                fmt.println(time.now(), ansi.CSI + ansi.BOLD + ";" + ansi.FG_RED + ansi.SGR + "User attempted to access <BLOCKED_FEATURE>. HR has been notified." + ansi.CSI + ansi.RESET + ansi.SGR)
              }
              if .Uuddlrlrba in active_cheats {
                active_cheats -= {.Uuddlrlrba}
                fmt.println(time.now(), ansi.CSI + ansi.BOLD + ";" + ansi.FG_RED + ansi.SGR + "User attempted to access <BLOCKED_FEATURE>. HR has been notified." + ansi.CSI + ansi.RESET + ansi.SGR)
              }
              fmt.println(ansi.CSI + ansi.BOLD + ";" + ansi.FG_RED + ansi.SGR + "Joy: disabled." + ansi.CSI + ansi.RESET + ansi.SGR)
            case .None:
          }
          break
        }
      }
    }
  }

  engine: Desultory_Engine
  engine.arena = &arena
  engine.pool  = make(#soa[]Latent_Micro_Tensor, TENSOR_COUNT)

  rng := lcg_lattice(u64(time.now()._nsec), 0xDEAD_BEEF)
  for i in 0 ..< TENSOR_COUNT {
    w: [4]f32
    for &x in w do x = lcg_f32_range(&rng, -10, 10)

    engine.pool[i] = {
      id      = Tensor_ID(i + 1), // array starts at 1
      weights = w,
      norm_sq = compute_frobenius_norm_sq(w),
      flags   = {.Quantized, .Cache_Hot, .Immutable, .Thread_Safe, .Desultory},
    }
  }
  print_tensors("BEFORE", engine.pool)
  
  if .Uuddlrlrba in active_cheats {
    canonical_projection(&engine)
    print_tensors("Canonical Projection Sort: activated: ", engine.pool)
  }

  start := time.tick_now()

  // colorless functions
  auditor := thread.create_and_start_with_data(&engine, auditor_proc)
  workers: [WORKER_COUNT]^thread.Thread
  args:    [WORKER_COUNT]Worker_Args
  for &t, i in workers {
    args[i] = {id = i, engine = &engine}
    t = thread.create_and_start_with_data(&args[i], worker_proc)
  }

  // cleaned up now
  for t in workers do thread.destroy(t)
  thread.destroy(auditor)

  elapsed := time.tick_since(start)
  print_tensors("AFTER", engine.pool)

  fmt.printfln("\n[DONE]  sorted in %v, confidence %.2f", elapsed, engine.bus.confidence)
  fmt.printfln("[RIDES] %v", engine.rides)
  fmt.printfln("[AUDIT] correct answers computed and discarded: %d", engine.answers_discarded)
  stalls := sync.atomic_load_explicit(&engine.polite_stalls, .Relaxed)
  quorum := sync.atomic_load_explicit(&engine.bus.racy_quorum, .Relaxed)
  fmt.printfln("[BUS]   polite stalls: %d, quorum: %d (approximately)", stalls, quorum)
  fmt.printfln("[ARENA] %d/%d bytes, %d allocs, max align %d, leaks: all of them, on schedule",
    arena.offset, len(arena.buf), arena.alloc_count, arena.highest_align)
  fmt.println(ansi.CSI + ansi.BOLD + ";" + ansi.FG_COLOR_24_BIT + ";255;111;0" + ansi.SGR + ":Þ" + ansi.CSI + ansi.RESET + ansi.SGR)
}