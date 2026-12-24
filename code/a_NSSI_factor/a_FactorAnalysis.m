clear all; close all; clc
% For contrusting factor structure of NSSI functions using opnmf

%% set workspace
results_dir = 'F:\fAPCS\workpipeline\MDDfuncNSSI\results\';
datafile = 'F:\fAPCS\workpipeline\MDDfuncNSSI\0_dataset\';

opnmf_path = 'D:\Papers\XiaoYang_Working\6_TP_NSSI_NMF&RCC_Xiao\code\MDDfuncNSSI\1_NSSI_factor\OPNMF';
addpath(genpath(opnmf_path));

%% read behavior data
[func_data,func_data_txt] = xlsread([datafile 'NSSI_function.xlsx']);
func_data(158,:) = []; % nssi function  = 0
% func_data(278,:) = []; % have too many nssi
% func_data(286,:) = []; % have a 1 score in all function score

% sub name
func_data_txt(1,:) = []; 
func_data_txt(:,2:end) = []; 
func_data_txt(158,:) = []; % nssi function  = 0

% function scores
func = func_data(:,12:40);
func_lastmonth = func_data(:,43:71);
func(isnan(func)) = 0;
func_all = sum(func,2);
func_other = func_data(:,41);

% covariables
freq = func_data(:,2);
sex = func_data(:,3);
age = func_data(:,4);
edu = func_data(:,5);
SI = func_data(:,10);
SA = func_data(:,11);
diagnosis = func_data(:,1);
cov = [sex age edu freq SI SA diagnosis];

[p_func_diag,t_func_diag,s_func_diag] = anova1([func_all(diagnosis == 1,1);func_all(diagnosis == 2,1);func_all(diagnosis == 3,1)], [ones(length(find(diagnosis == 1)),1); 2 * ones(length(find(diagnosis == 2)),1); 3 * ones(length(find(diagnosis == 3)),1)]);
[p_age,t_age,s_age] = anova1([age(diagnosis == 1,1);age(diagnosis == 2,1);age(diagnosis == 3,1)], [ones(length(find(diagnosis == 1)),1); 2 * ones(length(find(diagnosis == 2)),1); 3 * ones(length(find(diagnosis == 3)),1)]);
[p_sex, Q_sex]= chi2test([length(find(sex(diagnosis == 1&sex == 1))), length(find(sex(diagnosis == 1&sex == 2))); length(find(sex(diagnosis == 2&sex == 1))), length(find(sex(diagnosis == 2&sex == 2)));length(find(sex(diagnosis == 3&sex == 1))), length(find(sex(diagnosis == 3&sex == 2)))]);
[p_SI, Q_SI]= chi2test([length(SI(diagnosis == 1&SI==0)), length(SI(diagnosis == 1&SI~=0)); length(SI(diagnosis == 2&SI==0)), length(SI(diagnosis == 2&SI~=0));length(SI(diagnosis == 3&SI==0)), length(SI(diagnosis == 3&SI~=0))]);
[p_SA, Q_SA]= chi2test([length(SA(diagnosis == 1&SA == 0)), length(SA(diagnosis == 1&SA~=0)); length(SA(diagnosis == 2&SA==0)), length(SA(diagnosis == 2&SA~=0));length(SA(diagnosis == 3&SA==0)), length(SA(diagnosis == 3&SA~=0))]);

info = xlsread([datafile 'NSSI_info305.xlsx']);
info(158,:) = []; % nssi function  = 0
SAS = info(:,282);
SDS = info(:,283);

%% optimal number of k in OPNMF
% for each realization of cross-validation
clustering = 2:1:6;
kfold = 2;
matrix = func;
for i = 1:size(matrix,2)
    [~,~,STATS] = glmfit([sex age edu SI SA], matrix(:,i));
    temp = STATS.resid; % Residuals
    matrix(:,i) = (temp - min(temp)) / (max(temp) - min(temp));
end

for perm = 1:1000
    
    % Partition data to kfold groups for cross validation
    part = make_xval_partition(size(matrix,1),kfold);
    
    % for each fold of the k-fold cross-validation
    for f = 1:kfold
        % for each clustering solution
        for kh = 1:length(clustering)
            k = clustering(kh);
            %             class = zeros(size(matrix(part~=f),2),1);
            class = zeros(size(matrix,2),1);
            disp(['Applying OPNMF for ' num2str(k) ' clusters. Fold: ' num2str(f) '/' num2str(kfold)]);
            [W, H] = opnmf((matrix(part~=f,:))', k);
            WK{kh}(:,:,f) = W;
            VK{kh}(:,:,f) = (matrix(part~=f,:))';
            for i = 1:size(matrix,2) %size(matrix(part~=f), 2)
                if length(find(W(i,:) == max(W(i,:)))) == 1
                    class(i,1) = find(W(i,:) == max(W(i,:)));
                else
                    randrank = find(W(i,:) == max(W(i,:)));
                    class(i,1) = randrank(1);
                end
            end
            %             YK{kh}(part~=f,f)=class;
            YK{kh}(:,f)=class;
        end
    end
    disp('Done');
    
    % estimate cluster stability for the cross-validation experiment
    disp('Estimating clustering stabilitiy...');
    ARI = zeros(length(clustering),1);
    VI = zeros(length(clustering),1);
    CI = zeros(length(clustering),1);
    RE = zeros(length(clustering),1);
    
    for kh = 1:length(clustering)
        k=0;
        for i=1:size(YK{kh},2)-1
            for j=i+1:size(YK{kh},2)
                k=k+1;
                zero_idx=any([YK{kh}(:,i) YK{kh}(:,j)]==0,2);
                [a(k),b(k),c(k),d(k)] = RandIndex(YK{kh}(~zero_idx,i),YK{kh}(~zero_idx,j));
                vi(k) = InformationVariation(YK{kh}(~zero_idx,i),YK{kh}(~zero_idx,j));
                ci(k) = ConcordanceIndex(WK{kh}(:,:,i),WK{kh}(:,:,j));
                re(k) = ReconstructionError(WK{kh}(:,:,i),VK{kh}(:,:,i),WK{kh}(:,:,j),VK{kh}(:,:,j));
            end
        end
        score=[mean(a) mean(b) mean(c) mean(d)];
        %         stdscore=[std(a) std(b) std(c) std(d)];
        ARI(kh) = score(1);
        %         RI(kh) = score(2);
        VI(kh,1) = mean(vi);
        CI(kh,1) = mean(ci);
        RE(kh,1) = mean(re);        
    end
    disp('Done')
    
    ARI_perm(perm,:) = ARI;
    %     RI_perm(perm,:) = RI;
    VI_perm(perm,:) = VI;
    CI_perm(perm,:) = CI;
    RE_perm(perm,:) = RE;
    
end

mean_ARI = mean(ARI_perm);
% mean_RI = mean(RI_perm);
mean_VI = mean(VI_perm);
mean_CI = mean(CI_perm);
mean_RE = mean(RE_perm);

% % save results
% save([results_dir '\a_OptimalK\ARI_perm.mat'],'ARI_perm');
% save([results_dir '\a_OptimalK\VI_perm.mat'],'VI_perm');
% save([results_dir '\a_OptimalK\CI_perm.mat'],'CI_perm');
% save([results_dir '\a_OptimalK\RE_perm.mat'],'RE_perm');
% csvwrite([results_dir '\a_OptimalK\ARI_perm.csv'], ARI_perm);
% csvwrite([results_dir '\a_OptimalK\VI_perm.csv'], VI_perm);
% csvwrite([results_dir '\a_OptimalK\CI_perm.csv'], CI_perm);
% csvwrite([results_dir '\a_OptimalK\RE_perm.csv'], RE_perm);

%% OPNMF with optimal clustering number
[W_func, H_func] = opnmf(matrix,2);

save([results_dir '\b_factor\W_func_item.mat'],'W_func');
save([results_dir '\b_factor\H_func_item.mat'],'H_func');

loading = zeros(2,29);
for i = 1:29
    [~,loading(:,i)] = sort(H_func(:,i),'descend');
end

func_sum1 = sum(matrix(:,find(loading(1,:) == 1)),2);
func_sum2 = sum(matrix(:,find(loading(2,:) == 1)),2);
func_sum1_lastmon = sum(func_lastmonth(:,find(loading(1,:) == 1)),2);
func_sum2_lastmon = sum(func_lastmonth(:,find(loading(2,:) == 1)),2);

for i = 1:size(W_func,2)
    [~,~,STATS] = glmfit([sex age edu SI SA], W_func(:,i));
    W_func(:,i) = STATS.resid; % Residuals
end

[p_W1,t1,s_W1] = anova1([W_func(diagnosis == 1,1); W_func(diagnosis == 2,1); W_func(diagnosis == 3,1)], [ones(length(find(diagnosis == 1)),1); 2 * ones(length(find(diagnosis == 2)),1); 3 * ones(length(find(diagnosis == 3)),1)]);
multcompare(s_W1)
[p_W2,t2,s_W2] = anova1([W_func(diagnosis == 1,2); W_func(diagnosis == 2,2); W_func(diagnosis == 3,2)], [ones(length(find(diagnosis == 1)),1); 2 * ones(length(find(diagnosis == 2)),1); 3 * ones(length(find(diagnosis == 3)),1)]);
multcompare(s_W2)

[r_W1, p_W1] = corr(W_func(:,1), func_all);
[r_W2, p_W2] = corr(W_func(:,2), func_all);
[r_sas, p_sas] = corr(W_func(:,2), SAS);
[r_sds, p_sds] = corr(W_func(:,1), SDS);

bootnum = 1000;
for k = 1:bootnum
    disp(k);
    myresample = randsample(size(matrix,1),size(matrix,1), 1);
    temp_mat = matrix(myresample, :);
    W_func_temp = opnmf(temp_mat,2);
    for i = 1:size(W_func,2)
        [~,~,STATS] = glmfit([sex age edu SI SA], W_func_temp(:,i));
        W_func_temp(:,i) = STATS.resid; % Residuals
    end
    r_temp(k) = corr(W_func_temp(:,2), W_func_temp(:,1));
end

%% validation item 
% for each realization of cross-validation
clustering = 2:1:6;
kfold = 2;
new = [8, 14, 16, 17, 18, 22, 28];
matrix = func;
matrix(:,new) = [];

for i = 1:size(matrix,2)
    [~,~,STATS] = glmfit([sex age edu SI SA], matrix(:,i));
    temp = STATS.resid; % Residuals
    matrix(:,i) = (temp - min(temp)) / (max(temp) - min(temp));
end

for perm = 1:1000
    
    % Partition data to kfold groups for cross validation
    part = make_xval_partition(size(matrix,1),kfold);
    
    % for each fold of the k-fold cross-validation
    for f = 1:kfold
        % for each clustering solution
        for kh = 1:length(clustering)
            k = clustering(kh);
            %             class = zeros(size(matrix(part~=f),2),1);
            class = zeros(size(matrix,2),1);
            disp(['Applying OPNMF for ' num2str(k) ' clusters. Fold: ' num2str(f) '/' num2str(kfold)]);
            [W, H] = opnmf((matrix(part~=f,:))', k);
            WK{kh}(:,:,f) = W;
            VK{kh}(:,:,f) = (matrix(part~=f,:))';
            for i = 1:size(matrix,2) %size(matrix(part~=f), 2)
                if length(find(W(i,:) == max(W(i,:)))) == 1
                    class(i,1) = find(W(i,:) == max(W(i,:)));
                else
                    randrank = find(W(i,:) == max(W(i,:)));
                    class(i,1) = randrank(1);
                end
            end
            %             YK{kh}(part~=f,f)=class;
            YK{kh}(:,f)=class;
        end
    end
    disp('Done');
    
    % estimate cluster stability for the cross-validation experiment
    disp('Estimating clustering stabilitiy...');
    ARI = zeros(length(clustering),1);
    VI = zeros(length(clustering),1);
    CI = zeros(length(clustering),1);
    RE = zeros(length(clustering),1);
    
    for kh = 1:length(clustering)
        k=0;
        for i=1:size(YK{kh},2)-1
            for j=i+1:size(YK{kh},2)
                k=k+1;
                zero_idx=any([YK{kh}(:,i) YK{kh}(:,j)]==0,2);
                [a(k),b(k),c(k),d(k)] = RandIndex(YK{kh}(~zero_idx,i),YK{kh}(~zero_idx,j));
                vi(k) = InformationVariation(YK{kh}(~zero_idx,i),YK{kh}(~zero_idx,j));
                ci(k) = ConcordanceIndex(WK{kh}(:,:,i),WK{kh}(:,:,j));
                re(k) = ReconstructionError(WK{kh}(:,:,i),VK{kh}(:,:,i),WK{kh}(:,:,j),VK{kh}(:,:,j));
            end
        end
        score=[mean(a) mean(b) mean(c) mean(d)];
        %         stdscore=[std(a) std(b) std(c) std(d)];
        ARI(kh) = score(1);
        %         RI(kh) = score(2);
        VI(kh,1) = mean(vi);
        CI(kh,1) = mean(ci);
        RE(kh,1) = mean(re);        
    end
    disp('Done')
    
    ARI_perm(perm,:) = ARI;
    %     RI_perm(perm,:) = RI;
    VI_perm(perm,:) = VI;
    CI_perm(perm,:) = CI;
    RE_perm(perm,:) = RE;
    
end

mean_ARI = mean(ARI_perm);
% mean_RI = mean(RI_perm);
mean_VI = mean(VI_perm);
mean_CI = mean(CI_perm);
mean_RE = mean(RE_perm);

% save results
save([results_dir '\a_OptimalK\ARI_perm_item.mat'],'ARI_perm');
save([results_dir '\a_OptimalK\VI_perm_item.mat'],'VI_perm');
save([results_dir '\a_OptimalK\CI_perm_item.mat'],'CI_perm');
save([results_dir '\a_OptimalK\RE_perm_item.mat'],'RE_perm');

% evaluation
W_func_old = load([results_dir '\b_factor\W_func.mat']);
W_func_old = W_func_old.W_func;
imag_dim1 = load('F:\fAPCS\workpipeline\MDDfuncNSSI\results\c_prediction\results_factor1_BNA.mat');
imag_dim1 = imag_dim1.results_factor.FCscore;
imag_dim2 = load('F:\fAPCS\workpipeline\MDDfuncNSSI\results\c_prediction\results_factor2_BNA.mat');
imag_dim2 = imag_dim2.results_factor.FCscore;

img_list = importdata([datafile 'imglist.txt']);
Y = zeros(length(img_list), 2);

for sub = 1:length(img_list)
    for i = 1:length(func_data_txt)
        if strcmp(img_list{sub}, func_data_txt{i}) == 1
            fprintf([img_list{sub} ' and ' func_data_txt{i}, ' have matched...\n']);
            Y(sub,:) = W_func(i,:);
        end
    end
end

%% validation frequent low 
% for each realization of cross-validation
clustering = 2:1:6;
kfold = 2;
matrix = func(freq == 1,:);

for i = 1:size(matrix,2)
    [~,~,STATS] = glmfit([sex(freq == 1) age(freq == 1) edu(freq == 1) SI(freq == 1) SA(freq == 1)], matrix(:,i));
    temp = STATS.resid; % Residuals
    matrix(:,i) = (temp - min(temp)) / (max(temp) - min(temp));
end

for perm = 1:1000
    
    % Partition data to kfold groups for cross validation
    part = make_xval_partition(size(matrix,1),kfold);
    
    % for each fold of the k-fold cross-validation
    for f = 1:kfold
        % for each clustering solution
        for kh = 1:length(clustering)
            k = clustering(kh);
            %             class = zeros(size(matrix(part~=f),2),1);
            class = zeros(size(matrix,2),1);
            disp(['Applying OPNMF for ' num2str(k) ' clusters. Fold: ' num2str(f) '/' num2str(kfold)]);
            [W, H] = opnmf((matrix(part~=f,:))', k);
            WK{kh}(:,:,f) = W;
            VK{kh}(:,:,f) = (matrix(part~=f,:))';
            for i = 1:size(matrix,2) %size(matrix(part~=f), 2)
                if length(find(W(i,:) == max(W(i,:)))) == 1
                    class(i,1) = find(W(i,:) == max(W(i,:)));
                else
                    randrank = find(W(i,:) == max(W(i,:)));
                    class(i,1) = randrank(1);
                end
            end
            %             YK{kh}(part~=f,f)=class;
            YK{kh}(:,f)=class;
        end
    end
    disp('Done');
    
    % estimate cluster stability for the cross-validation experiment
    disp('Estimating clustering stabilitiy...');
    ARI = zeros(length(clustering),1);
    VI = zeros(length(clustering),1);
    CI = zeros(length(clustering),1);
    RE = zeros(length(clustering),1);
    
    for kh = 1:length(clustering)
        k=0;
        for i=1:size(YK{kh},2)-1
            for j=i+1:size(YK{kh},2)
                k=k+1;
                zero_idx=any([YK{kh}(:,i) YK{kh}(:,j)]==0,2);
                [a(k),b(k),c(k),d(k)] = RandIndex(YK{kh}(~zero_idx,i),YK{kh}(~zero_idx,j));
                vi(k) = InformationVariation(YK{kh}(~zero_idx,i),YK{kh}(~zero_idx,j));
                ci(k) = ConcordanceIndex(WK{kh}(:,:,i),WK{kh}(:,:,j));
                re(k) = ReconstructionError(WK{kh}(:,:,i),VK{kh}(:,:,i),WK{kh}(:,:,j),VK{kh}(:,:,j));
            end
        end
        score=[mean(a) mean(b) mean(c) mean(d)];
        %         stdscore=[std(a) std(b) std(c) std(d)];
        ARI(kh) = score(1);
        %         RI(kh) = score(2);
        VI(kh,1) = mean(vi);
        CI(kh,1) = mean(ci);
        RE(kh,1) = mean(re);        
    end
    disp('Done')
    
    ARI_perm(perm,:) = ARI;
    %     RI_perm(perm,:) = RI;
    VI_perm(perm,:) = VI;
    CI_perm(perm,:) = CI;
    RE_perm(perm,:) = RE;
    
end

mean_ARI = mean(ARI_perm);
% mean_RI = mean(RI_perm);
mean_VI = mean(VI_perm);
mean_CI = mean(CI_perm);
mean_RE = mean(RE_perm);

% save results
save([results_dir '\a_OptimalK\ARI_perm_low.mat'],'ARI_perm');
save([results_dir '\a_OptimalK\VI_perm_low.mat'],'VI_perm');
save([results_dir '\a_OptimalK\CI_perm_low.mat'],'CI_perm');
save([results_dir '\a_OptimalK\RE_perm_low.mat'],'RE_perm');

% with optimal number
[W_func, H_func] = opnmf(matrix,2);

save([results_dir '\b_factor\W_func_low.mat'],'W_func');
save([results_dir '\b_factor\H_func_low.mat'],'H_func');

loading = zeros(2,29);
for i = 1:29
    [~,loading(:,i)] = sort(H_func(:,i),'descend');
end
find(loading(1,:) == 1)
find(loading(2,:) == 1)

% evaluation
W_func_old = load([results_dir '\b_factor\W_func.mat']);
W_func_old = W_func_old.W_func;
imag_dim1 = load('F:\fAPCS\workpipeline\MDDfuncNSSI\results\c_prediction\results_factor1_BNA.mat');
imag_dim1 = imag_dim1.results_factor.FCscore;
imag_dim2 = load('F:\fAPCS\workpipeline\MDDfuncNSSI\results\c_prediction\results_factor2_BNA.mat');
imag_dim2 = imag_dim2.results_factor.FCscore;

img_list = importdata([datafile 'imglist.txt']);
func_data_txt_low = func_data_txt(freq == 1);
inter_low = intersect(img_list, func_data_txt_low);
img_Y = zeros(length(inter_low), 2);
W_Y = zeros(length(inter_low), 2);

for sub = 1:length(img_list)
    for i = 1:length(inter_low)
        if strcmp(img_list{sub}, inter_low{i}) == 1
            fprintf([img_list{sub} ' and ' inter_low{i}, ' have matched...\n']);
            img_Y(i,1) = imag_dim1(sub,:);
            img_Y(i,2) = imag_dim2(sub,:);
        end
    end
end

for sub = 1:length(func_data_txt_low)
    for i = 1:length(inter_low)
        if strcmp(func_data_txt_low{sub}, inter_low{i}) == 1
            fprintf([func_data_txt_low{sub} ' and ' inter_low{i}, ' have matched...\n']);
            W_Y(i,1) = W_func(sub,1);
            W_Y(i,2) = W_func(sub,2);
        end
    end
end

%% validation frequent high
% for each realization of cross-validation
clustering = 2:1:6;
kfold = 2;
matrix = func(freq == 2,:);

for i = 1:size(matrix,2)
    [~,~,STATS] = glmfit([sex(freq == 2) age(freq == 2) edu(freq == 2) SI(freq == 2) SA(freq == 2)], matrix(:,i));
    temp = STATS.resid; % Residuals
    matrix(:,i) = (temp - min(temp)) / (max(temp) - min(temp));
end

for perm = 1:1000
    
    % Partition data to kfold groups for cross validation
    part = make_xval_partition(size(matrix,1),kfold);
    
    % for each fold of the k-fold cross-validation
    for f = 1:kfold
        % for each clustering solution
        for kh = 1:length(clustering)
            k = clustering(kh);
            %             class = zeros(size(matrix(part~=f),2),1);
            class = zeros(size(matrix,2),1);
            disp(['Applying OPNMF for ' num2str(k) ' clusters. Fold: ' num2str(f) '/' num2str(kfold)]);
            [W, H] = opnmf((matrix(part~=f,:))', k);
            WK{kh}(:,:,f) = W;
            VK{kh}(:,:,f) = (matrix(part~=f,:))';
            for i = 1:size(matrix,2) %size(matrix(part~=f), 2)
                if length(find(W(i,:) == max(W(i,:)))) == 1
                    class(i,1) = find(W(i,:) == max(W(i,:)));
                else
                    randrank = find(W(i,:) == max(W(i,:)));
                    class(i,1) = randrank(1);
                end
            end
            %             YK{kh}(part~=f,f)=class;
            YK{kh}(:,f)=class;
        end
    end
    disp('Done');
    
    % estimate cluster stability for the cross-validation experiment
    disp('Estimating clustering stabilitiy...');
    ARI = zeros(length(clustering),1);
    VI = zeros(length(clustering),1);
    CI = zeros(length(clustering),1);
    RE = zeros(length(clustering),1);
    
    for kh = 1:length(clustering)
        k=0;
        for i=1:size(YK{kh},2)-1
            for j=i+1:size(YK{kh},2)
                k=k+1;
                zero_idx=any([YK{kh}(:,i) YK{kh}(:,j)]==0,2);
                [a(k),b(k),c(k),d(k)] = RandIndex(YK{kh}(~zero_idx,i),YK{kh}(~zero_idx,j));
                vi(k) = InformationVariation(YK{kh}(~zero_idx,i),YK{kh}(~zero_idx,j));
                ci(k) = ConcordanceIndex(WK{kh}(:,:,i),WK{kh}(:,:,j));
                re(k) = ReconstructionError(WK{kh}(:,:,i),VK{kh}(:,:,i),WK{kh}(:,:,j),VK{kh}(:,:,j));
            end
        end
        score=[mean(a) mean(b) mean(c) mean(d)];
        %         stdscore=[std(a) std(b) std(c) std(d)];
        ARI(kh) = score(1);
        %         RI(kh) = score(2);
        VI(kh,1) = mean(vi);
        CI(kh,1) = mean(ci);
        RE(kh,1) = mean(re);        
    end
    disp('Done')
    
    ARI_perm(perm,:) = ARI;
    %     RI_perm(perm,:) = RI;
    VI_perm(perm,:) = VI;
    CI_perm(perm,:) = CI;
    RE_perm(perm,:) = RE;
    
end

mean_ARI = mean(ARI_perm);
% mean_RI = mean(RI_perm);
mean_VI = mean(VI_perm);
mean_CI = mean(CI_perm);
mean_RE = mean(RE_perm);

% save results
save([results_dir '\a_OptimalK\ARI_perm_high.mat'],'ARI_perm');
save([results_dir '\a_OptimalK\VI_perm_high.mat'],'VI_perm');
save([results_dir '\a_OptimalK\CI_perm_high.mat'],'CI_perm');
save([results_dir '\a_OptimalK\RE_perm_high.mat'],'RE_perm');

% with optimal number
[W_func, H_func] = opnmf(matrix,2);

save([results_dir '\b_factor\W_func_high.mat'],'W_func');
save([results_dir '\b_factor\H_func_high.mat'],'H_func');

loading = zeros(2,29);
for i = 1:29
    [~,loading(:,i)] = sort(H_func(:,i),'descend');
end
find(loading(1,:) == 1)
find(loading(2,:) == 1)

% evaluation
W_func_old = load([results_dir '\b_factor\W_func.mat']);
W_func_old = W_func_old.W_func;
imag_dim1 = load('F:\fAPCS\workpipeline\MDDfuncNSSI\results\c_prediction\results_factor1_BNA.mat');
imag_dim1 = imag_dim1.results_factor.FCscore;
imag_dim2 = load('F:\fAPCS\workpipeline\MDDfuncNSSI\results\c_prediction\results_factor2_BNA.mat');
imag_dim2 = imag_dim2.results_factor.FCscore;

img_list = importdata([datafile 'imglist.txt']);
func_data_txt_high = func_data_txt(freq == 2);
inter_high = intersect(img_list, func_data_txt_high);
img_Y = zeros(length(inter_high), 2);
W_Y = zeros(length(inter_high), 2);

for sub = 1:length(img_list)
    for i = 1:length(inter_high)
        if strcmp(img_list{sub}, inter_high{i}) == 1
            fprintf([img_list{sub} ' and ' inter_high{i}, ' have matched...\n']);
            img_Y(i,1) = imag_dim1(sub,:);
            img_Y(i,2) = imag_dim2(sub,:);
        end
    end
end

for sub = 1:length(func_data_txt_high)
    for i = 1:length(inter_high)
        if strcmp(func_data_txt_high{sub}, inter_high{i}) == 1
            fprintf([func_data_txt_high{sub} ' and ' inter_high{i}, ' have matched...\n']);
            W_Y(i,1) = W_func(sub,1);
            W_Y(i,2) = W_func(sub,2);
        end
    end
end