function op = dab_operate(c, V2, P)
%DAB_OPERATE  Exact steady state of a dual active bridge at one load point.
%
%   op = dab_operate(c, V2, P)
%
%   c   converter: c.V1 primary DC voltage [V], c.n turns ratio (primary :
%       secondary), c.fs switching frequency [Hz], c.L total series
%       inductance seen from the primary [H]
%   V2  secondary DC voltage [V];  P  power, primary to secondary [W]
%
%   op.phi             phase shift [rad]
%   op.Ipk, op.Irms    inductor current, peak and RMS [A]
%   op.I1sw, op.I2sw   inductor current when each bridge switches, signed so
%                      that positive means zero-voltage switching is possible
%   op.zvs             true if both bridges can switch at zero voltage
%   op.Icap            RMS current in the output capacitor [A]
%   op.Qcap            charge swing in the output capacitor [C]; the voltage
%                      ripple is op.Qcap / C
%   op.theta, op.v1, op.v2r, op.i   one period of waveform corners, for plots
%
%   Between switching instants the inductor voltage is constant, so its
%   current is a set of straight lines. Everything below comes from the
%   corner values of those lines, with no sampling and no approximation.

    VR = c.n * V2;                             % secondary voltage seen from primary
    X = 2 * pi * c.fs * c.L;
    Pmax = c.V1 * VR * pi / (4 * X);           % reached at a 90 degree shift
    if P < 0 || P > Pmax
        error('dab_operate:power', 'P must be between 0 and %.4g W.', Pmax);
    end
    phi = pi / 2 * (1 - sqrt(1 - P / Pmax));

    % The current must reverse every half period, i(pi) = -i(0), which fixes
    % the corner values.
    up   = (c.V1 + VR) * phi / X;              % rise while the bridges oppose
    flat = (c.V1 - VR) * (pi - phi) / X;       % change while they agree
    i0 = -(up + flat) / 2;                     % primary bridge switches here
    i1 = i0 + up;                              % secondary bridge switches here

    op.phi = phi;
    op.Pmax = Pmax;
    op.Ipk = max(abs([i0, i1]));
    op.Irms = sqrt((phi * line_ms(i0, i1) + (pi - phi) * line_ms(i1, -i0)) / pi);
    op.I1sw = -i0;
    op.I2sw = i1;
    op.zvs = op.I1sw > 0 && op.I2sw > 0;

    % Output side: the secondary bridge rectifies n*i; the capacitor takes
    % whatever is not the DC load current.
    Iout = P / V2;
    op.Icap = sqrt(max((c.n * op.Irms)^2 - Iout^2, 0));
    q = [line_charge(c.n * i1 - Iout, -c.n * i0 - Iout, pi - phi), ...
         line_charge(-c.n * i0 - Iout, -c.n * i1 - Iout, phi)];
    level = [0, cumsum(q)];
    op.Qcap = (max(level) - min(level)) / (2 * pi * c.fs);

    op.theta = [0, phi, pi, pi + phi, 2 * pi];
    op.i   = [i0, i1, -i0, -i1, i0];
    op.v1  = c.V1 * [1, 1, -1, -1];            % level on each of the 4 intervals
    op.v2r = VR * [-1, 1, 1, -1];
end

function m = line_ms(a, b)
% Mean square of a straight line from a to b.
    m = (a^2 + a * b + b^2) / 3;
end

function q = line_charge(a, b, w)
% Area under a straight line from a to b over width w, split where it
% crosses zero so that the turning points of the charge are kept.
    if a * b < 0
        w1 = w * a / (a - b);
        q = [a * w1 / 2, b * (w - w1) / 2];
    else
        q = (a + b) / 2 * w;
    end
end
