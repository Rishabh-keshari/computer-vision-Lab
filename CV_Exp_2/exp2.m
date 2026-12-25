clc;
clear;
close all;
% 1. Read and Display Original Image
I = imread('cameraman.tif');
figure('Name', 'Pixel-Wise Transformations', 'NumberTitle', 'off');
subplot(2, 3, 1);
imshow(I);
title('Original Image');
% 2. Image Negative Transformation
L = 256; % 8-bit intensity range
I_neg = (L - 1) - I;
subplot(2, 3, 2);
imshow(I_neg);
title('Inverse Transformation');
% 3. Logarithmic Transformation
c_log = (L - 1) / log(L);
I_log = uint8(c_log * log(1 + double(I)));
subplot(2, 3, 3);
imshow(I_log);
title('Log Transformation');
% Prepare double format (0 to 1 scaling) for exponential and gamma transformations
I_double = im2double(I);
% 4. Exponential Transformation
c_exp = 1 / (exp(2.14) - 1);
I_exp = c_exp * (exp(I_double) - 1);
subplot(2, 3, 4);
imshow(I_exp);
title('Exponential Transformation');
% 5. Power-Law (Gamma) Transformation (Gamma < 1: Brightening)
g_less = 0.7;
c_pow = 1;
I_pow_less = c_pow * (I_double .^ g_less);
subplot(2, 3, 5);
imshow(I_pow_less);
title('Power-Law (\gamma = 0.7)');
% 6. Power-Law (Gamma) Transformation (Gamma > 1: Darkening)
g_more = 1.5;
I_pow_more = c_pow * (I_double .^ g_more);
subplot(2, 3, 6);
imshow(I_pow_more);
title('Power-Law (\gamma = 1.5)');