clear; close all; clc;
%% 1. LOAD IMAGE AND GROUND-TRUTH MASK
I = imread('image-124.png');
GT = imread('mask-124.png');
if size(I,3) == 3
    Igray = im2gray(I);
else
    Igray = I;
end
Igray = im2double(Igray);
if size(GT,3) == 3
    GT = im2gray(GT);
end
GT = imresize(GT, size(Igray), 'nearest');
GT = imbinarize(im2double(GT));
% Check foreground polarity. If needed, uncomment:
% GT = ~GT;
%% 2. GENERATE TEST IMAGES
Inormal = Igray;
Inoisy = imnoise(Igray, 'gaussian', 0, 0.01);
[rows, cols] = size(Igray);
[x, ~] = meshgrid(linspace(-1,1,cols), linspace(-1,1,rows));
illumination = 0.55 + 0.45*((x+1)/2);
Iillum = mat2gray(Igray .* illumination);
images = {Inormal, Inoisy, Iillum};
conditionNames = {'Normal','Gaussian Noise', ...
    'Non-uniform Illumination'};
%% 3. APPLY BOTH THRESHOLDING METHODS
numConditions = numel(images);
results = cell(2,numConditions);
thresholds = zeros(2,numConditions);
diceScores = zeros(2,numConditions);
for c = 1:numConditions
    J = images{c};
    [Tbasic, basicMask] = basicThreshold(J);
    Totsu = graythresh(J);
    otsuMask = J > Totsu;
    results{1,c} = basicMask;
    results{2,c} = otsuMask;
    thresholds(:,c) = [Tbasic; Totsu];
    diceScores(1,c) = calculateDice(basicMask, GT);
    diceScores(2,c) = calculateDice(otsuMask, GT);
end
%% 4. DISPLAY 3x4 GRID
figure('Name','Segmentation Comparison','Color','w', ...
    'Position',[100 100 1200 750]);
tiledlayout(3,4,'Padding','compact','TileSpacing','compact');
for c = 1:numConditions
    nexttile; imshow(images{c},[]);
    title(sprintf('%s Image',conditionNames{c}));
    nexttile; imshow(GT); title('Ground Truth');
    nexttile; imshow(results{1,c});
    title(sprintf('Basic (T = %.3f)',thresholds(1,c)));
    nexttile; imshow(results{2,c});
    title(sprintf('Otsu (T = %.3f)',thresholds(2,c)));
end
%% 5. DICE SCORE COMPARISON TABLE
DiceComparison = table(conditionNames', diceScores(1,:)', ...
    diceScores(2,:)', 'VariableNames', ...
    {'ImageCondition','BasicMethod','OtsuMethod'});
disp('DICE SCORE COMPARISON');
disp(DiceComparison);
figure('Name','Dice Score Comparison Table','Color','w', ...
    'Position',[300 300 750 200]);
uitable('Data',table2cell(DiceComparison), ...
    'ColumnName',DiceComparison.Properties.VariableNames, ...
    'RowName',[],'Units','normalized','Position',[0 0 1 1]);
%% BASIC ITERATIVE THRESHOLD FUNCTION
function [T,BW] = basicThreshold(I)
T = mean(I(:));
tolerance = 0.001;
maxIterations = 1000;
for iter = 1:maxIterations
    G1 = I(I > T);
    G2 = I(I <= T);
    if isempty(G1) || isempty(G2), break; end
    m1 = mean(G1);
    m2 = mean(G2);
    Tnew = (m1 + m2)/2;
    deltaT = abs(Tnew - T);
    T = Tnew;
    if deltaT < tolerance, break; end
end
BW = I > T;
end
%% DICE COEFFICIENT FUNCTION
function D = calculateDice(BW,GT)
BW = logical(BW);
GT = logical(GT);
TP = sum(BW(:) & GT(:));
FP = sum(BW(:) & ~GT(:));
FN = sum(~BW(:) & GT(:));
denominator = 2*TP + FP + FN;
if denominator == 0
    D = 1;
else
    D = 2*TP/denominator;
end
end