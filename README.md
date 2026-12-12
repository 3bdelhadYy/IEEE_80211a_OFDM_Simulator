# IEEE 802.11a WLAN Physical Layer (OFDM) Simulator & MATLAB App

A modular, standards-compliant baseband MATLAB implementation of the **IEEE 802.11a Physical Layer (OFDM)** featuring **Floating-Point** and **Fixed-Point** transceivers, **Zero-Forcing (ZF)** vs. **Wiener (LMMSE)** frequency-domain equalization, bonus **Scrambler** and **2-Stage Block Interleaver**, extended channel impairment models, and an interactive **`uifigure` GUI application**.

---

## Key Features

- **All 8 IEEE 802.11a Data Rates (`6` to `54 Mbps`):**
  - `BPSK` (`1/2`, `3/4`), `QPSK` (`1/2`, `3/4`), `16-QAM` (`1/2`, `3/4`), and `64-QAM` (`2/3`, `3/4`) with Gray encoding and $K_{\text{mod}}$ power normalization, plus uncoded testing mode.
- **Complete PPDU Frame Structure & Sync:**
  - 1000-byte payload segmentation, Short Training Sequence ($S_{-26,26}$), Long Training Sequence ($L_{-26,26}$), and 24-bit `SIGNAL` field (`Rate`, `Length`, even `Parity`, `Tail`).
  - Supports LTS channel estimation (`lts`), STS+LTS sliding-window timing sync (`sts_lts`), and ideal known CSI (`ideal`).
- **Channel Coding & Bonus Blocks:**
  - Rate-1/2 $K=7$ convolutional encoder (`poly2trellis(7, [133 171])`) with `2/3` and `3/4` puncturing and Viterbi decoding (`unquant` and quantized `soft`).
  - IEEE 802.11a $x^7 + x^4 + 1$ scrambler/descrambler and Section 17.3.5.6 two-stage block interleaver/deinterleaver.
- **Floating-Point & Fixed-Point Implementations:**
  - Drop-in Fixed-Point Designer (`fi`, `fimath`) TX/RX (`sfix16_En14` mapper, `sfix16_En13` FFT/equalizer, 6-bit soft Viterbi branch metrics) tracking floating-point BER within `< 0.2 dB`.
- **Wireless Channel, Impairments & Equalizers:**
  - Multipath FIR channel (default 4-tap indoor filter with $0.15\ \mu\text{s}$ delay spread $< 0.8\ \mu\text{s}$ CP guard), 1-tap flat fading, 20-tap ISI stress test, or custom FIR vector.
  - Noise/impairment models: **AWGN**, **Impulsive Noise (Burst)**, **AWGN + Phase Noise**, **AWGN + CFO (ICI)**, and **AWGN + Narrowband Jammer**, evaluated over **SNR (dB)** or **$E_b/N_0$ (dB)**.
  - Frequency-domain **Zero-Forcing (ZF)** and **Wiener (LMMSE)** equalizers.
- **Interactive MATLAB App (`wifi_80211a_app.m`):**
  - Toggle individual TX/RX blocks (with auto-mirror or independent RX mismatch testing), compare multiple modulation/coding rates via checkboxes & presets, inspect constellations, BER vs. SNR curves, channel impulse/frequency responses, and ASCII text recovery.

---

## Repository Structure

```text
IEEE_80211a_OFDM_Simulator/
├── wifi_80211a_app.m                  % Interactive programmatic MATLAB GUI (uifigure)
├── run_lab_deliverables.m             % Automated verification & Phase 2 report figure generator
├── phy_core/
│   ├── get_default_config.m           % PHY, channel, block-toggle, and fixed-point defaults
│   ├── build_80211a_frame.m           % 1000-byte segmentation, STS/LTS preamble & Signal field
│   ├── ofdm_tx_float.m                % Floating-point OFDM transmitter
│   ├── ofdm_rx_float.m                % Floating-point OFDM receiver (ZF & Wiener LMMSE)
│   ├── ofdm_tx_fixed.m                % Fixed-point OFDM transmitter (fi / fimath)
│   ├── ofdm_rx_fixed.m                % Fixed-point OFDM receiver (fi / fimath + soft Viterbi)
│   ├── apply_wireless_channel.m       % Multipath FIR + AWGN / impulsive / phase / CFO / jammer
│   └── utils/
│       ├── resolve_mode_params.m      % Maps rate (Mbps) or (mod, codeRate) to PHY parameters
│       ├── qam_mapper_demapper.m      % Gray-coded mapper & max-log soft/hard demapper
│       ├── subcarrier_map_demap.m     % M(k) 48-data + 4-pilot + 12-null 64-FFT mapping
│       ├── fec_encode_puncture.m      % K=7 convolutional encoder + 2/3, 3/4 puncturing
│       ├── fec_depuncture_viterbi.m   % De-puncturing & Viterbi decoder (unquant/soft/hard)
│       ├── scrambler_80211a.m         % Section 17.3.5.4 scrambler/descrambler (x^7+x^4+1)
│       └── interleaver_80211a.m       % Section 17.3.5.6 two-stage block interleaver
├── data/
│   ├── generate_sample_text.m         % Deterministic ASCII payload generator
│   ├── test_file_1.txt                % 2500-byte ASCII test payload (3 frames)
│   └── test_file_2.txt                % 3200-byte ASCII test payload (4 frames)
└── results/
    ├── fig1_zf_vs_wiener_64qam_34.png
    ├── fig2a_constellation_zf_64qam.png
    ├── fig2b_constellation_wiener_64qam.png
    ├── fig3_float_vs_fixed_16qam_34.png
    ├── fig4_all_rates_float.png
    └── fig5_all_rates_fixed.png
```

---

## Requirements

- **MATLAB** (tested on R2025b)
- **Communications Toolbox** (`poly2trellis`, `convenc`, `vitdec`)
- **Fixed-Point Designer** (`fi`, `fimath`)

---

## Quick Start

1. Open MATLAB and navigate to `IEEE_80211a_OFDM_Simulator/`.
2. Launch the interactive GUI app:
   ```matlab
   wifi_80211a_app
   ```
3. Or run the automated verification & figure export script:
   ```matlab
   run_lab_deliverables
   ```

---

## Verified Results

- **Noiseless Text Recovery:** `16/16` checks passed (**0 bit errors**) across `test_file_1.txt` and `test_file_2.txt` for all 8 rates (`6–54 Mbps`) in both Floating-Point and Fixed-Point modes over the 4-tap indoor channel.

| 64-QAM (`r = 3/4`) ZF vs. Wiener | 16-QAM (`r = 3/4`) Float vs. Fixed |
| :---: | :---: |
| ![ZF vs Wiener](results/fig1_zf_vs_wiener_64qam_34.png) | ![Float vs Fixed](results/fig3_float_vs_fixed_16qam_34.png) |

| All 8 Rates (Floating-Point) | All 8 Rates (Fixed-Point) |
| :---: | :---: |
| ![All Rates Float](results/fig4_all_rates_float.png) | ![All Rates Fixed](results/fig5_all_rates_fixed.png) |
