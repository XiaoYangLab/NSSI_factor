clear all; close all; clc
% Subtyping patients based on nssi function factors

%% set workspace
results_dir = 'F:\fAPCS\workpipeline\MDDfuncNSSI\results\';
datafile = 'F:\fAPCS\workpipeline\MDDfuncNSSI\0_dataset\';

%% clustering 
load([results_dir '\b_factor\W_func.mat'],'W_func');
% 2 ---> self; 1 ---> social
for i = 1:size(W_func,2)
    [~,~,STATS] = glmfit([sex age edu freq SI SA diagnosis], W_func(:,i));
    W_func(:,i) = STATS.resid; % Residuals
end

% evaluation of optimal number of fuzzy c-means clustering
clustering = 2:1:6;
rng(1);
for i = 1:length(clustering)
    [center, U] = fcm(W_func, clustering(i));
    fsi(i) = SilhouetteIndex(W_func, U);
    xbi(i) = XB_index_fuzzy(W_func, U, center);
    pe(i) = fuzzy_partition_entropy(U);
end


% for optimal propobility (U) of clustering
rng(3);
[center, U] = fcm(W_func, 2);

threshold = [0.7,0.75,0.8,0.85,0.9];

for i = 1:length(threshold)
    index = U;
    index(index < threshold(i)) = 0;
    index(1,index(1,:) ~= 0) = 1;
    index(2,index(2,:) ~= 0) = 2;
    index = sum(index);
    index(index == 0) = 3;
    
    center1 = mean(W_func(index == 1,:));
    center2 = mean(W_func(index == 2,:));
    center3 = mean(W_func(index == 3,:));    
    
    dist(1,i) = sum(pdist([center1;center2; center3], 'squaredeuclidean'));   
end
plot(((1./dist) ./ 200),'o--','Color','k','Markersize',5, 'linewidth', 2.5);

index = U;
index(index < 0.8) = 0;
index(1,index(1,:) ~= 0) = 1;
index(2,index(2,:) ~= 0) = 2;
index = sum(index);
index(index == 0) = 3;
center1 = mean(W_func(index == 1,:));
center2 = mean(W_func(index == 2,:));
center3 = mean(W_func(index == 3,:));

%%
plot(W_func(:,1), W_func(:,2),'.k');
hold on;
plot(W_func(index == 1,1),W_func(index == 1,2),'.','color',[226,115,134]./255,'MarkerSize',30);
plot(W_func(index == 2,1),W_func(index == 2,2),'.','color',[0.7,0.7,0.7],'MarkerSize',30);
plot(W_func(index == 3,1),W_func(index == 3,2),'.','color',[115 130 184]/255,'MarkerSize',30);
plot([center2],[center1],'.','color','k','MarkerSize',30)

hold off;

set(gca, 'XAxisLocation', 'origin');
set(gca, 'YAxisLocation', 'origin');
set(gca,'YLim',[-0.13,0.13]);
set(gca,'YTick',-0.12:0.02:0.12);
set(gca,'XLim',[-0.13,0.13]);
set(gca,'XTick',-0.12:0.02:0.12);
set(gca,'LineWidth',1.5);
set(gca,'FontName','Arial','FontSize',15);
axis square;
box off;

%% clinical and demographical data
% 1-->social 2-->self 3-->other
[p_W1_sub,t_W1_sub,s_W1_sub] = anova1([sum(func(index == 1,loading(1,:) == 1),2);sum(func(index == 2,loading(1,:) == 1),2);sum(func(index == 3,loading(1,:) == 1),2)], ...
    [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)]); %55.298 18.838 14.1348 1.567(0.004) y(find(y>25)) = y(find(y>25))- 25
multcompare(s_W1_sub)

[p_W2_sub,t_W2_sub,s_W2_sub] = anova1([sum(func(index == 1,loading(2,:) == 1),2);sum(func(index == 2,loading(2,:) == 1),2);sum(func(index == 3,loading(2,:) == 1),2)], ...
    [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)]);
multcompare(s_W2_sub)

% age
[p_age_sub,t_age_sub,s_age_sub] = anova1([age(index == 1,1);age(index == 2,1);age(index == 3,1)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)]);
multcompare(s_age_sub)

% edu
[p_edu_sub,t_edu_sub,s_edu_sub] = anova1([edu(index == 1,1);edu(index == 2,1);edu(index == 3,1)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)]);
multcompare(s_edu_sub)

% func all
[p_all_sub,t_all_sub,s_all_sub] = anova1([func_all(index == 1,1);func_all(index == 2,1);func_all(index == 3,1)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)]);
multcompare(s_all_sub)

% sas
[p_sas_sub,t_sas_sub,s_sas_sub] = anova1([SAS(index == 1,1);SAS(index == 2,1);SAS(index == 3,1)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)]);
multcompare(s_sas_sub)

% sds
[p_sds_sub,t_sds_sub,s_sds_sub] = anova1([SDS(index == 1,1);SDS(index == 2,1);SDS(index == 3,1)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)]);
multcompare(s_sds_sub)

%sex
sex_sub1 = sex(index==1);
sex_sub2 = sex(index==2);
sex_sub3 = sex(index==3);
[p_sex_sub,Q_sex_sub] = chi2test([length(sex_sub1(sex_sub1==1)),length(sex_sub1(sex_sub1==2));...
    length(sex_sub2(sex_sub2==1)),length(sex_sub2(sex_sub2==2));...
    length(sex_sub3(sex_sub3==1)),length(sex_sub3(sex_sub3==2))]);

% freq
freq_sub1 = freq(index==1);
freq_sub2 = freq(index==2);
freq_sub3 = freq(index==3);
[p_freq_sub,Q_freq_sub] = chi2test([length(freq_sub1(freq_sub1==1)),length(freq_sub1(freq_sub1==2));...
    length(freq_sub2(freq_sub2==1)),length(freq_sub2(freq_sub2==2));...
    length(freq_sub3(freq_sub3==1)),length(freq_sub3(freq_sub3==2))]);

% diagnosis
diagnosis_sub1 = diagnosis(index==1);
diagnosis_sub2 = diagnosis(index==2);
diagnosis_sub3 = diagnosis(index==3);
[p_diagnosis_sub,Q_diagnosis_sub] = chi2test([length(diagnosis_sub1(diagnosis_sub1==1)),length(diagnosis_sub1(diagnosis_sub1==2)),length(diagnosis_sub1(diagnosis_sub1==3)); ...
    length(diagnosis_sub2(diagnosis_sub2==1)),length(diagnosis_sub2(diagnosis_sub2==2)),length(diagnosis_sub2(diagnosis_sub2==3)); ...
    length(diagnosis_sub3(diagnosis_sub3==1)),length(diagnosis_sub3(diagnosis_sub3==2)),length(diagnosis_sub3(diagnosis_sub3==3))]);

% SA
SA_sub1 = SA(index==1);
SA_sub2 = SA(index==2);
SA_sub3 = SA(index==3);
[p_SA_sub,Q_SA_sub] = chi2test([length(SA_sub1(SA_sub1==0)),length(SA_sub1(SA_sub1~=0));...
    length(SA_sub2(SA_sub2==0)),length(SA_sub2(SA_sub2~=0));...
    length(SA_sub3(SA_sub3==0)),length(SA_sub3(SA_sub3~=0))]);

% SI
SI_sub1 = SI(index==1);
SI_sub2 = SI(index==2);
SI_sub3 = SI(index==3);
[p_SI_sub,Q_SI_sub] = chi2test([length(SI_sub1(SI_sub1==0)),length(SI_sub1(SI_sub1==1)),length(SI_sub1(SI_sub1>1));...
    length(SI_sub2(SI_sub2==0)),length(SI_sub2(SI_sub2==1)),length(SI_sub2(SI_sub2>1));...
    length(SI_sub3(SI_sub3==0)),length(SI_sub3(SI_sub3==1)),length(SI_sub3(SI_sub3>1))]);

%% risk factors
info = xlsread([datafile 'NSSI_info305.xlsx']);
info(158,:) = []; % nssi function  = 0
ASLEC = info(:,284:290);
FAD = info(:,291:298);
NEOFFI = info(:,299:303);
CTQ = info(:,304:309);
SSRS = info(:,310:313);
CIAS = info(:,314:319);

% ASLEC: all fdr
for i = 1:size(ASLEC,2)-2
    [~,~,STATS] = glmfit([sex age edu freq SI SA diagnosis], ASLEC(:,i));
    temp = STATS.resid; % Residuals
    [p_ASLEC_sub(i),~,s_ASLEC_sub{i}] = anova1([temp(index == 1);temp(index == 2);temp(index == 3)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)],'off');
    posthoc_ASLEC{i} = multcompare(s_ASLEC_sub{i},'display','off');
end
q_ASLEC_sub = pval_adjust(p_ASLEC_sub,'fdr');

% FAD: none
for i = 1:size(FAD,2)-1
    [~,~,STATS] = glmfit([sex age edu freq SI SA diagnosis], FAD(:,i));
    temp = STATS.resid; % Residuals
    [p_FAD_sub(i),~,s_FAD_sub{i}] = anova1([temp(index == 1);temp(index == 2);temp(index == 3)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)],'off');
    posthoc_FAD{i} = multcompare(s_FAD_sub{i},'display','off');
end
q_FAD_sub = pval_adjust(p_FAD_sub,'fdr');

% NEOFFI: 1 4 fdr
for i = 1:size(NEOFFI,2)
    [~,~,STATS] = glmfit([sex age edu freq SA SI diagnosis], NEOFFI(:,i));
    temp = STATS.resid; % Residuals
    [p_NEOFFI_sub(i),~,s_NEOFFI_sub{i}] = anova1([temp(index == 1);temp(index == 2);temp(index == 3)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)],'off');
    posthoc_NEOFFI{i} = multcompare(s_NEOFFI_sub{i},'display','off');
end
q_NEOFFI_sub = pval_adjust(p_NEOFFI_sub,'fdr');

% CTQ: none
for i = 1:size(CTQ,2)-1
    [~,~,STATS] = glmfit([sex age edu freq SA SI diagnosis], CTQ(:,i));
    temp = STATS.resid; % Residuals
    [p_CTQ_sub(i),~,s_CTQ_sub{i}] = anova1([temp(index == 1);temp(index == 2);temp(index == 3)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)],'off');
    posthoc_CTQ{i} = multcompare(s_CTQ_sub{i},'display','off');
end
q_CTQ_sub = pval_adjust(p_CTQ_sub,'fdr');

% SSRS: none
for i = 1:size(SSRS,2)-1
    [~,~,STATS] = glmfit([sex age edu freq SI SA diagnosis], SSRS(:,i));
    temp = STATS.resid; % Residuals
    [p_SSRS_sub(i),~,s_SSRS_sub{i}] = anova1([temp(index == 1);temp(index == 2);temp(index == 3)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)],'off');
    posthoc_SSRS{i} = multcompare(s_SSRS_sub{i},'display','off');
end
q_SSRS_sub = pval_adjust(p_SSRS_sub,'fdr');

% CIAS: all
for i = 1:size(CIAS,2)-1
    [~,~,STATS] = glmfit([sex age edu freq SI SA diagnosis], CIAS(:,i));
    temp = STATS.resid; % Residuals
    [p_CIAS_sub(i),~,s_CIAS_sub{i}] = anova1([temp(index == 1);temp(index == 2);temp(index == 3)], [ones(98,1); 2 * ones(154,1); 3 * ones(52,1)],'off');
    posthoc_CIAS{i} = multcompare(s_CIAS_sub{i},'display','off');
end
q_CIAS_sub = pval_adjust(p_CIAS_sub,'fdr');

% plot scatter 18,4
q_all = [q_ASLEC_sub, q_FAD_sub, q_NEOFFI_sub, q_CTQ_sub, q_SSRS_sub, q_CIAS_sub];
q_all = -log10(q_all);
x_all = 1:length(q_all);

sizes = 50 + 200 * q_all; 
hold on;
scatter(x_all, q_all, sizes,'MarkerFaceColor', [115 130 184]/255);
line([0, length(q_all)+2], [-log10(0.05), -log10(0.05)], 'Color', 'k', 'LineWidth', 1.5,'LineStyle', '--');
xlabel(' ');
% ylabel(['-Log_{10}$\textit{q}$-value)'],'FontName', 'Arial','Interpreter', 'latex');
ylabel(' ');
set(gca,'LineWidth',1.5);
set(gca,'FontName','Arial','FontSize',15);
set(gca,'XTick',[ ]);
set(gca,'XLim',[0 32]);
set(gca,'YTick',[0:1:7]);

%% emotional regulation
emo_list = importdata([datafile 'emolist.txt']); % 27 63 10
for sub = 1:length(emo_list)
    for i = 1:length(func_data_txt)
        if strcmp(emo_list{sub}, func_data_txt{i}) == 1
            index_emo(1,sub) = index(1,i);
            cov_emo(sub,:) = cov(i,:);
        end
    end
end

emo_regu = xlsread([datafile 'NSSI_emo.xlsx']);
emo_regu = emo_regu(1:100,:);
TAS = emo_regu(:,2:4);
CERQ = emo_regu(:,6:16);
DERS = emo_regu(:,18:23);

% TAS
for i = 1:size(TAS,2)
    [~,~,STATS] = glmfit(cov_emo, TAS(:,i));
    temp = STATS.resid; % Residuals
    [p_TAS_sub(i),~,s_TAS_sub{i}] = anova1([temp(index_emo == 1);temp(index_emo == 2);temp(index_emo == 3)], [ones(27,1); 2 * ones(63,1); 3 * ones(10,1)], 'off');
%     [~,p_tas(i),~,t_tas(i)] = ttest2(temp(index_emo == 1|2), temp(index_emo == 3));
    posthoc_TAS{i} = multcompare(s_TAS_sub{i},'display','off');
end
q_TAS_sub = pval_adjust(p_TAS_sub,'fdr');

% CERQ
for i = 1:size(CERQ,2)-2
    [~,~,STATS] = glmfit(cov_emo, CERQ(:,i));
    temp = STATS.resid; % Residuals
    [p_CERQ_sub(i),~,s_CERQ_sub{i}] = anova1([temp(index_emo == 1);temp(index_emo == 2);temp(index_emo == 3)], [ones(27,1); 2 * ones(63,1); 3 * ones(10,1)], 'off');
%     [~,p_cerq(i),~,t_cerq(i)] = ttest2(temp(index_emo == 1|2), temp(index_emo == 3));
    
    posthoc_CERQ{i} = multcompare(s_CERQ_sub{i},'display','off');
end
q_CERQ_sub = pval_adjust(p_CERQ_sub,'fdr');

% DERS
for i = 1:size(DERS,2)-1
    [~,~,STATS] = glmfit(cov_emo, DERS(:,i));
    temp = STATS.resid; % Residuals
    [p_DERS_sub(i),~,s_DERS_sub{i}] = anova1([temp(index_emo == 1);temp(index_emo == 2);temp(index_emo == 3)], [ones(27,1); 2 * ones(63,1); 3 * ones(10,1)], 'off');
%         [~,p_DERS(i),~,t_DERS(i)] = ttest2(temp(index_emo == 1|2), temp(index_emo == 3));

    posthoc_DERS{i} = multcompare(s_DERS_sub{i},'display','off');
end
q_DERS_sub = pval_adjust(p_DERS_sub,'fdr');

%% longitude analysis
load([results_dir 'd_subtypes\index.mat']);
load([results_dir '\b_factor\H_func.mat'], 'H_func');

func_lastmonth = func_data(:,43:71);
func_lastmonth(isnan(func_lastmonth)) = 0;

cov_long = [sex age edu SI SA];
for i = 1:size(func,2)
    [~,~,STATS(i)] = glmfit(cov_long, func(:,i));
end

index_long = zeros(size(func_lastmonth,1),1);
for i = 1:size(func_lastmonth,1)
    if sum(func_lastmonth(i,:),2) ~= 0
        for item = 1:size(func,2)
            cov_fit = glmval(STATS(item).beta, cov_long(i,:), 'identity'); % Fit the model to test
            temp(1,item) = func_lastmonth(i,item) - cov_fit;
        end
        
        re_W = temp * H_func';
        re_dist = pdist([re_W;center1;center2;center3], 'squaredeuclidean');
        re_dist = re_dist(1,1:3);
        index_long(i) = find(re_dist == min(re_dist));
    end
end

trans_matrix = [index' index_long];
trans_matrix = trans_matrix(index_long~=0,:);

