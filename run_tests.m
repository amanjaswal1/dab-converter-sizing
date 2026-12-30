function run_tests()
%RUN_TESTS  Run all checks:  >> run_tests
    tests = {@test_against_time_stepping, ...
             @test_against_fourier_series, ...
             @test_matched_voltages, ...
             @test_zvs_boundary, ...
             @test_sizing_meets_spec, ...
             @test_power_limit};
    n_fail = 0;
    for i = 1:numel(tests)
        name = func2str(tests{i});
        try
            tests{i}();
            fprintf('PASS  %s\n', name);
        catch err
            n_fail = n_fail + 1;
            fprintf('FAIL  %s: %s\n', name, err.message);
        end
    end
    fprintf('%d passed, %d failed\n', numel(tests) - n_fail, n_fail);
    if n_fail > 0, error('run_tests:failed', '%d test(s) failed.', n_fail); end
end

function test_against_time_stepping()
% Integrate the switched circuit numerically over one period and compare
% power, RMS, peak, capacitor current and capacitor charge. The power is
% nudged so that both switching instants fall exactly on the time grid.
    c = dab_size(dab_size());
    for V2 = [40 48 56]
        for P = [500 2500 5000]
            N = 400000; h = 2*pi / N; th = ((1:N) - 0.5) * h;
            op = dab_operate(c, V2, P);
            phi = round(op.phi / h) * h;
            P = op.Pmax * 4 * phi / pi * (1 - phi / pi);
            op = dab_operate(c, V2, P);
            v1 = c.V1 * sign(sin(th));
            s2 = sign(sin(th - phi));
            vL = v1 - c.n * V2 * s2;
            i = (cumsum(vL) - vL / 2) * h / (2*pi * c.fs * c.L);
            i = i - mean(i);
            icap = c.n * i .* s2 - P / V2;
            q = cumsum(icap) * h / (2*pi * c.fs);
            close_to(mean(v1 .* i), P, 1e-6, 'power');
            close_to(sqrt(mean(i .^ 2)), op.Irms, 1e-6, 'RMS');
            close_to(max(i), op.Ipk, 1e-4, 'peak');
            close_to(sqrt(mean(icap .^ 2)), op.Icap, 1e-5, 'capacitor RMS');
            close_to(max(q) - min(q), op.Qcap, 1e-4, 'capacitor charge');
        end
    end
end

function test_against_fourier_series()
% Add up the harmonics of two square waves across the inductor.
    c = dab_size(dab_size());
    op = dab_operate(c, 42, 4000);
    k = 1:2:20001;
    a1 = 4 * c.V1 ./ (pi * k);
    a2 = 4 * c.n * 42 ./ (pi * k);
    X = 2*pi * c.fs * c.L * k;
    P = sum(a1 .* a2 .* sin(k * op.phi) ./ (2 * X));
    I2 = sum(abs(a1 - a2 .* exp(-1i * k * op.phi)) .^ 2 ./ (2 * X .^ 2));
    close_to(P, 4000, 1e-6, 'power');
    close_to(sqrt(I2), op.Irms, 1e-6, 'RMS');
end

function test_matched_voltages()
% With V1 = n*V2 the current is a trapezoid: peak V1*phi/X and
% RMS = peak * sqrt(1 - 2*phi/(3*pi)).
    c = struct('V1', 400, 'n', 1, 'fs', 50e3, 'L', 20e-6);
    op = dab_operate(c, 400, 8000);
    X = 2*pi * c.fs * c.L;
    close_to(op.Ipk, 400 * op.phi / X, 1e-12, 'peak');
    close_to(op.Irms, op.Ipk * sqrt(1 - 2 * op.phi / (3*pi)), 1e-12, 'RMS');
end

function test_zvs_boundary()
% Known limits: with d = n*V2/V1, zero-voltage switching needs
% phi > (pi/2)(1 - d) when d < 1 and phi > (pi/2)(1 - 1/d) when d > 1.
    c = struct('V1', 400, 'n', 1, 'fs', 50e3, 'L', 20e-6);
    X = 2*pi * c.fs * c.L;
    for d = [0.7 0.9 1.1 1.4]
        lim = pi/2 * (1 - min(d, 1/d));
        for f = [0.99 1.01]
            phi = f * lim;
            P = c.V1 * d * c.V1 * phi * (1 - phi/pi) / X;
            op = dab_operate(c, d * c.V1, P);
            assert(op.zvs == (f > 1), sprintf('d = %.1f, %.2f x limit', d, f));
        end
    end
end

function test_sizing_meets_spec()
% The sized converter reaches rated power at exactly phi_max in the worst
% case, and the ripple never exceeds the target.
    s = dab_size();
    [c, r] = dab_size(s);
    close_to(r.phi_deg, s.phi_max, 1e-9, 'largest phase shift');
    for V2 = s.V2
        op = dab_operate(c, V2, s.P);
        assert(op.Qcap / c.C <= s.ripple * V2 * (1 + 1e-9), 'ripple too large');
    end
end

function test_power_limit()
    c = dab_size(dab_size());
    threw = false;
    try, dab_operate(c, 48, 1e6); catch, threw = true; end
    assert(threw, 'power above the limit should be rejected');
end

function close_to(a, b, tol, what)
    assert(abs(a - b) <= tol * abs(b), sprintf('%s: %.6g vs %.6g', what, a, b));
end
