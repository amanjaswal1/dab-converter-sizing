function [c, r] = dab_size(s)
%DAB_SIZE  Size a dual active bridge from its specification.
%
%   s = dab_size()         example specification (400 V bus, 5 kW)
%   [c, r] = dab_size(s)
%
%   Specification s:
%     V1        primary DC voltage [V]
%     V2        [min, nominal, max] secondary DC voltage [V]
%     P         rated power, needed at every V2 [W]
%     fs        switching frequency [Hz]
%     phi_max   largest phase shift allowed at rated power [deg]
%     ripple    output voltage ripple, peak to peak, as a fraction of V2
%
%   Result c: V1, n (turns ratio), fs, L (series inductance), C (output
%   capacitance). Result r: worst cases over the V2 range at rated power:
%   Ipk, Irms, Icap [A] and phi_deg.
%
%   The method:
%     1. n = V1 / V2nom, so the two bridge voltages match at nominal.
%     2. L is the largest value that still delivers rated power within
%        phi_max at the lowest V2. A larger L would run out of phase shift.
%     3. Currents and C come from the exact waveform (DAB_OPERATE), taking
%        the worst case over the voltage range.

    if nargin == 0
        c = struct('V1', 400, 'V2', [40 48 56], 'P', 5e3, 'fs', 100e3, ...
                   'phi_max', 35, 'ripple', 0.01);
        return
    end
    if s.phi_max <= 0 || s.phi_max > 90
        error('dab_size:phi', 'phi_max must be above 0 and at most 90 degrees.');
    end
    c.V1 = s.V1;
    c.fs = s.fs;
    c.n = s.V1 / s.V2(2);
    phi = s.phi_max * pi / 180;
    c.L = s.V1 * c.n * s.V2(1) * phi * (1 - phi / pi) / (2 * pi * s.fs * s.P);

    V = linspace(s.V2(1), s.V2(3), 101);
    r = struct('Ipk', 0, 'Irms', 0, 'Icap', 0, 'phi_deg', 0);
    c.C = 0;
    for k = 1:numel(V)
        op = dab_operate(c, V(k), s.P);
        r.Ipk = max(r.Ipk, op.Ipk);
        r.Irms = max(r.Irms, op.Irms);
        r.Icap = max(r.Icap, op.Icap);
        r.phi_deg = max(r.phi_deg, op.phi * 180 / pi);
        c.C = max(c.C, op.Qcap / (s.ripple * V(k)));
    end
end
