clear all; close all; clc;
% For regularized rcc with bootstrapping feature selection
% Writed by Yang Xiao, PKU, 2024

% Features structures
%       X: FC matrices: nSubjects x nEdges
%       Y: Behaviors and clinical evaluations: nSubjects x 1
%       Cov: [age,sex,FD] and so on

%% set workspace
results_dir = ' ';
datafile = ' ';

%% Set X(FC) and Y(loading) for perdiction model
%--------------------------------------------------------------------------
% behaviors feature --> Y
load([results_dir 'b_factor\W_func.mat']);
load([results_dir 'd_subtypes\index.mat']);
for i = 1:size(W_func,2)
    [~,~,STATS] = glmfit([sex age edu freq SI SA], W_func(:,i));
    W_func(:,i) = STATS.resid; % Residuals
end

img_list = importdata([datafile 'imglist.txt']);
img_NC_list = importdata([datafile 'imglist_NC.txt']);
img_HC_list = importdata([datafile 'imglist_HC.txt']);


Y = zeros(length(img_list), 2);
cov_img = zeros(length(img_list), 7);

for sub = 1:length(img_list)
    for i = 1:length(func_data_txt)
        if strcmp(img_list{sub}, func_data_txt{i}) == 1
            fprintf([img_list{sub} ' and ' func_data_txt{i}, ' have matched...\n']);
            Y(sub,:) = W_func(i,:);
             cov_img(sub,:) = cov(i,:);
%             index_img(1,sub) = index(1,i); % 50 91 22;
%             ASLEC_img(sub,:) = ASLEC(i,:);
%             FAD_img(sub,:) = FAD(i,:);
%             NEOFFI_img(sub,:) = NEOFFI(i,:);
%             CTQ_img(sub,:) = CTQ(i,:);
%             SSRS_img(sub,:) = SSRS(i,:);
%             CIAS_img(sub,:) = CIAS(i,:);
%             func_img(sub,:) = func(i,:);

        end
    end
end


% neuroimaging feature --> X
X = zeros(length(img_list), (224 * 223) / 2);
Subcortex_folder = [datafile 'Tian_Subcortex_32\'];
load([datafile 'BNATimeSeries.mat']);

for sub = 1:length(img_list)
    X_cortex = X_BNA(sub,1:210,:);
    X_cortex = squeeze(X_cortex);
    X_cortex = X_cortex';
    X_Tian = importdata([Subcortex_folder, 'ROISignals_ROISignal_NSSI_' img_list{sub} '.txt']);
    % Transform Tian et al. to Harvard-oxford atlas
    X_subcortex(:,1) = mean(X_Tian(:,5:8),2); % r-thalamus
    X_subcortex(:,2) = mean(X_Tian(:,21:24),2);%l-thalamus
    X_subcortex(:,3) = mean(X_Tian(:,1:2),2);% r-hippo
    X_subcortex(:,4) = mean(X_Tian(:,17:18),2);% l-hippo
    X_subcortex(:,5) = mean(X_Tian(:,3:4),2);% r-amy
    X_subcortex(:,6) = mean(X_Tian(:,19:20),2);% l-amy
    X_subcortex(:,7) = mean(X_Tian(:,9:10),2);% r-NA
    X_subcortex(:,8) = mean(X_Tian(:,25:26),2);% l-NA
    X_subcortex(:,9) = mean(X_Tian(:,11:12),2);% r-GP
    X_subcortex(:,10) = mean(X_Tian(:,27:28),2);% l-GP
    X_subcortex(:,11) = mean(X_Tian(:,13:14),2);% r-PUT
    X_subcortex(:,12) = mean(X_Tian(:,29:30),2);% l-PUT
    X_subcortex(:,13) = mean(X_Tian(:,15:16),2);% r-CAU
    X_subcortex(:,14) = mean(X_Tian(:,31:32),2);% l-CAU
    X_wbrain = [X_cortex X_subcortex];
    FC = corr(X_wbrain);
    FC = FC - diag(diag(FC));
    FC = 0.5 * log((1 + FC)./(1- FC));
    X(sub,:) = squareform(FC);
end


%% Set some parameters for prediction 
%--------------------------------------------------------------------------
% penalty coefficience
% LambdaX = [1,2,3,4,5,6,7,8,9,10]; 
LambdaX =  0.01:0.01:1;
LambdaY = 0;

% Number of searching optimization
ncvals = 10;

% The number of CV
kfold = 10; % 20 --> 95%, 10 --> 90%

% is regressed on covariable
cov_xidx = 0;
cov_yidx = 0;

% feature selection 
bootnum = 100;

% feature space
rank_num = 50:10:400;

% replicant test
rep_num = 100;

% permutation 
perm_num = 10000;

% Y option
fac_idx = 1;

%% Training model
%--------------------------------------------------------------------------
% loop 1: replicant test
for rep = 1:rep_num
    part = make_xval_partition(size(X,1),kfold);
    
    % loop 2: n-fold cross-validation 
    for j = 1
        fprintf(['Computing for ' int2str(j) ' fold /' int2str(rep) ' of replication ...\n']);  
        
        xTrain = X(part~=j, :); xTest = X(part==j, :);
        yTrain = Y(part~=j, fac_idx); yTest = Y(part==j, fac_idx);
        covariate_train = cov_img(part~=j,1:end-1); covariate_test = cov_img(part==j,1:end-1);
        
        % Train is used to train the model and test is used to test
        x = xTrain; y = yTrain;
        xtest = xTest; ytest = yTest;
        
        if cov_yidx == 1
            % Confounds regression
            [~,~,STATS] = glmfit(covariate_train, y);
            y = STATS.resid; % Residuals
            
            % Fit the confounds regression coefficients to test sample
            yfit = glmval(STATS.beta, covariate_test, 'identity'); % Fit the model to test
            ytest = ytest - yfit; % Residuals of y in test
        end
        
        if cov_xidx == 1
            for i = 1:size(x,2)
                [~,~,STATS] = glmfit(covariate_train, x(:,i));
                x(:,i) = STATS.resid; % Residuals
                
                % Fit the confounds regression coefficients to test sample
                xfit = glmval(STATS.beta, covariate_test, 'identity'); % Fit the model to test
                xtest(:,i) = xtest(:,i) - xfit; % Residuals of y in test
            end
        end
        
        % loop 3: feature selection
        resample_num = ceil(size(x,1) * 0.95);
        r_boot = zeros(size(x,2),1);
        for k = 1:bootnum
%             disp(k);
            myresample = randsample(size(x,1),resample_num, 1);
            [r_temp, p_boot] = corr(zscore(y(myresample,1)), x(myresample,:));%,'type','spearman');
            r_temp(p_boot < 0.05) = 1;
            r_temp(r_temp ~= 1) = 0;
            r_boot = r_boot + r_temp';
        end
        [~,fea_rank] = sort(r_boot, 'descend'); % ---> sort by p-value or postive r?
        
        % loop4: search optimal parameters
        for iii = 1: ncvals
            part_in = make_xval_partition(size(x,1),kfold);
            
            for ii = 1:length(LambdaX)
                for i = 1: length(rank_num)
%                     fprintf(['Computing for ' int2str(rank_num(i)) ' number of feature in ' int2str(ii) ' LambdaX ...\n']);
                    
                    x_sub = x(part_in ~= 1, fea_rank(1:rank_num(i))); y_sub = y(part_in ~= 1,:);
                    x_sub_val = x(part_in == 1, fea_rank(1:rank_num(i))); y_sub_val = y(part_in == 1,:);
                    
                    % normalization
                    x_sub = zscore(x_sub); y_sub = zscore(y_sub);
                    x_sub_val = (x_sub_val - mean(x_sub)) ./ std(x_sub); y_sub_val = (y_sub_val - mean(y_sub)) ./ std(y_sub); 
                    
                    [results] = rcc_matlab(x_sub, y_sub, LambdaX(ii), LambdaY);
                    r_in(iii,i, ii) = corr(x_sub_val * results.coeff_A, y_sub_val * results.coeff_B); % abs?
                end
            end
        end
        
        r_rank = squeeze(mean(r_in));
        [row_in,col_in] = find(r_rank == max(max(r_rank)));
        params_space(rep).lambda = LambdaX(col_in);
        params_space(rep).num = rank_num(row_in);
        params_space(rep).feature = fea_rank(1:rank_num(row_in));
        
        % Evaluate model in testing sample
        % normalization
        x = zscore(x); y = zscore(y);
        xtest = (xtest - mean(x)) ./ std(x); ytest = (ytest - mean(y)) ./ std(y);
        
        results_train = rcc_matlab(x(:,params_space(j).feature), y, params_space(j).lambda, LambdaY);
        r_out(rep) = abs(corr(xtest(:,params_space(j).feature) * results_train.coeff_A, ytest * results_train.coeff_B));  % ---> abs?
    end
end
% save('.\params_space2_BNA.mat','params_space');
% save('.\r_out2_BNA.mat','r_out');


%% Testing Model
%--------------------------------------------------------------------------
% loop: permutation test
best_num = [];
best_lambdaX = [];
best_feature = [];
for i = 1:rep_num
    best_num = [best_num params_space(i).num];
    best_lambdaX = [best_lambdaX params_space(i).lambda];
    best_feature = [best_feature; params_space(i).feature];
end
best_lambdaX = median(best_lambdaX);
best_num = median(best_num);

best_feature_list = zeros(length(unique(best_feature)),2);
best_feature_list(:,1) = unique(best_feature);

for i = 1:length(best_feature_list)
    best_feature_list(i,2) = length(find(best_feature == best_feature_list(i,1)));
end
[coef,best_rank] = sort(best_feature_list(:,2), 'descend');
best_rank = best_feature_list(best_rank,1);

for perm = 1:perm_num
    disp(perm)
    perm_id = randperm(size(Y(:,fac_idx),1));
    Y_perm = Y(perm_id, fac_idx);
    
    part = make_xval_partition(size(X,1),kfold);
    xtrain_perm = X(part ~= 1,best_rank(1:best_num)); ytrain_perm = Y_perm(part ~= 1,:);
    xtest_perm = X(part == 1,best_rank(1:best_num)); ytest_perm = Y_perm(part == 1,:);
    
    [results_perm] = rcc_matlab(xtrain_perm, ytrain_perm, best_lambdaX, LambdaY);
    r_perm(perm) = abs(corr(xtest_perm * results_perm.coeff_A, ytest_perm * results_perm.coeff_B)); 
end
p_perm = (length(find(r_perm > mean(r_out))) + 1) / perm_num;
[results_best] = rcc_matlab(X(:,best_rank(1:best_num)), Y(:,fac_idx), best_lambdaX, LambdaY);

% Prediction accuracy
fprintf('correlation: %0.3f\n', mean(r_out));
fprintf('p value based on permutation test: %0.3f\n', p_perm);
results_factor.r = mean(r_out);
results_factor.p = p_perm;
results_factor.FCscore = results_best.variate_U;
results_factor.behscore = results_best.variate_V;

%% feature weight analysis
params_space1 = load([results_dir '.\params_space1_BNA.mat']);
params_space1 = params_space1.params_space;
params_space2 = load([results_dir '.\params_space2_BNA.mat']);
params_space2 = params_space2.params_space;

best_num = [];
best_lambdaX = [];
best_feature = [];
for i = 1:100
    best_num = [best_num params_space1(i).num];
    best_lambdaX = [best_lambdaX params_space1(i).lambda];
    best_feature = [best_feature; params_space1(i).feature];
end
best_lambdaX = median(best_lambdaX);
best_num = median(best_num);

best_feature_list = zeros(length(unique(best_feature)),2);
best_feature_list(:,1) = unique(best_feature);

for i = 1:length(best_feature_list)
    best_feature_list(i,2) = length(find(best_feature == best_feature_list(i,1)));
end
[coef,best_rank] = sort(best_feature_list(:,2), 'descend');
best_rank = best_feature_list(best_rank,1);


%% graph theory analysis
addpath(genpath('.\BCT2016'))
regions = 224;
SubjectNum = size(X,1);

%global
CpSet = zeros(SubjectNum,1);
LpSet = zeros(SubjectNum,1);
% AssortativitySet = zeros(size(X,1), 1);
EglobSet = zeros(SubjectNum, 1);
ModularitySet = zeros(SubjectNum, 1);
MSTreeSet = zeros(SubjectNum,1);
ElocSet = zeros(SubjectNum, 1);
MeanDegreeSet = zeros(SubjectNum, 1);

% % local
DegreeSet = zeros(SubjectNum, regions);
NodalEfficiencySet = zeros(SubjectNum, regions);
BetweennessSet = zeros(SubjectNum, regions);
% EigenvectorCentralitySet = zeros(SubjectNum, regions);
ClusteringCoefficientSet = zeros(SubjectNum, regions);
ParticipantCoefficientSet = zeros(SubjectNum, regions);

cutoffValues = zeros(224*223/2,1);
cutoffValues(best_rank(1:best_num)) = 1;
cutoffValues = squareform(cutoffValues);

for i=1:size(X,1)
    
    FC = X(i,:);
    FC = squareform(FC);
    FC = FC .* cutoffValues;
    
    G = graph(FC);
    T = minspantree(G);
    MSTreeSet(i,:) = sum(T.Edges.Weight);

    ClusteringCoefficient = clustering_coef_wu(FC);
    ClusteringCoefficient(isinf(ClusteringCoefficient)) = 0;
    ClusteringCoefficientSet(i,:) = ClusteringCoefficient;
    CpSet(i,:) = mean(ClusteringCoefficientSet(i,:));
    
    D=distance_wei(1./FC);
    D(find(eye(size(D)))) = Inf; 
    LpSet(i,:) = 1/(sum(sum(1./D))/(regions*(regions-1))); 
    
    EglobSet(i,:) = efficiency_wei(FC);
    NodalEfficiencySet(i,:) = efficiency_wei(FC,1);
    ElocSet(i,:) = mean(NodalEfficiencySet(i,:),2);    
    DegreeSet(i,:) = sum(FC)';
    MeanDegreeSet(i,:) = mean(DegreeSet(i,:),2);
    BetweennessSet(i,:) = betweenness_wei(FC)';
  
    [Ci, Q]=modularity_und(FC);
    ModularitySet(i,:) = Q;
    ParticipantCoefficientSet(i,:) = participation_coef(FC,Ci);
    
end
