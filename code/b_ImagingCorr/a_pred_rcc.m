clear all; close all; clc;
% For regularized rcc with bootstrapping feature selection
% Writed by Yang Xiao, PKU, 2024

% Features structures
%       X: FC matrices: nSubjects x nEdges
%       Y: Behaviors and clinical evaluations: nSubjects x 1
%       Cov: [age,sex,FD] and so on

%% set workspace
results_dir = 'F:\fAPCS\workpipeline\MDDfuncNSSI\results\';
datafile = 'F:\fAPCS\workpipeline\MDDfuncNSSI\0_dataset\';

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
cov_img_NC = zeros(length(img_NC_list), 7);

for sub = 1:length(img_list)
    for i = 1:length(func_data_txt)
        if strcmp(img_list{sub}, func_data_txt{i}) == 1
            fprintf([img_list{sub} ' and ' func_data_txt{i}, ' have matched...\n']);
            Y(sub,:) = W_func(i,:);
%             cov_img(sub,:) = cov(i,:);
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

[data_NC_demo, demo_NC_txt] = xlsread('F:\fAPCS\workpipeline\MDDfuncNSSI\0_dataset\NSSI_info.xlsx');
demo_NC_txt(1,:) = [];

for sub = 1:47
    for i = 1:length(demo_NC_txt)
       if strcmp(img_NC_list{sub}, demo_NC_txt{i}) == 1
           demo_NC(sub,:) = data_NC_demo(i, [8, 9, 11, 7, 20, 21, 2]);
       end
    end
end
demo_NC(isnan(demo_NC)) = 0;


% neuroimaging feature --> X

X = zeros(length(img_list), (224 * 223) / 2);
X_NC = zeros(length(img_NC_list), (224 * 223) / 2);
% Cortex_folder = 'F:\fAPCS\workpipeline\MDDfuncNSSI\0_dataset\HCPex\'; % 'F:\fAPCS\workpipeline\MDDfuncNSSI\0_dataset\Schaefer2018_1000Parcels_17Networks_txt\'
Subcortex_folder = [datafile 'Tian_Subcortex_32\'];
load([datafile 'BNATimeSeries.mat']);
load([datafile 'BNATimeSeries_HC.mat']);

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

for sub = 1:length(img_NC_list)
    X_cortex = X_BNA_NC(sub,1:210,:);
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
    X_NC(sub,:) = squareform(FC);
end

for sub = 1:length(img_HC_list)
    X_wbrain = X_HC(sub,:,:);
    X_wbrain = squeeze(X_wbrain);
    X_wbrain = X_wbrain';
    FC = corr(X_wbrain);
    FC = FC - diag(diag(FC));
    FC = 0.5 * log((1 + FC)./(1- FC));
    X_hc(sub,:) = squareform(FC);
end
% extract time series
imaging_folder = 'G:\NSSI_MRI\HC\FunImgARCWSDF\';
mask = spm_vol('F:\fAPCS\subfunctions\Temples\HarvardOxford-sub-3mm_YCG.nii');
% mask = spm_vol('F:\fAPCS\subfunctions\Temples\BrainnetomeAtlas3mm.nii');
[vol_mask,XYZ] = spm_read_vols(mask);
reg = setdiff(unique(vol_mask),0);
% for i=1:length(reg)-36
%     regions_center(i,:)=[mean(XYZ(:,vol_mask==reg(i)),2);1];
% end
% reg = [2049; 2010; 6053; 6017; 7054; 7018; 8058; 8026; 5052; 5013; 4051;4012; 3050;3011];
% for i=1:length(reg)
%     regions_center(i+210,:) = [mean(XYZ(:,vol_mask==reg(i)),2);7];
% end
for sub = 1:length(img_HC_list)
%     for i = 1:length(func_data_txt)
%         if strcmp(img_list{sub}, func_data_txt{i}) == 1
            data_4D = y_ReadAll([imaging_folder, img_HC_list{sub}, filesep, 'Filtered_4DVolume.nii']);
            data_2D = reshape(data_4D,[],size(data_4D,4));
            for j=1:length(reg)
                X_sub(sub,j,:) = mean(data_2D(vol_mask==reg(j),:));
            end            
%         end
%     end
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
% save('F:\fAPCS\workpipeline\MDDfuncNSSI\results\params_space2_BNA.mat','params_space');
% save('F:\fAPCS\workpipeline\MDDfuncNSSI\results\r_out2_BNA.mat','r_out');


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

% save('F:\fAPCS\workpipeline\MDDfuncNSSI\results\results_factor2_BNA.mat','results_factor');

%% feature weight analysis
factor1 = load([results_dir 'c_prediction\results_factor1_BNA.mat']);
factor1 = factor1.results_factor;
factor2 = load([results_dir 'c_prediction\results_factor2_BNA.mat']);
factor2 = factor2.results_factor;

params_space1 = load([results_dir 'c_prediction\params_space1_BNA.mat']);
params_space1 = params_space1.params_space;
params_space2 = load([results_dir 'c_prediction\params_space2_BNA.mat']);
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

% % Haufe-transformed beta coefficient: coef_Haufe = (zscore(FC))' * yhat / N
% coef_Haufe = ((zscore(X(:,best_rank(1:best_num))))' * results_factor.behscore) / size(Y,1);
addpath(genpath('F:\fAPCS\Toolbox\_Subfunctions'))
[r_fc,p_fc] = corr(Y(:,1),X(:,best_rank(1:best_num)));
% q_fc = pval_adjust(p_fc,'fdr');
r_fc(p_fc>0.001) = 0;
FC = zeros(224*223/2,1);
FC(best_rank(1:best_num)) = r_fc;
FC = squareform(FC);
imagesc(FC, [-0.3,0.25]);
colormap(RdBu_r_seg);
axis off
axis square
line([1, 224], [68.5, 68.5], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([1, 224], [124.5, 124.5], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([1, 224], [162.5, 162.5], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([1, 224], [174.5, 174.5], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([1, 224], [188.5, 188.5], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([1, 224], [210.5, 210.5], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([68.5, 68.5],[1, 224], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([124.5, 124.5],[1, 224], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([162.5, 162.5], [1, 224], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([174.5, 174.5], [1, 224], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([188.5, 188.5],[1, 224],  'Color', 'w', 'LineWidth', 1,'LineStyle', '-');
line([210.5, 210.5], [1, 224], 'Color', 'w', 'LineWidth', 1,'LineStyle', '-');

sFC = FC;
sFC(FC~=0) = 1;
sFC = sum(sFC,2);

%% subtype differences

f1 = [3146;1696;549;3147;4093;2827;14553;17340;22018;22017;20545;3142;3148;10888;20378;23014;1718;9997;19376;20339;4759;3755;13642;14264;17339;20146;20243;4866;2987;20567;18603;20109;20056;3176;17240;20377;1588;11383;1695;10789;351;534;648;1606;14109;22024;386;20057;21225;3851;21311;4865;20621;1597;23076;647;1604;3071;1598;3095;497;14099;19995;1541;1660;22022;22039;24147;1694;3886;20207;1600;1911;3870;13339;13792;17756;521;2176;11182;20061;1599;3217;4854;7484;8509;14527;550;4176;20528;22020;22822;23137;573;22021;1542;1716;22035;565;9227;21224;21976;21986;1693;2712;3081;3212;9278;9454;3072;3166;4744;14067;14107;20031;20566;974;988;1603;4853;5412;23012;110;646;3344;13919;18611;4771;11106;20409;5158;3082;3420;4707;4775;4811;4857;22033;4970;21313;2616;2949;3224;4731;4760;14360;14649;1396;1962;1592;5413;989;4708;4783;11437;19393;20282;24878;4090;15910;16093;19525;2853;4002;4743;14470;16870;20178;162;1087;1480;3216;11016;15676;24152;24608;103;1608;3965;17671;20689;1591;4755;4756;8545;14702;18599;19289;22322;277;1589;5305;11287;12338;14585;17070;17245;17491;315;19315];
f2 = [11601;13642;18639;23076;24623;23137;24502;24757;23014;24616;24622;24642;24796;7740;23197;2176;8478;22822;24649;12877;23932;24568;24945;13792;19995;24337;24406;24478;24508;13491;549;8496;23012;24831;8497;16560;16711;17946;24503;24814;7762;11106;22756;23742;24301;8314;11104;14527;24472;18645;23536;24509;24758;13643;13793;23405;24147;24667;13337;15922;24643;24302;24617;12721;24506;24648;11004;11435;24446;24471;24621;24928;7647;13640;14360;24620;7760;9440;9742;15910;24691;3146;17464;23692;24596;24338;24797;3082;13339;16349;23074;23933;24088;24372;7646;9621;10239;11272;18064;20109;23886;24439;1962;8436;13338;23077;23641;24565;9391;13492;24226;11107;11602;24440;24777;24862;2430;23887;24264;24477;3147;7680;13490;24929;8296;11437;23238;24319;24561;24846;8315;9436;6689;9724;19794;22823;24567;1608;9036;9758;19513;20781;24064;2177;13489;24153;24407;24445;24847;9916;21177;24755;24918;20005;23427;24832;9507;13082;23589;11005;12406;24943;11926;16479;20725;24608;24937;18392;22331;23198;23864;24501;9495;23977;24227;6990;11599;6518;9584;17340;23482;24475;11438;14842;7367;9856;22689;24714;13941;16481;7443;7460;7663;7763;23015;24756;7855;10432;23626;3081;11764;15765;4008;9214;9435;24889;1395;1606;6688;13648;23314;24595;24778;1439;2864;2962;7756;9549;21986;23138;1396;8338;13919;18393;19617;24976;14649;24283;24476;24589;10771;19140;24794;1391;10681;16452;19914;23315;24532;24941;5919;7615;9409;12564;13790;20528;22332;24443;5835;9857;13340;17685;18309;19714;20207;1437;3176;13929;14525;18643;21191;1597;24566;3000;6069;8329;22322;22339;1696;4818;6896;14659;20034;24507;24763;6323;16432;18646;23135;24498;24815;534;6404;14089;16253;2299;3665;14088;15900;16480;20092;23296;24373;24942;24946;1604;1963;3973;9473;9617;18918;24265;24647;24938;8015;9620;9795;19514;20689;9759;11508;13497;19333;24106;657;6840;23639;23743;24571;24845;533;1612;8437;12179;16351;20545;20621;23625;24376;24499;3004;5875;10939;11013;12339];
f1_reg = [3;8;15;23;100;107;130;131;164;214];
f2_reg = [10;38;60;73;111;124;158;161;162;163;164;190;193;197;198;203;205;207;215;216;221;222];
aa = [6;9;7;8;6;10];
bb = [1;2;3;3;4;5];
aaa = [19;13;19;19;19;13;19;19;19;19;19;19;19;21;19;21;22;19;22;19;19;19;21];
bbb = [1;2;3;4;5;6;7;8;9;10;11;12;13;13;14;14;14;15;15;16;17;18;20];

for i = 1:163
   temp = squeeze(squareform(X(i,:))); 
   temp2 = temp(f1_reg(aa), f1_reg(bb));
   X_f1_mat(i,:) = diag(temp2);
end
for i = 1:163
   temp = squeeze(squareform(X(i,:))); 
   temp2 = temp(f2_reg(aaa), f2_reg(bbb));
   X_f2_mat(i,:) = diag(temp2);
end

for i = 1:35
   temp = squeeze(squareform(X_hc(i,:))); 
   temp2 = temp(f1_reg(aa), f1_reg(bb));
   X_HC_f1_mat(i,:) = diag(temp2);
end
for i = 1:35
   temp = squeeze(squareform(X_hc(i,:))); 
   temp2 = temp(f2_reg(aaa), f2_reg(bbb));
   X_HC_f2_mat(i,:) = diag(temp2);
end

for i = 1:6
    [~,~,STATS] = glmfit(cov_img, X_f1_mat(:,i));
    temp = STATS.resid; % Residuals
%     [~,~,STATS] = glmfit(demo_NC, X_NC_f1_mat(:,i));
%     temp1 = STATS.resid; % Residuals
    [p_f1_sub(i),~,s_f1_sub{i}] = anova1([temp(index_img == 1,1);temp(index_img == 2,1);temp(index_img == 3,1); X_HC_f1_mat(:, 1)], [ones(50,1); 2 * ones(91,1); 3 * ones(22,1); 4*ones(35,1)], 'off');
    posthoc_f1{i} = multcompare(s_f1_sub{i},'display','off'); 
end
q_f1_sub = pval_adjust(p_f1_sub,'fdr');

for i = 1:23
    [~,~,STATS] = glmfit(cov_img, X_f2_mat(:,i));
    temp = STATS.resid; % Residuals
%     [~,~,STATS] = glmfit(demo_NC, X_NC_f2_mat(:,i));
%     temp1 = STATS.resid; % Residuals
    [p_f2_sub(i),~,s_f2_sub{i}] = anova1([temp(index_img == 1);temp(index_img == 2);temp(index_img == 3);X_HC_f2_mat(:, 1)], [ones(50,1); 2 * ones(91,1); 3 * ones(22,1);4*ones(35,1)], 'off');
    posthoc_f2{i} = multcompare(s_f2_sub{i},'display','off');
end
q_f2_sub = pval_adjust(p_f2_sub,'fdr');

%% 
for i = 1:6
    [p_f1_sub(i),~,s_f1_sub{i}] = anova1([X_f1_mat(diag_img == 1,i);X_f1_mat(diag_img == 2,i);X_f1_mat(diag_img == 3,i)], [ones(88,1); 2 * ones(44,1); 3 * ones(31,1)], 'off');
    posthoc_f1{i} = multcompare(s_f1_sub{i},'display','off'); 
end
q_f1_sub = pval_adjust(p_f1_sub,'fdr');

for i = 1:23
    [p_f2_sub(i),~,s_f2_sub{i}] = anova1([X_f2_mat(diag_img == 1,i);X_f2_mat(diag_img == 2,i);X_f2_mat(diag_img == 3,i)], [ones(88,1); 2 * ones(44,1); 3 * ones(31,1)], 'off');
    posthoc_f2{i} = multcompare(s_f2_sub{i},'display','off');
end
q_f2_sub = pval_adjust(p_f2_sub,'fdr');

%% 
addpath(genpath('F:\fAPCS\Toolbox\BCT2016'))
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
cutoffValues(best_rank(1:100)) = 1;
% cutoffValues(best_rank(:)) = r_fc;
% cutoffValues(cutoffValues~=0) = 1;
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