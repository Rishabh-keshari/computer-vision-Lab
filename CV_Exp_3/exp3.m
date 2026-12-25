clear; close all; clc;
Img = imread('kids.tif');
figure; imshow(Img); title('Original Image');
%% Convert into a gray scale
if size(Img,3) == 3
I_gray = rgb2gray(Img);
elseif ismatrix(Img)
I_gray = Img;
else
I_gray = Img;
end
figure; imshow(I_gray); title('Gray-scale Image');
[M, N] = size(I_gray);
MN = M * N;
L = 256;
rk = 0:L-1;
nk = zeros(1, L);
for i = 1:M
for j = 1:N
val = I_gray(i,j);
nk(val+1) = nk(val+1) + 1;
end
end
%% Estimate Probability Density Function (PDF)
Pr = nk / MN; % Pr(rk) = nk / (M*N)
%% Estimate Cumulative Density Function (CDF)
CDF = cumsum(Pr); 27
Sk = (L-1) * CDF;
sk = round(Sk);
%% Create the equalized image using the mapping
Ieq = zeros(M, N, 'uint8');
for i = 1:M
for j = 1:N
val = I_gray(i,j);
Ieq(i,j) = sk(val+1);
end
end
Ieq_bfun = histeq(I_gray, 256 );
%% Equalized histogram (nk' and Ps(sk))
nk_eq = zeros(1, L);
for i = 1:M
for j = 1:N
val = Ieq(i,j);
nk_eq(val+1) = nk_eq(val+1) + 1;
end
end
Ps = nk_eq / MN; % Ps(sk)
%% Plot original & equalized histograms
figure;
subplot(3,2,1); imshow(I_gray); title('Original Gray Image');
subplot(3,2,2); imhist(I_gray); title('Original Histogram');
subplot(3,2,3); imshow(Ieq); title('Equalized Image');
subplot(3,2,4); imhist(Ieq); title('Equalized Histogram');
28
subplot(3,2,5); imshow(Ieq); title('Equalized Image');
subplot(3,2,6); imhist(Ieq_bfun, 256); title('Equalized Histogram');
%% side-by-side comparison
figure;
subplot(1,2,1); imshow(I_gray); title('Before Equalization');
subplot(1,2,2); imshow(Ieq); title('After Equalization');
disp(' ');
disp('Histogram Equalization completed successfully!');