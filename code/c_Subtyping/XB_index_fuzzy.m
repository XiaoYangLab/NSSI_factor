function XB_index = XB_index_fuzzy(data, U, centers)
    k = size(centers, 1); % 获取聚类的个数
    n = size(data, 1); % 获取样本总数
    XB_index = 0;
    U = U';
    
    for i = 1:k
        ci = centers(i, :); % 获取第i个簇的中心点
        
        % 计算第i个簇的XB指数
        tightness = sum(sum(U(:,i).^2 .* sum((data - ci).^2, 2))); % 求第i个簇中所有样本到中心的加权距离的平方和
        temp = centers;
        temp(i,:) = [];
        separate = min(sum((temp - ci).^2, 2));
        XB_index = XB_index + tightness / separate;
    end
    
    
    XB_index = XB_index / n; % 求平均值
end
