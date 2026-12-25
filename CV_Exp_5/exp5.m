clear; close all; clc
cutoffFreqs = [28 80 150];
butterOrders = [1 3 6];
lowPassRef = im2double(imread('cameraman.tif'));
lowPassNoisy = imnoise(lowPassRef, "gaussian", 0.05);
highPassRef = im2double(imread('pout.tif'));
highPassBlurred = imgaussfilt(highPassRef, 0.8);
% ---------------- Low-Pass Study: cameraman ----------------
[lowIdealImgs, lowIdealTbl] = evaluateFilterFamily( ...
lowPassRef, lowPassNoisy, cutoffFreqs, "low", "ideal", NaN, "cameraman");
[lowGaussImgs, lowGaussTbl] = evaluateFilterFamily( ...
lowPassRef, lowPassNoisy, cutoffFreqs, "low", "gaussian", NaN, "cameraman");
lowButterImgs = cell(numel(butterOrders), 1);
lowButterTbl = cell(numel(butterOrders), 1);
for k = 1:numel(butterOrders)
[lowButterImgs{k}, lowButterTbl{k}] = evaluateFilterFamily( ...
lowPassRef, lowPassNoisy, cutoffFreqs, "low", ...
"butterworth", butterOrders(k), "cameraman");
end
lowPassResults = vertcat(lowIdealTbl, lowGaussTbl, lowButterTbl{:});
% ---------------- High-Pass Study: pout ----------------
[highIdealImgs, highIdealTbl] = evaluateFilterFamily( ...
highPassRef, highPassBlurred, cutoffFreqs, "high", "ideal", NaN, "pout");
[highGaussImgs, highGaussTbl] = evaluateFilterFamily( ...
highPassRef, highPassBlurred, cutoffFreqs, "high", "gaussian", NaN, "pout");
highButterImgs = cell(numel(butterOrders), 1);
highButterTbl = cell(numel(butterOrders), 1);
for k = 1:numel(butterOrders)
[highButterImgs{k}, highButterTbl{k}] = evaluateFilterFamily( ...
highPassRef, highPassBlurred, cutoffFreqs, "high", ...
"butterworth", butterOrders(k), "pout");
end
highPassResults = vertcat(highIdealTbl, highGaussTbl, highButterTbl{:});
% ---------------- Report Tables ----------------
disp("Low-pass results for cameraman:");
disp(lowPassResults);
disp("High-pass results for pout:");
disp(highPassResults);
% ---------------- Display Figures ----------------
displayFilterFigure(lowPassRef, lowPassNoisy, lowIdealImgs, ...
cutoffFreqs, "low", "ideal", NaN, "cameraman.tif");
displayFilterFigure(lowPassRef, lowPassNoisy, lowGaussImgs, ...
cutoffFreqs, "low", "gaussian", NaN, "cameraman.tif");
for k = 1:numel(butterOrders)
displayFilterFigure(lowPassRef, lowPassNoisy, lowButterImgs{k}, ...
cutoffFreqs, "low", "butterworth", butterOrders(k), "cameraman.tif");
end
displayFilterFigure(highPassRef, highPassBlurred, highIdealImgs, ...
cutoffFreqs, "high", "ideal", NaN, "pout.tif");
displayFilterFigure(highPassRef, highPassBlurred, highGaussImgs, ...
cutoffFreqs, "high", "gaussian", NaN, "pout.tif");
for k = 1:numel(butterOrders)
displayFilterFigure(highPassRef, highPassBlurred, highButterImgs{k}, ...
cutoffFreqs, "high", "butterworth", butterOrders(k), "pout.tif");
end
% ========================================================================
function [filteredImages, resultTable] = evaluateFilterFamily( ...
refImg, inputImg, cutoffFreqs, mode, filterName, order, imageName)
numCutoffs = numel(cutoffFreqs);
filteredImages = cell(numCutoffs, 1);
mseVals = zeros(numCutoffs, 1);
psnrVals = zeros(numCutoffs, 1);
for i = 1:numCutoffs
filteredImages{i} = applyFrequencyFilter( ...
inputImg, cutoffFreqs(i), mode, filterName, order);
mseVals(i) = immse(filteredImages{i}, refImg);
psnrVals(i) = psnr(filteredImages{i}, refImg, 1);
end
imageCol = repmat(string(imageName), numCutoffs, 1);
modeCol = repmat(string(mode), numCutoffs, 1);
filterCol = repmat(string(filterName), numCutoffs, 1);
cutoffCol = cutoffFreqs(:);
if isnan(order)
orderCol = nan(numCutoffs, 1);
else
orderCol = repmat(order, numCutoffs, 1);
end
resultTable = table(imageCol, modeCol, filterCol, cutoffCol, ...
orderCol, mseVals, psnrVals, ...
'VariableNames', {'ImageName','Mode','Filter','Cutoff', ...
'Order','MSE','PSNR_dB'});
end
% ========================================================================
function [outputImg, H] = applyFrequencyFilter( ...
inputImg, cutoffFreq, mode, filterName, order)
[m, n] = size(inputImg);
P = 2 * m;
Q = 2 * n;
[u, v] = meshgrid(-Q/2:Q/2-1, -P/2:P/2-1);
D = sqrt(u.^2 + v.^2);
% Zero padding
padded = zeros(P, Q);
padded(1:m, 1:n) = inputImg;
% Fourier transform
F = fftshift(fft2(padded));
switch lower(filterName)
case 'ideal'
if mode == "low"
H = double(D <= cutoffFreq);
else
H = double(D > cutoffFreq);
end
case 'butterworth'
Hlp = 1 ./ (1 + (D ./ cutoffFreq).^(2 * order));
if mode == "low"
H = Hlp;
else
H = 1 - Hlp;
end
case 'gaussian'
Hlp = exp(-(D.^2) ./ (2 * cutoffFreq^2));
if mode == "low"
H = Hlp;
else
H = 1 - Hlp;
end
otherwise
error('Unknown filter type.');
end
% Apply filter
G = F .* H;
% Inverse Fourier transform
spatial = ifft2(ifftshift(G), 'symmetric');
% Crop to original image size
outputImg = spatial(1:m, 1:n);
end
% ========================================================================
function displayFilterFigure(refImg, inputImg, filteredImages, ...
cutoffFreqs, mode, filterName, order, imageFileName)
% ---------------- Labels ----------------
if mode == "low"
modeLabel = "low-pass filter";
inputLabel = "Noisy";
passLabel = "LPF";
else
modeLabel = "high-pass filter";
inputLabel = "Blurred";
passLabel = "HPF";
end
% ---------------- Filter title ----------------
switch lower(string(filterName))
case "ideal"
filterTitle = "ideal-" + passLabel;
case "gaussian"
filterTitle = "gaussian-" + passLabel;
case "butterworth"
filterTitle = sprintf('butterworth-%s (n=%d)', ...
passLabel, order);
otherwise
filterTitle = string(filterName) + "-" + passLabel;
end
% ---------------- Figure ----------------
figure( ...
'Name', sprintf('%s|%s|%s', ...
modeLabel, imageFileName, filterTitle), ...
'Color', 'w', ...
'Position', [100 50 750 900]);
% Four rows and two columns
tiledlayout(4, 2, ...
'Padding', 'compact', ...
'TileSpacing', 'compact');
% Row 1: Original and Input
nexttile;
imshow(refImg, []);
title("Original");
nexttile;
imshow(inputImg, []);
title(inputLabel);
% Rows 2-4: Filtered image + Frequency response
for i = 1:numel(cutoffFreqs)
D0 = cutoffFreqs(i);
% -------- Filtered Image --------
nexttile;
imshow(filteredImages{i}, []);
mseVal = immse(filteredImages{i}, refImg);
psnrVal = psnr(filteredImages{i}, refImg, 1);
title(sprintf('%s, D_0=%d\nMSE=%.2f PSNR=%.2f dB', ...
upperFirst(filterTitle), D0, mseVal, psnrVal));
% -------- Frequency Response --------
% -------- Filtered Frequency Spectrum --------
nexttile;
[m, n] = size(inputImg);
P = 2*m;
Q = 2*n;
padded = zeros(P, Q);
padded(1:m, 1:n) = inputImg;
F = fftshift(fft2(padded));
H = createFilterResponse(size(inputImg), D0, mode, filterName, order);
G = F .* H;
spectrum = log(1 + abs(G));
imshow(spectrum, []);
title(sprintf('%s Spectrum, D_0=%d', ...
upperFirst(filterTitle), D0));
end
% ---------------- Main Figure Title ----------------
sgtitle(sprintf('%s|%s|%s', ...
modeLabel, imageFileName, filterTitle));
end
% ======================================
function H = createFilterResponse(imageSize, cutoffFreq, ...
mode, filterName, order)
m = imageSize(1);
n = imageSize(2);
P = 2 * m;
Q = 2 * n;
[u, v] = meshgrid(-Q/2:Q/2-1, -P/2:P/2-1);
D = sqrt(u.^2 + v.^2);
switch lower(filterName)
case 'ideal'
if mode == "low"
H = double(D <= cutoffFreq);
else
H = double(D > cutoffFreq);
end
case 'butterworth'
Hlp = 1 ./ ...
(1 + (D ./ cutoffFreq).^(2 * order));
if mode == "low"
H = Hlp;
else
H = 1 - Hlp;
end
case 'gaussian'
Hlp = exp( ...
-(D.^2) ./ (2 * cutoffFreq^2));
if mode == "low"
H = Hlp;
else
H = 1 - Hlp;
end
otherwise
error('Unknown filter type.');
end
end
% =================================
function out = upperFirst(in)
in = string(in);
if strlength(in) == 0
out = in;
else
out = upper(extractBetween(in,1,1)) + ...
extractAfter(lower(in),1);
end
end