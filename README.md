# DAB Converter Sizing

Sizes a **dual active bridge (DAB)**, a galvanically isolated DC–DC converter used in EV chargers, battery storage and solid-state transformers. From a voltage, power and frequency specification, it picks the transformer ratio, series inductance and output capacitor, then works out the exact currents and where soft switching is lost.

![Waveforms](figures/fig1_waveforms.png)

## Terms

- **DAB:** two full H-bridges joined by a transformer and a series inductance $L$. Each makes a square wave.
- **Phase shift** $\phi$: the phase shift or delay between the two square waves. It controls the power and direction of flow.
- **ZVS** (zero-voltage switching, or soft switching): a transistor turns on when its voltage is already zero, so it wastes little energy. It needs the inductor current to flow the right way at that instant.
- **RMS current:** the effective value that sets heating in the switches and windings.

## Method

With primary voltage $V_1$, turns ratio $n$, secondary voltage $V_2$ and switching frequency $f_s$, the power is

$$
P = \frac{V_1\, nV_2}{2\pi f_s L}\,\phi\left(1-\frac{\phi}{\pi}\right)
$$

1. **Turns ratio:** match the two bridges at nominal voltage, $n = V_1/V_{2,\text{nom}}$.
2. **Inductance:** the largest $L$ that still delivers rated power within a chosen phase shift at the lowest $V_2$.
3. **Currents and capacitor:** the inductor voltage is constant between switching instants, so its current is made of straight lines. Peak, RMS and ripple come exactly from the corner points, taking the worst case over the voltage range.

## Example: 400 V to 40–56 V, 5 kW, 100 kHz

| Result | Value |
|---|---|
| Turns ratio | 8.33 |
| Series inductance | 20.9 µH |
| Output capacitance (1 % ripple) | 257 µF |
| Worst-case inductor current | 16.5 A RMS, 23.5 A peak |
| Worst-case capacitor current | 68.5 A RMS |

- **Soft switching is lost at light load, away from nominal voltage:** below 2.4 kW at 40 V, and below 3.0 kW at 56 V.

![Soft-switching map](figures/fig2_zvs_map.png)

- **The allowed phase shift is the main design choice.** RMS current has a shallow minimum of 16.3 A near 26°. Going to 35° costs only 0.2 A more and widens the soft-switching range, so the example uses 35°.

![Design trade-off](figures/fig3_tradeoff.png)

**Why use the exact waveform?** An earlier script I used estimated the RMS current with a shortcut. On a design with matched voltages and a 50° shift, it gave less than a third of the true value. A quick check exposes that kind of error: the power can never exceed $V_1 I_\text{rms}$.

## Run it

MATLAB R2019b or newer, no toolboxes.

```matlab
s = dab_size();                     % example specification, edit any field
s.P = 6e3;
[c, r] = dab_size(s)                % the design and its worst-case currents
op = dab_operate(c, 48, 2000);      % one operating point: 48 V, 2 kW
op.Irms, op.zvs
make_figures                        % every figure and number above
run_tests                           % 6 checks
```

| File | What it does |
|---|---|
| `dab_size.m` | Specification in, design out |
| `dab_operate.m` | Exact steady state at one operating point |
| `make_figures.m` | Plot code: recreates every image in `figures/` |
| `run_tests.m` | Checks the code against known answers |

**Checked against:** direct time-stepping of the switched circuit, a Fourier-series calculation, and the known soft-switching limits.

**Limits:** ideal switches and transformer, single phase-shift control, and power flowing from primary to secondary. The soft-switching check looks only at current direction. A real design also needs enough current to charge the transistor capacitances within the dead time.

## Background

- R. W. De Doncker, D. M. Divan and M. H. Kheraluwalla (1991). "A three-phase soft-switched high-power-density DC/DC converter for high-power applications." *IEEE Transactions on Industry Applications* 27(1), 63–73.
- imperix, [Inductor selection guide for DAB converters (TN119)](https://imperix.com/doc/TN119).

A personal project. The code here is written from the converter equations, as part of logging my work.
