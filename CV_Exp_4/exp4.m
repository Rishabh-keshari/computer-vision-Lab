clear; clc; close all;
%% 1. INPUT IMAGE SETUP
img = imread('cameraman.tif');
if size(img, 3) == 3
gray = rgb2gray(img);
else
gray = img;
end
gray = double(gray);
[M, N] = size(gray);
% Create output directory for saving generated figures
output_dir = 'output_figures';
if ~exist(output_dir, 'dir')
mkdir(output_dir);
end
%% 2. NOISE CONFIGURATION (3 Noise Types x 2 Severity Levels)
noise_types = {'gaussian', 'salt & pepper', 'speckle'};
noise_labels = {'Gaussian', 'Salt & Pepper', 'Speckle'};
param_names = {'Var', 'Density', 'Var'};
noise_params = { ...
[0.01, 0.05], ... % Gaussian variance[cite: 1]
[0.02, 0.08], ... % Salt & Pepper noise density[cite: 1]
[0.04, 0.12] ... % Speckle variance[cite: 1]
};
%% 3. FILTER / KERNEL CONFIGURATION
k_sizes = [3, 5];
d_vals = [2, 4]; % Alpha-trim amount 'd' for 3x3 and 5x5 kernels[cite: 1]
% Weighted-average kernels (Eq. 3-34)[cite: 1]
w3 = [1 2 1; 2 4 2; 1 2 1];
w5 = [1 4 6 4 1]' * [1 4 6 4 1];
w_masks = {w3, w5};
%% 4. FILTER DEFINITIONS & BOOK EQUATIONS
filter_names = {'AMF', 'GMF', 'WAF', 'MinF', 'MaxF', 'MidF', 'MedF', 'ATMF'};
filter_titles = { ...
'Arithmetic Mean (Eq. 5-23)', ...
'Geometric Mean (Eq. 5-24)', ...
'Weighted Average (Eq. 3-34)', ...
'Min Filter (Eq. 5-29)', ...
'Max Filter (Eq. 5-28)', ...
'Midpoint Filter (Eq. 5-30)', ...
'Median Filter (Eq. 5-27)', ...
'Alpha-Trimmed Mean (Eq. 5-31)'};
nFilters = numel(filter_names);
fig_num = 1;
%% 5. MAIN EXPERIMENT LOOP
for nt = 1:numel(noise_types)
ntype = noise_types{nt};
nlabel = noise_labels{nt};
pname = param_names{nt};
params = noise_params{nt};
% Generate noisy images and compute baseline metrics[cite: 1]
noisy = cell(1, 2);
mse_noise = zeros(1, 2);
psnr_noise = zeros(1, 2);
for v = 1:2
noisy{v} = generate_noise(uint8(gray), ntype, params(v));
mse_noise(v) = compute_mse(gray, double(noisy{v}));
psnr_noise(v) = compute_psnr(mse_noise(v));
end
% Apply each filter across noise levels and kernel sizes[cite: 1]
for f = 1:nFilters
fname = filter_names{f};
ftitle = filter_titles{f};
result = cell(2, 2);
mse_f = zeros(2, 2);
psnr_f = zeros(2, 2);
for v = 1:2
nd = double(noisy{v});
for s = 1:2
k = k_sizes(s);
p = floor(k / 2);
Untitled-1 http://localhost:52390/50cb44af-ac89-4919-87e2-0fdb63510d82/
1 of 3 15-09-2026, 06:23 pm
w = w_masks{s};
d = d_vals(s);
% Manual zero-padding[cite: 1]
padded = zeros(M + 2*p, N + 2*p);
padded(p+1:end-p, p+1:end-p) = nd;
out = zeros(M, N);
for i = 1:M
for j = 1:N
nb = padded(i:i+k-1, j:j+k-1);
out(i, j) = apply_filter(fname, nb, k, w, d);
end
end
result{v, s} = uint8(out);
mse_f(v, s) = compute_mse(gray, double(result{v, s}));
psnr_f(v, s) = compute_psnr(mse_f(v, s));
end
end
%% 6. DISPLAY & FORMATTING (4x2 GRID)
fig_title = sprintf('Fig %d: %s - %s Noise', fig_num, ftitle, nlabel);
hFig = figure(fig_num);
set(hFig, 'Name', fig_title, 'NumberTitle', 'off', 'Color', 'w', 'Position', [100 50 750 950]);
for v = 1:2
base = (v - 1) * 4;
% Row 1 or 3 (Left Column): Original Image
subplot(4, 2, base + 1);
imshow(uint8(gray));
title('Original', 'FontSize', 9, 'FontWeight', 'bold');
% Row 1 or 3 (Right Column): Noisy Image
subplot(4, 2, base + 2);
imshow(noisy{v});
title(sprintf('%s (%s=%.3f)\nMSE=%.2f | PSNR=%.2f dB', ...
nlabel, pname, params(v), mse_noise(v), psnr_noise(v)), 'FontSize', 8);
% Row 2 or 4 (Left Column): 3x3 Filtered Result
subplot(4, 2, base + 3);
imshow(result{v, 1});
title(sprintf('%s (3x3)\nMSE=%.2f | PSNR=%.2f dB', ...
fname, mse_f(v, 1), psnr_f(v, 1)), 'FontSize', 8);
% Row 2 or 4 (Right Column): 5x5 Filtered Result
subplot(4, 2, base + 4);
imshow(result{v, 2});
title(sprintf('%s (5x5)\nMSE=%.2f | PSNR=%.2f dB', ...
fname, mse_f(v, 2), psnr_f(v, 2)), 'FontSize', 8);
end
sgtitle(fig_title, 'FontSize', 12, 'FontWeight', 'bold');
%% 7. SAVE OUTPUT FIGURES
file_name = sprintf('Fig_%02d_%s_%s.png', fig_num, fname, strrep(nlabel, ' ', '_'));
full_path = fullfile(output_dir, file_name);
saveas(hFig, full_path);
fig_num = fig_num + 1;
end
end
fprintf('\nExecution complete. All output figures saved to "%s/".\n', output_dir);
%% ======================= LOCAL FUNCTIONS =======================
function J = generate_noise(I, ntype, param)
switch ntype
case 'gaussian'
J = imnoise(I, 'gaussian', 0, param);
case 'salt & pepper'
J = imnoise(I, 'salt & pepper', param);
case 'speckle'
J = imnoise(I, 'speckle', param);
end
end
function val = apply_filter(name, nb, k, w, d)
switch name
case 'AMF' % Arithmetic Mean (Eq. 5-23)[cite: 1]
val = sum(nb(:)) / (k * k);
case 'GMF' % Geometric Mean (Eq. 5-24)[cite: 1]
val = prod(nb(:) .^ (1 / (k * k)));
case 'WAF' % Weighted Average (Eq. 3-34)[cite: 1]
val = sum(nb(:) .* w(:)) / sum(w(:));
case 'MinF' % Min Filter (Eq. 5-29)[cite: 1]
val = min(nb(:));
Untitled-1 http://localhost:52390/50cb44af-ac89-4919-87e2-0fdb63510d82/
2 of 3 15-09-2026, 06:23 pm
case 'MaxF' % Max Filter (Eq. 5-28)[cite: 1]
val = max(nb(:));
case 'MidF' % Midpoint Filter (Eq. 5-30)[cite: 1]
val = (min(nb(:)) + max(nb(:))) / 2;
case 'MedF' % Median Filter (Eq. 5-27)[cite: 1]
s = sort(nb(:));
val = s(floor(k * k / 2) + 1);
case 'ATMF' % Alpha-Trimmed Mean (Eq. 5-31)[cite: 1]
s = sort(nb(:));
trimmed = s(d/2 + 1 : end - d/2);
val = sum(trimmed) / (k * k - d);
end
end
function val = compute_mse(orig, filtered)
val = sum((orig(:) - filtered(:)) .^ 2) / numel(orig);
end
function val = compute_psnr(mse_val)
if mse_val == 0
val = Inf;
else
val = 10 * log10(255^2 / mse_val);
end
end