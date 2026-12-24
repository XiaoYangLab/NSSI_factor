function fsi = SilhouetteIndex(data, U)
    num_samples = size(data, 1);
    si = zeros(num_samples, 1);
    U = U';

    for i = 1:num_samples
        a = 0;
        b = inf; 

        cluster_label = find(U(i,:) == max(U(i,:)));
        same_cluster_indices = find(U(:,cluster_label) == max(U(:,cluster_label)));
        same_cluster_indices(same_cluster_indices == i) = [];
        if ~isempty(same_cluster_indices)
            a = mean(pdist2(data(i,:), data(same_cluster_indices,:)));
        end

        for j = 1:size(U,2)
            if j ~= cluster_label
                other_cluster_indices = find(U(:,j) == max(U(:,j)));
                if ~isempty(other_cluster_indices)
                    b = min(b, mean(pdist2(data(i,:), data(other_cluster_indices,:))));
                end
            end
        end

        si(i) = (b - a) / max(a, b);
    end
    
    % calculating fsi
    alpha = 1;
    for i = 1:num_samples
        sorted_U = sort(U(i,:), 'descend');
        diff_U(i) = (sorted_U(1) - sorted_U(2))^alpha;
        diff_U_si(i) = diff_U(i) * si(i);
    end
    fsi = sum(diff_U_si) / sum(diff_U);
end
