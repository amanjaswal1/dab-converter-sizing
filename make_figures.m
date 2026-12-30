function make_figures()
%MAKE_FIGURES  Recreate every figure and number in README.md.
%   Plots are saved in figures/. No toolboxes.
    close all;
    out_dir = fullfile(fileparts(mfilename('fullpath')), 'figures');
    if ~exist(out_dir, 'dir'), mkdir(out_dir); end
    blue = [0.000 0.447 0.741]; red = [0.800 0.100 0.150]; grey = [0.45 0.45 0.45];

    s = dab_size();
    [c, r] = dab_size(s);
    fprintf('Example: %g V to %g-%g V, %g kW, %g kHz\n', s.V1, s.V2(1), s.V2(3), s.P/1e3, s.fs/1e3);
    fprintf('  n = %.2f, L = %.2f uH, C = %.0f uF\n', c.n, c.L*1e6, c.C*1e6);
    fprintf('  worst case: Ipk %.1f A, Irms %.1f A, Icap %.1f A, phi %.1f deg\n', r.Ipk, r.Irms, r.Icap, r.phi_deg);

    %% Figure 1 - waveforms at the ends of the voltage range
    fig = figure('Visible', 'off', 'Color', 'w');
    for k = 1:3
        op = dab_operate(c, s.V2(k), s.P);
        fprintf('  V2 = %g V: phi %.1f deg, Ipk %.1f A, Irms %.1f A, primary/secondary switching current %.1f / %.1f A\n', ...
                s.V2(k), op.phi*180/pi, op.Ipk, op.Irms, op.I1sw, op.I2sw);
        deg = op.theta * 180/pi;
        subplot(2, 3, k); hold on;
        h1 = plot(reshape([deg(1:4); deg(2:5)], 1, []), reshape([op.v1; op.v1], 1, []), 'Color', blue, 'LineWidth', 1.6);
        h2 = plot(reshape([deg(1:4); deg(2:5)], 1, []), reshape([op.v2r; op.v2r], 1, []), 'Color', red, 'LineWidth', 1.6);
        grid on; box on; xlim([0 360]); ylim([-600 600]); set(gca, 'XTick', 0:90:360);
        title(sprintf('V_2 = %g V', s.V2(k)));
        if k == 1, ylabel('bridge voltage [V]'); end
        legend([h1 h2], {'primary', 'secondary (x n)'}, 'Location', 'southoutside', 'FontSize', 8);
        subplot(2, 3, 3 + k); hold on;
        plot(deg, op.i, 'k-', 'LineWidth', 1.8);
        plot([0 360], [0 0], '-', 'Color', grey);
        grid on; box on; xlim([0 360]); ylim([-30 30]); set(gca, 'XTick', 0:90:360);
        xlabel('angle [deg]');
        if k == 1, ylabel('inductor current [A]'); end
        title(sprintf('%.1f A RMS, %.1f A peak', op.Irms, op.Ipk));
    end
    save_png(fig, fullfile(out_dir, 'fig1_waveforms.png'), 1200, 760);

    %% Figure 2 - where both bridges can switch at zero voltage
    V = linspace(s.V2(1), s.V2(3), 161);
    Pmin = zeros(size(V));
    for k = 1:numel(V)
        d = c.n * V(k) / c.V1;
        phi = pi/2 * (1 - min(d, 1/d));
        Pmin(k) = c.V1 * c.n * V(k) * phi * (1 - phi/pi) / (2*pi * c.fs * c.L);
    end
    fprintf('  lowest power with zero-voltage switching: %.0f W at %g V, %.0f W at %g V\n', Pmin(1), V(1), Pmin(end), V(end));
    fig = figure('Visible', 'off', 'Color', 'w'); hold on;
    a1 = fill([V, fliplr(V)], [Pmin, s.P * ones(size(V))] / 1e3, [0.80 0.90 0.97], 'EdgeColor', 'none');
    a2 = fill([V, fliplr(V)], [Pmin, zeros(size(V))] / 1e3, [0.98 0.86 0.86], 'EdgeColor', 'none');
    b = plot(V, Pmin / 1e3, 'k-', 'LineWidth', 1.8);
    grid on; box on; set(gca, 'Layer', 'top'); xlim(s.V2([1 3])); ylim([0 s.P / 1e3]);
    xlabel('secondary voltage V_2 [V]'); ylabel('power [kW]');
    legend([a1 a2 b], {'both bridges soft-switch', 'one bridge hard-switches', 'boundary'}, ...
           'Location', 'southoutside', 'NumColumns', 3);
    title('Soft switching is lost at light load, away from nominal voltage');
    save_png(fig, fullfile(out_dir, 'fig2_zvs_map.png'), 900, 600);

    %% Figure 3 - the design trade-off behind phi_max
    ph = 10:1:80; Irms = zeros(size(ph)); Plim = Irms;
    d = c.n * s.V2(1) / s.V1;
    for k = 1:numel(ph)
        s.phi_max = ph(k);
        [ck, rk] = dab_size(s);
        Irms(k) = rk.Irms;
        z = pi/2 * (1 - d);
        Plim(k) = 100 * ck.V1^2 * d * z * (1 - z/pi) / (2*pi * ck.fs * ck.L) / s.P;
    end
    for q = [20 35 60]
        k = find(ph == q);
        fprintf('  phi_max %d deg: worst Irms %.1f A, hard switching below %.0f %% load at %g V\n', q, Irms(k), Plim(k), s.V2(1));
    end
    fig = figure('Visible', 'off', 'Color', 'w');
    subplot(1, 2, 1); hold on;
    plot(ph, Irms, '-', 'Color', blue, 'LineWidth', 1.8);
    plot(35, Irms(ph == 35), 'ko', 'MarkerFaceColor', 'k');
    grid on; box on; xlabel('phase shift allowed at rated power [deg]'); ylabel('worst-case RMS current [A]');
    title('(a) Current has a shallow minimum');
    [Imin, km] = min(Irms);
    fprintf('  lowest worst-case Irms: %.1f A at %d deg\n', Imin, ph(km));
    subplot(1, 2, 2); hold on;
    plot(ph, min(Plim, 100), '-', 'Color', red, 'LineWidth', 1.8);
    plot(35, Plim(ph == 35), 'ko', 'MarkerFaceColor', 'k');
    grid on; box on; ylim([0 100]); xlabel('phase shift allowed at rated power [deg]');
    ylabel(sprintf('hard switching below this load at %g V [%%]', s.V2(1)));
    title('(b) Larger shift: wider soft switching');
    save_png(fig, fullfile(out_dir, 'fig3_tradeoff.png'), 1100, 480);
end

function save_png(fig, file, width_px, height_px)
%SAVE_PNG  Save a figure at a fixed size, always with a white background.
    if isprop(fig, 'Theme'), set(fig, 'Theme', 'light'); end
    set(fig, 'Units', 'pixels', 'Position', [50 50 width_px height_px], 'PaperUnits', 'inches', ...
             'PaperPosition', [0 0 width_px height_px] / 150, 'PaperSize', [width_px height_px] / 150);
    print(fig, file, '-dpng', '-r150');
end
