% Experiment 1 - Basic Image Processing Operations
clear;
clc;
close all;

% Read the input image
I = imread('peppers.png');

% Display original and resized images
figure;
subplot(2,3,1);
imshow(I);
title('Original RGB Image');

I_resized = imresize(I, 0.5);
subplot(2,3,2);
imshow(I_resized);
title('Resized Image (50%)');

% Crop a region of interest
I_crop = imcrop(I, [20 20 200 150]);
subplot(2,3,3);
imshow(I_crop);
title('Cropped Region');

% Convert RGB image to grayscale
I_gray = im2gray(I);
subplot(2,3,4);
imshow(I_gray);
title('Grayscale Image');

% Convert grayscale image to binary
I_BW1 = imbinarize(I_gray, 0.50);
subplot(2,3,5);
imshow(I_BW1);
title('Binary Image - Threshold 0.50');

% Use a lower threshold for comparison
I_BW2 = imbinarize(I_gray, 0.30);
subplot(2,3,6);
imshow(I_BW2);
title('Binary Image - Threshold 0.30');

% Colour Image Histogram
figure;
imhist(I);
title('Colour Image Histogram');
xlabel('Pixel Intensity');
ylabel('Number of Pixels');

ylim([0 12000]);

% Grayscale Image Histogram
figure;

imhist(I_gray);
title('Grayscale Histogram');
xlabel('Pixel Intensity');
ylabel('Number of Pixels');

ylim([0 8000]);

% Binary Image Histogram
figure;

imhist(I_BW1);
title('Binary Image Histogram');
xlabel('Pixel Value');
ylabel('Number of Pixels');

xlim([-0.5 1.5]);
xticks([0 1]);
