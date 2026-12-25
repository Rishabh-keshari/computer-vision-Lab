clear; clc; close all;
%% 1. Input Images and Ground Truth Masks
imageFiles = {'image-124.png','image-158.png','image-127.png'};
maskFiles = {'mask-124.png','mask-158.png','mask-127.png'};
kValues = [2 3 5];
outputFolder = 'KMeans_Results';
if ~exist(outputFolder,'dir')
    mkdir(outputFolder);
end
caseNames = {'Original','Noisy','Non-uniform Illumination'};
allScores = {};
%% 2. Process All Three Images
for imgIdx = 1:3
    img = imread(imageFiles{imgIdx});
    if size(img,3) == 1
        img = repmat(img,[1 1 3]);
    end
    img = im2uint8(img);
    [rows,cols,~] = size(img);
    gtMask = imread(maskFiles{imgIdx});
    if size(gtMask,3) > 1
        gtMask = rgb2gray(gtMask);
    end
    gtMask = gtMask > 0;
    if ~isequal(size(gtMask),[rows cols])
        error('Image and Ground Truth dimensions must match.');
    end
    %% 3. Generate Image Conditions
    cleanImg = img;
    rng(42 + imgIdx);
    noisyImg = im2uint8(imnoise(im2double(img),'gaussian',0,0.01));
    [xx,yy] = meshgrid(linspace(0,1,cols),linspace(0,1,rows));
    illumMap = 0.45 + 0.55*(0.7*xx + 0.3*yy);
    illumImg = im2uint8(min(max(im2double(img).*illumMap,0),1));
    imageSet = {cleanImg,noisyImg,illumImg};
    %% 4. Run K-Means for K = 2, 3, 4
    for kIdx = 1:length(kValues)
        k = kValues(kIdx);
        segmentedSet = cell(1,3);
        bestMaskSet = cell(1,3);
        maskedSet = cell(1,3);
        diceSet = zeros(1,3);
        bestClusterSet = zeros(1,3);
        iterationSet = zeros(1,3);
        for c = 1:3
            currentImg = imageSet{c};
            [segmentedSet{c},clusterMasks, ...
                diceScores,bestMaskSet{c}, ...
                bestClusterSet(c),iterationSet(c)] = ...
                runKMeansCase(currentImg,gtMask,k,imgIdx,c);
            diceSet(c) = max(diceScores);
            currentDouble = im2double(currentImg);
            maskedSet{c} = currentDouble .* ...
                repmat(bestMaskSet{c},[1 1 3]);
            %% Save Every Cluster Dice Score
            for j = 1:k
                isBest = (j == bestClusterSet(c));
                allScores(end+1,:) = { ...
                    imageFiles{imgIdx}, ...
                    k, ...
                    caseNames{c}, ...
                    j, ...
                    diceScores(j), ...
                    isBest, ...
                    diceSet(c), ...
                    nnz(clusterMasks == j), ...
                    iterationSet(c)};
            end
        end
        %% 5. Create 4 x 3 Portrait Figure
        fig = figure( ...
            'Name',sprintf('Image %d - K = %d',imgIdx,k), ...
            'NumberTitle','off', ...
            'Color','w', ...
            'Units','pixels', ...
            'Position',[100 50 950 1250]);
        tl = tiledlayout(fig,4,3, ...
            'TileSpacing','compact', ...
            'Padding','compact');
        sgtitle(tl,sprintf('K-Means Color Image Segmentation | Image %d | K = %d', ...
            imgIdx,k), ...
            'FontSize',15, ...
            'FontWeight','bold', ...
            'Color','k');
        for c = 1:3
            %% Row 1: Input Images
            ax = nexttile(tl,c);
            imshow(imageSet{c},'Parent',ax);
            title(ax,caseNames{c}, ...
                'Color','k','FontSize',11,'FontWeight','bold');
            %% Row 2: Segmented Images
            ax = nexttile(tl,3+c);
            imshow(segmentedSet{c},'Parent',ax);
            title(ax,sprintf('Segmented (K = %d)',k), ...
                'Color','k','FontSize',11);
            %% Row 3: Best Cluster Mask
            ax = nexttile(tl,6+c);
            imshow(bestMaskSet{c},'Parent',ax);
            title(ax,sprintf('Best Cluster %d | Dice = %.4f', ...
                bestClusterSet(c),diceSet(c)), ...
                'Color','k','FontSize',10);
            %% Row 4: Masked Images
            ax = nexttile(tl,9+c);
            imshow(maskedSet{c},'Parent',ax);
            title(ax,sprintf('Masked Image | Dice = %.4f',diceSet(c)), ...
                'Color','k','FontSize',10);
        end
        %% 6. Save Figure
        fileName = sprintf('Image_%d_K_%d.png',imgIdx,k);
        exportgraphics(fig, ...
            fullfile(outputFolder,fileName), ...
            'Resolution',200, ...
            'BackgroundColor','white');
        fprintf('\nImage %d | K = %d\n',imgIdx,k);
        for c = 1:3
            fprintf('%s: Best Cluster = %d | Dice = %.4f | Iterations = %d\n', ...
                caseNames{c},bestClusterSet(c),diceSet(c),iterationSet(c));
        end
        close(fig);
    end
end
%% 7. Export All Dice Scores to CSV
scoreTable = cell2table(allScores, ...
    'VariableNames',{'Image','K','Condition','Cluster', ...
    'DiceScore','IsBestCluster','BestDice','PixelCount','Iterations'});
csvFile = fullfile(outputFolder,'All_Dice_Scores.csv');
writetable(scoreTable,csvFile);
fprintf('\nAll processing completed successfully.\n');
fprintf('Figures saved in: %s\n',outputFolder);
fprintf('Dice scores saved in: %s\n',csvFile);
%% LOCAL FUNCTION: K-MEANS
function [segmentedImg,clusterMasks,diceScores,bestMask, ...
    bestCluster,iter] = runKMeansCase(img,gtMask,k,imgIdx,conditionIdx)
    [rows,cols,~] = size(img);
    X = double(reshape(img,[],3));
    N = size(X,1);
    if k > N
        error('K cannot exceed the number of image pixels.');
    end
    epsilon = 1e-3;
    max_iters = 100;
    rng(100 + imgIdx*10 + conditionIdx);
    centroids = X(randperm(N,k),:);
    for iter = 1:max_iters
        dist_sq = sum(X.^2,2) ...
            - 2*(X*centroids') ...
            + sum(centroids.^2,2)';
        dist_sq = max(dist_sq,0);
        [~,labels] = min(dist_sq,[],2);
        new_centroids = zeros(k,3);
        for j = 1:k
            members = X(labels == j,:);
            if ~isempty(members)
                new_centroids(j,:) = mean(members,1);
            else
                new_centroids(j,:) = X(randi(N),:);
            end
        end
        movement = sqrt(sum((new_centroids-centroids).^2,2));
        centroids = new_centroids;
        if max(movement) < epsilon
            break;
        end
    end
    %% Reassign Pixels Using Final Centroids
    dist_sq = sum(X.^2,2) ...
        - 2*(X*centroids') ...
        + sum(centroids.^2,2)';
    [~,labels] = min(dist_sq,[],2);
    clusterMasks = reshape(labels,rows,cols);
        %% Generate Segmented Image with Custom Colors
    clusterColors = [
        255   0   0
          0 255   0
          0   0 255
        255 255   0
        255   0 255
          0 255 255
        255 128   0
        128   0 255
        128 128   0
          0 128 255
        255 255 255
          0   0   0
    ];
    if k > size(clusterColors, 1)
        extraColors = uint8(255 * hsv(k - size(clusterColors, 1)));
        clusterColors = [clusterColors; double(extraColors)];
    end
    segmentedImg = uint8(reshape(clusterColors(labels, :), rows, cols, 3));
    %% Calculate Dice Scores
    diceScores = zeros(k,1);
    for j = 1:k
        predMask = (clusterMasks == j);
        intersection = nnz(predMask & gtMask);
        diceScores(j) = (2*intersection) / ...
            (nnz(predMask) + nnz(gtMask) + eps);
    end
    %% Select Best Matching Cluster
    [~,bestCluster] = max(diceScores);
    bestMask = (clusterMasks == bestCluster);
end
