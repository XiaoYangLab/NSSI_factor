function partition_entropy = fuzzy_partition_entropy(U)
    % 计算模糊聚类的分区熵的函数
    % 输入参数 U 是一个矩阵，表示每个数据点对每个聚类的隶属度
    
    U = U';
    num_clusters = size(U, 2); % 获取聚类的数量
    num_samples = size(U, 1); % 获取样本总数
    partition_entropy = 0; % 初始化分区熵为0

    % 对每个样本计算其在分区中的隶属度，并计算分区熵
    for i = 1:num_samples
        sample_membership = U(i, :); % 获取当前样本的隶属度向量
        sample_membership_normalized = sample_membership / sum(sample_membership); % 对隶属度向量进行归一化
        partition_entropy = partition_entropy - sum(sample_membership_normalized .* log(sample_membership_normalized)); % 计算分区熵的累加和
    end

    partition_entropy = partition_entropy / num_samples; % 求平均值
end
