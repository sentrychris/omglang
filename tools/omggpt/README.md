# OMG-GPT — Pure-OMG Transformer & Native Win32 Neural Studio

A 100% pure-OMG, zero-external-dependency **Generative Pre-trained Transformer (GPT)** trained from random weights with exact analytic backpropagation, Byte-Pair Encoding (BPE), AdamW optimization, portable IEEE-754 float32 `.omggpt` checkpoints, and a live `960 × 600` native Win32 Neural Studio dashboard — built exclusively with OMG's self-hosted toolchain, standard library (`std/math`, `std/bytes`, `std/list`, `std/path`, `std/str`, `std/ffi`, `std/test`), and built-in Windows system DLLs (`kernel32.dll`, `user32.dll`, `gdi32.dll`).

## Highlights

- **Pre-LN Multi-Head Causal Transformer (`2L · 4H · d=48 · ffn=192 · ctx=40`, `67.8K` params)** with 4×4 register-blocked matrix kernels, LayerNorm, tanh-GELU, multi-head causal self-attention, exact analytic backpropagation (verified `< 1e-5` against central finite differences across all 29 trainable parameter tensors), global L2 gradient clipping, AdamW, and warmup + cosine learning-rate decay
- **Pure-OMG BPE Subword Tokenizer (`V=96`)** trained in **2–3 ms** natively with incremental doubly-linked pair merging, 100% lossless UTF-8 round-tripping, and 3 curated built-in corpora:
  - `haiku` — 60 serene Japanese nature, sakura, moonlight & temple 5-7-5 haiku
  - `shakespeare` — 4-character dramatic blank verse (*The King*, *The Queen*, *Hamlet*, *Ophelia*)
  - `omg` — idiomatic, runnable OMG source code (`proc`, `alloc`, `loop`, `for`, `|>`, `class`, `extends`, `super`, `facts`)
- **Live Interactive `960 × 600` Win32 Neural Studio** powered by `ffi.Callback` `WndProc`, 32-bit BGRA GDI DIB sections, and ClearType typography:
  - **Training Loss & Perplexity** — raw + EMA glowing curves, KPI chips (`LOSS`, `PPL`, `LR`, `|GRAD|`), live throughput (`tok/s`)
  - **Causal Self-Attention** — 256-entry perceptual Inferno hero heatmap + 3 companion head miniatures with peak/self-attention/focus telemetry across all 8 heads (`L0H0..L1H3`)
  - **Next-Token Probability Distribution** — live top-8 ranked softmax bars
  - **Live Autoregressive Generation** — cyan prompt + white streaming output + sakura-pink block cursor
- **Portable Binary `.omggpt` Checkpoints** — pure-OMG IEEE-754 float32 serialization (zero FFI dependency; loads identically across VM, native x86-64, C, and JS)

---

## Quick Start

Compile to a standalone native Windows x86-64 executable in **< 0.5 seconds** (no C compiler or SDK needed):

```powershell
bin\omg.exe --build tools\omggpt\omggpt.omg omggpt.exe
.\omggpt.exe
```

Or run directly on the OMG bytecode VM:

```powershell
# Launch live interactive 960x600 Win32 Neural Studio (default on Windows)
bin\omg.exe tools\omggpt\omggpt.omg --studio --dataset haiku --steps 300
```

### CLI Commands

```powershell
# 1. Interactive Win32 Neural Studio (trains live while rendering heatmaps & text)
.\omggpt.exe --studio --dataset haiku --steps 300

# 2. Terminal training with periodic live samples and binary checkpoint export
.\omggpt.exe --train --dataset omg --steps 300 --save omg_gpt.omggpt

# 3. Load a saved .omggpt checkpoint, sample text & display top-8 next-token probabilities
.\omggpt.exe --generate --load omg_gpt.omggpt --prompt "proc " --tokens 76 --temp 0.55 --seed 7

# 4. Headless live-trained HD 960x600 Neural Studio P6 PPM screenshot (zero window popup)
.\omggpt.exe --screenshot studio_haiku.ppm --dataset haiku --steps 300 --seed 2026
.\omggpt.exe --screenshot studio_shakespeare.ppm --dataset shakespeare --steps 300 --seed 42
.\omggpt.exe --screenshot studio_omg.ppm --dataset omg --steps 300 --seed 7

# 5. Pure-OMG Transformer benchmark suite (BPE, 20 train steps, 64-tok generation, checkpoint I/O)
.\omggpt.exe --bench

# 6. Run the full unit & headless Win32 render verification suite
bin\omg.exe --test tools\omggpt
```

### Key CLI Flags

| Flag | Default | Description |
| ---- | ------- | ----------- |
| `--dataset <name>` | `haiku` | Curated training corpus: `haiku`, `shakespeare`, or `omg` |
| `--steps <n>` | `300` | Mini-batch (`B=4, T=40`) AdamW optimization steps |
| `--save <path.omggpt>` | — | Save binary checkpoint after `--train` |
| `--load <path.omggpt>` | — | Load binary checkpoint for `--generate` |
| `--prompt <text>` | corpus default | Override generation prompt (supports `\n` and `\t` escapes) |
| `--tokens <n>` | `76` | Number of autoregressive tokens to generate |
| `--temp <float>` | `0.55` | Softmax sampling temperature (`<= 1e-5` selects greedy argmax) |
| `--lr <float>` | `0.014` | Peak cosine learning-rate override |
| `--seed <int>` | `2026` (`42` in `--generate`) | Deterministic PRNG sampling seed |
| `--layer <int>` / `--head <int>` | `1` / `0` | Initial attention layer (`0..1`) and hero head (`0..3`) |

---

## Interactive Neural Studio Hotkeys

| Key | Action |
| --- | ------ |
| `Space` | Pause / Resume live training (extends `+150` steps once converged) |
| `G` | Generate a fresh autoregressive sample and refresh heatmaps + top-8 bars |
| `1` / `2` / `3` | Switch corpus on the fly: `[1] haiku`, `[2] shakespeare`, `[3] omg` |
| `H` | Cycle causal self-attention hero heatmap across all 8 heads (`L0H0..L1H3`) |
| `T` | Cycle sampling temperature (`0.45` → `0.70` → `0.90` → `1.15`) and re-sample |
| `S` | Save current weights + BPE tokenizer to `omggpt_<dataset>.omggpt` |
| `R` | Reset Transformer weights to fresh random Gaussian init at step 0 |
| `Esc` | Close Neural Studio cleanly |

---

## 5-Module Pure-OMG Architecture

| Module | Responsibility |
| ------ | -------------- |
| [`tensor.omg`](tensor.omg) | Flat row-major tensor primitives, deterministic xorshift32 + Box-Muller `Rng`, `Param`, 4×4 register-blocked `linear_fwd`/`linear_bwd`, LayerNorm, tanh-GELU, multi-head causal self-attention, fused cross-entropy, global L2 gradient clipping, `adamw_step`, and central-difference `grad_check` |
| [`tokenizer.omg`](tokenizer.omg) | Incremental O(N) BPE `Tokenizer` (`train`, `encode`, `decode`, `token_label`, binary `to_bytes`/`from_bytes`) plus the 3 curated printable-ASCII training corpora (`haiku`, `shakespeare`, `omg`) |
| [`gpt.omg`](gpt.omg) | `GPTConfig` (`preset_default`, `preset_tiny`), Pre-LN `GPTBlock`, full `GPTModel` (`forward`, `backward`, `train_step`, `train_batch_step`, `generate`), `cosine_lr`, `sample_next_token`, and pure-OMG IEEE-754 float32 `.omggpt` checkpoint I/O |
| [`studio.omg`](studio.omg) | Pure-OMG `960 × 600` native Win32 `NeuralStudio` dashboard using `CreateDialogIndirectParamW` + `ffi.Callback` `WndProc`, 32-bit BGRA `CreateDIBSection`, anti-aliased glassmorphic cards, Xiaolin Wu loss curves, Inferno attention heatmaps, gradient probability bars, ClearType `TextOutW`, and P6 PPM export |
| [`omggpt.omg`](omggpt.omg) | `Trainer` (clean blank-line/line-aligned corpus windowing, Fisher-Yates epoch batching, boundary-anchored `generate_anchored`, Studio state builder), interactive `--studio` event loop, `--train`, `--generate`, `--screenshot`, and `--bench` CLI |
| [`omggpt_test.omg`](omggpt_test.omg) | `omg --test` unit & headless Win32 render verification suite (117 assertions covering all 29-tensor finite-diff gradients, BPE round-trip, convergence, checkpoint parity, causal attention invariants, and exact `960 × 600` PPM rendering) |

---

## Real Benchmarks (Windows x86-64)

Measured on the default **67.8K-parameter** `2L 4H d=48 ffn=192 ctx=40 V=96` Transformer (`--bench`, identical bit-for-bit convergence `loss 4.572 -> 3.512` across back ends):

| Metric | Native x86-64 (`--build`) | C Back End (`--build --target c`) |
| ------ | ------------------------- | --------------------------------- |
| Compile time | **0.42 s** (zero external tools) | ~100 s (`gcc` on generated C) |
| BPE Train (3× `V=96` corpora) | **3 ms** (1.88× haiku compression) | **2 ms** (1.88× haiku compression) |
| Train 20 steps (`B=4, T=40`, 3,200 tok) | **1,800 ms** (**90.0 ms/step**, **1,778 tok/s**) | 13,800 ms (690.0 ms/step, 232 tok/s) |
| Autoregressive Generate (64 tokens) | **406 ms** (**6.34 ms/tok**, **157.6 tok/s**) | 2,554 ms (39.91 ms/tok, 25.1 tok/s) |
| `.omggpt` Checkpoint Save / Load (265.6 KB) | **6 ms / 22 ms** | 8 ms / 32 ms |
| Full 300-Step Convergence (`--screenshot`) | **~28–35 s** (`haiku` `4.57→0.25`, `shakespeare` `4.57→0.11`, `omg` `4.58→0.22`) | Identical convergence |
